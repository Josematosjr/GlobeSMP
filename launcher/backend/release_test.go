package main

import (
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// A server without the key puts out what was signed elsewhere, and can go back to the version before.
func TestSignedElsewhere(t *testing.T) {
	home, server := t.TempDir(), t.TempDir()
	key := filepath.Join(home, "release-signing.key")
	k, err := loadSigningKey(key, true)
	if err != nil {
		t.Fatal(err)
	}
	trust := publicKeyText(k)
	version := func(v string, build int) (dir, signed string) {
		dir, signed = filepath.Join(home, v), filepath.Join(home, v+".json")
		os.MkdirAll(filepath.Join(dir, "sub"), 0o755)
		os.WriteFile(filepath.Join(dir, "Globe.exe"), []byte("game "+v), 0o644)
		os.WriteFile(filepath.Join(dir, "sub", "same.pck"), []byte("same"), 0o644)
		if _, err := signRelease(releaseOpts{product: "game", platform: "windows", version: v, exe: "Globe.exe", dir: dir, key: key, build: build}, signed); err != nil {
			t.Fatal(err)
		}
		return dir, signed
	}
	d1, s1 := version("0.1.0", 100)
	d2, s2 := version("0.2.0", 200)
	back := filepath.Join(home, "back.json")
	if _, err := renumber(s1, back, 201, key); err != nil {
		t.Fatal(err)
	}
	if _, err := renumber(s1, back, 100, key); err == nil {
		t.Fatal("a number launchers would ignore")
	}
	put := func(good bool, signed, dir, trust, version string, build int) {
		t.Helper()
		m, err := publishSigned(server, signed, dir, trust)
		if good != (err == nil) || good && (m.Version != version || m.Build != build) {
			t.Fatal(m, err)
		}
	}
	put(true, s1, d1, trust, "0.1.0", 100)
	put(true, s1, d1, trust, "0.1.0", 100) // a restored backup puts the same one out again
	put(true, s2, d2, trust, "0.2.0", 200)
	put(false, s1, d1, trust, "", 0)
	put(false, back, d2, trust, "", 0) // not the files it was signed for
	put(true, back, d1, trust, "0.1.0", 201)
	other, _ := loadSigningKey(filepath.Join(home, "other.key"), true)
	put(false, back, d1, publicKeyText(other), "", 0)
	if _, err := os.Stat(filepath.Join(server, "release-signing.key")); err == nil {
		t.Fatal("the server has a key")
	}
}

func TestPage(t *testing.T) {
	st, err := openStore(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	defer st.Close()
	srv := httptest.NewServer((&API{st: st, lim: newLimiter()}).routes())
	defer srv.Close()
	get := func(path string, want int) (string, http.Header) {
		t.Helper()
		r, err := http.Get(srv.URL + path)
		if err != nil {
			t.Fatal(err)
		}
		defer r.Body.Close()
		b, _ := io.ReadAll(r.Body)
		if r.StatusCode != want {
			t.Fatal(path, r.StatusCode)
		}
		return string(b), r.Header
	}
	if b, _ := get("/", 200); !strings.Contains(b, "isn't out yet") || !strings.Contains(b, "short break") {
		t.Fatal(b)
	}
	get("/download/windows", 404)
	dir := t.TempDir()
	os.WriteFile(filepath.Join(dir, "Globe-Launcher-Setup-0.6.0.exe"), []byte("installer"), 0o644)
	if _, err := publishRelease(st.dir, releaseOpts{product: "launcher", platform: "windows", version: "0.6.0", exe: "Globe-Launcher-Setup-0.6.0.exe", dir: dir, key: filepath.Join(dir, "..", "k.key")}); err != nil {
		t.Fatal(err)
	}
	st.w.Exec(`UPDATE servers SET players=7,last_heartbeat=?`, now())
	if b, _ := get("/", 200); !strings.Contains(b, "Download for Windows") || strings.Contains(b, "/download/linux") || !strings.Contains(b, "7 people") {
		t.Fatal(b)
	}
	if b, h := get("/download/windows", 200); b != "installer" || h.Get("Content-Disposition") != `attachment; filename="Globe-Launcher-Setup-0.6.0.exe"` {
		t.Fatal(b, h)
	}
	for _, f := range []string{"/style.css", "/page/site.css", "/page/site.js", "/page/space.jpg", "/page/shots/earth-1.webp", "/fonts/jost-latin-wght-normal.woff2", "/space/scene.js", "/ships/ship_wren.js", "/ships/plates.png", "/worlds/earth.webp", "/icon.png"} {
		if _, h := get(f, 200); h.Get("Content-Type") == "" || h.Get("ETag") == "" {
			t.Fatal(f)
		}
	}
	get("/page/index.html", 404)
	get("/index.html", 404)
	get("/page/", 404)
	get("/download/mac", 404)
	get("/other", 404)
}
