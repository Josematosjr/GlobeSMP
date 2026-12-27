package main

import (
	"bytes"
	"crypto/sha256"
	"embed"
	"encoding/hex"
	"encoding/json"
	"io/fs"
	"mime"
	"net/http"
	"path"
	"sync"
	"time"

	"globe/launcher"
)

// The website at the server's address. Its pages are in page/, and everything it shares with the launcher (the look,
// the worlds in 3D, the ships, the icon) comes out of the launcher's own folder.

//go:embed page
var pageFiles embed.FS

type asset struct {
	b         []byte
	kind, tag string
}

// siteFiles is every file of the website by its address.
var siteFiles = func() map[string]*asset {
	kinds := map[string]string{".css": "text/css; charset=utf-8", ".js": "text/javascript; charset=utf-8", ".jpg": "image/jpeg", ".png": "image/png",
		".webp": "image/webp", ".woff2": "font/woff2", ".txt": "text/plain; charset=utf-8"}
	out := map[string]*asset{}
	add := func(from fs.FS, root, at string) {
		err := fs.WalkDir(from, root, func(p string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() || path.Ext(p) == ".html" {
				return err
			}
			b, err := fs.ReadFile(from, p)
			if err != nil {
				return err
			}
			kind := kinds[path.Ext(p)]
			if kind == "" {
				kind = mime.TypeByExtension(path.Ext(p))
			}
			sum := sha256.Sum256(b)
			out[at+p[len(root):]] = &asset{b, kind, `"` + hex.EncodeToString(sum[:12]) + `"`}
			return nil
		})
		if err != nil {
			panic(err) // built in
		}
	}
	add(pageFiles, "page", "/page")
	add(launcher.Files, "ui", "")
	add(launcher.Files, "icon.png", "/icon.png")
	return out
}()

func siteFile(w http.ResponseWriter, r *http.Request) {
	f := siteFiles[r.URL.Path]
	if f == nil {
		http.NotFound(w, r)
		return
	}
	h := w.Header()
	h.Set("Content-Type", f.kind)
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("ETag", f.tag)
	// Scripts and styles belong together, so browsers ask each time whether they still have the right ones.
	switch path.Ext(r.URL.Path) {
	case ".css", ".js":
		h.Set("Cache-Control", "no-cache")
	default:
		h.Set("Cache-Control", "public, max-age=86400")
	}
	http.ServeContent(w, r, "", time.Time{}, bytes.NewReader(f.b))
}

type nation struct {
	Name   string           `json:"name"`
	Color  string           `json:"color"`
	Emblem *json.RawMessage `json:"emblem"`
}
type community struct {
	Players int64    `json:"players"`
	Hours   int64    `json:"hours"`
	Nations []nation `json:"nations"`
}

// known keeps the answer for a minute, so that many visitors cost the database no more than one.
type known struct {
	sync.Mutex
	at time.Time
	c  *community
}

// community is what everybody may know about the people of Globe. It never says where a nation's land is, or how
// much there is of it, because players find that out by exploring.
func (a *API) community(http.ResponseWriter, *http.Request) (any, error) {
	k := &a.known
	k.Lock()
	defer k.Unlock()
	if k.c != nil && time.Since(k.at) < time.Minute {
		return k.c, nil
	}
	c := &community{Nations: []nation{}}
	if err := a.st.r.QueryRow(`SELECT count(*),coalesce(sum(playtime_s),0)/3600 FROM players WHERE banned=0`).Scan(&c.Players, &c.Hours); err != nil {
		return nil, err
	}
	rows, err := a.st.r.Query(`SELECT name,color,emblem FROM holders WHERE id LIKE 'n:%' ORDER BY name COLLATE NOCASE,id LIMIT 200`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var n nation
		var emblem *string
		if err := rows.Scan(&n.Name, &n.Color, &emblem); err != nil {
			return nil, err
		}
		if emblem != nil {
			raw := json.RawMessage(*emblem)
			n.Emblem = &raw
		}
		c.Nations = append(c.Nations, n)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	k.at, k.c = time.Now(), c
	return c, nil
}
