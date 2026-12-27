package main

import (
	"database/sql"
	"embed"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"html/template"
	"log/slog"
	"net/http"
	"os"
	"path"
	"path/filepath"
	"strings"
	"time"
)

// The page that people see at the server's address, where they download the launcher. It comes from the newest release of
// the launcher, so there is nothing to upload anywhere.

//go:embed page
var pageFiles embed.FS
var pageHTML = template.Must(template.ParseFS(pageFiles, "page/index.html"))

type download struct {
	Platform, Name string
	MB             int64
}

// installer finds the file that installs the launcher. The backend wrote or checked the release itself.
func (a *API) installer(platform string) (*relFile, error) {
	var e envelope
	var m manifest
	b, err := os.ReadFile(filepath.Join(a.st.dir, "releases", "launcher-"+platform+".json"))
	if err == nil {
		err = json.Unmarshal(b, &e)
	}
	if err == nil {
		b, err = base64.StdEncoding.DecodeString(e.Payload)
	}
	if err == nil {
		err = json.Unmarshal(b, &m)
	}
	if err != nil {
		return nil, err
	}
	for _, f := range m.Files {
		if f.Path == m.Exe {
			return &f, nil
		}
	}
	return nil, os.ErrNotExist
}

func (a *API) page(w http.ResponseWriter, r *http.Request) {
	v := struct {
		Files   []download
		State   string
		Windows bool
	}{}
	order := []string{"windows", "linux"}
	if ua := r.UserAgent(); strings.Contains(ua, "Linux") && !strings.Contains(ua, "Android") {
		order = []string{"linux", "windows"}
	}
	for _, p := range order {
		if f, err := a.installer(p); err == nil {
			v.Files = append(v.Files, download{p, map[string]string{"windows": "Windows", "linux": "Linux"}[p], (f.Size + 1<<19) >> 20})
			v.Windows = v.Windows || p == "windows"
		} else if !errors.Is(err, os.ErrNotExist) {
			slog.Error("download page", "err", err)
		}
	}
	var players int
	var up bool
	err := a.st.r.QueryRow(`SELECT players,last_heartbeat>? FROM servers WHERE is_default=1`, now()-45).Scan(&players, &up)
	switch {
	case err != nil && !errors.Is(err, sql.ErrNoRows):
		slog.Error("download page", "err", err)
	case !up:
		v.State = "The server is taking a short break. Try again in a few minutes."
	case players == 0:
		v.State = "The server is up. Be the first one on."
	case players == 1:
		v.State = "One person is playing right now."
	default:
		v.State = fmt.Sprintf("%d people are playing right now.", players)
	}
	h := w.Header()
	h.Set("Content-Type", "text/html; charset=utf-8")
	h.Set("Content-Security-Policy", "default-src 'none'; style-src 'self'; font-src 'self'; img-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Referrer-Policy", "no-referrer")
	h.Set("Cache-Control", "no-cache")
	if err := pageHTML.Execute(w, v); err != nil {
		slog.Error("download page", "err", err)
	}
}

func (a *API) pageFile(w http.ResponseWriter, r *http.Request) {
	n := r.PathValue("name")
	b, err := pageFiles.ReadFile("page/" + n)
	if err != nil || n == "index.html" {
		http.NotFound(w, r)
		return
	}
	w.Header().Set("Content-Type", map[string]string{".css": "text/css; charset=utf-8", ".jpg": "image/jpeg", ".png": "image/png", ".woff2": "font/woff2", ".txt": "text/plain; charset=utf-8"}[path.Ext(n)])
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Cache-Control", "public, max-age=3600")
	w.Write(b)
}

func (a *API) download(w http.ResponseWriter, r *http.Request) {
	p := r.PathValue("platform")
	if !platRe.MatchString(p) {
		http.NotFound(w, r)
		return
	}
	f, err := a.installer(p)
	if err != nil {
		http.NotFound(w, r)
		return
	}
	in, err := os.Open(filepath.Join(a.st.dir, "releases", "files", f.SHA256))
	if err != nil {
		slog.Error("download", "err", err)
		http.Error(w, "This download is not available right now.", 503)
		return
	}
	defer in.Close()
	http.NewResponseController(w).SetWriteDeadline(time.Now().Add(2 * time.Hour))
	w.Header().Set("Content-Type", "application/octet-stream")
	w.Header().Set("Content-Disposition", fmt.Sprintf(`attachment; filename="%s"`, path.Base(f.Path))) // pathRe allows no quotes
	w.Header().Set("ETag", `"`+f.SHA256+`"`)
	w.Header().Set("Cache-Control", "no-cache")
	http.ServeContent(w, r, "", time.Time{}, in)
}
