package main

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"testing"
)

type env struct {
	t   *testing.T
	st  *Store
	url string
	key string
}

func setup(t *testing.T) *env {
	dir := t.TempDir()
	st, err := openStore(dir)
	if err != nil {
		t.Fatal(err)
	}
	s := httptest.NewServer((&API{st: st, lim: newLimiter()}).routes())
	t.Cleanup(func() { s.Close(); st.Close() })
	k, _ := os.ReadFile(st.keyPath("main"))
	return &env{t, st, s.URL, string(k)}
}

// call returns the status and decoded body.
func (e *env) call(method, path, token string, body any) (int, map[string]any) {
	e.t.Helper()
	b, _ := json.Marshal(body)
	r, _ := http.NewRequest(method, e.url+path, bytes.NewReader(b))
	r.Header.Set("Authorization", "Bearer "+token)
	res, err := http.DefaultClient.Do(r)
	if err != nil {
		e.t.Fatal(err)
	}
	defer res.Body.Close()
	out := map[string]any{}
	json.NewDecoder(res.Body).Decode(&out)
	return res.StatusCode, out
}

func (e *env) want(status int, method, path, token string, body any) map[string]any {
	e.t.Helper()
	got, out := e.call(method, path, token, body)
	if got != status {
		e.t.Fatalf("%s %s: got %d, want %d: %v", method, path, got, status, out)
	}
	return out
}

type m = map[string]any

func (e *env) signup(name string) map[string]any {
	return e.want(200, "POST", "/v1/auth/register", "", m{"username": name, "password": "correct horse"})
}

func TestAccounts(t *testing.T) {
	e := setup(t)
	a := e.signup("Jose")
	e.want(409, "POST", "/v1/auth/register", "", m{"username": "jOSE", "password": "correct horse"})
	e.want(400, "POST", "/v1/auth/register", "", m{"username": "a b", "password": "correct horse"})
	e.want(400, "POST", "/v1/auth/register", "", m{"username": "Bob", "password": "password"})
	e.want(401, "POST", "/v1/auth/login", "", m{"username": "Jose", "password": "wrong wrong"})
	e.want(200, "POST", "/v1/auth/login", "", m{"username": "jose", "password": "correct horse"})
	acc := a["access_token"].(string)
	if me := e.want(200, "GET", "/v1/me", acc, nil); me["username"] != "Jose" || me["role"] != "player" {
		t.Fatal(me)
	}
	e.want(401, "GET", "/v1/me", "", nil)
	e.want(401, "GET", "/v1/me", a["refresh_token"].(string), nil)

	// Recovery replaces the password and code, and ends old sessions.
	e.want(401, "POST", "/v1/auth/recover", "", m{"username": "Jose", "recovery_code": "AAAAA", "new_password": "new password"})
	code := strings.ToLower(strings.ReplaceAll(a["recovery_code"].(string), "-", " "))
	e.want(200, "POST", "/v1/auth/recover", "", m{"username": "Jose", "recovery_code": code, "new_password": "new password"})
	e.want(401, "GET", "/v1/me", acc, nil)
	e.want(401, "POST", "/v1/auth/recover", "", m{"username": "Jose", "recovery_code": code, "new_password": "new password"})
	e.want(200, "POST", "/v1/auth/login", "", m{"username": "Jose", "password": "new password"})

	// Nothing secret is stored readable.
	e.st.w.Exec(`PRAGMA wal_checkpoint(TRUNCATE)`)
	raw, _ := os.ReadFile(filepath.Join(e.st.dir, "globe.db"))
	for _, s := range []string{"correct horse", "new password", acc, a["refresh_token"].(string), a["recovery_code"].(string), e.key} {
		if bytes.Contains(raw, []byte(s)) {
			t.Fatal("a secret is readable in the database")
		}
	}
}

func TestRefreshRotation(t *testing.T) {
	e := setup(t)
	a := e.signup("Jose")
	r1 := a["refresh_token"].(string)
	b := e.want(200, "POST", "/v1/auth/refresh", "", m{"refresh_token": r1})
	e.want(401, "GET", "/v1/me", a["access_token"].(string), nil)
	// A lost reply can be retried right away.
	c := e.want(200, "POST", "/v1/auth/refresh", "", m{"refresh_token": r1})
	e.want(401, "POST", "/v1/auth/refresh", "", m{"refresh_token": b["refresh_token"]})
	// Later, the same retry means theft, and the whole session ends.
	e.st.w.Exec(`UPDATE sessions SET rotated_at=rotated_at-120`)
	e.want(401, "POST", "/v1/auth/refresh", "", m{"refresh_token": r1})
	e.want(401, "GET", "/v1/me", c["access_token"].(string), nil)
	e.want(401, "POST", "/v1/auth/refresh", "", m{"refresh_token": c["refresh_token"]})
}

func TestGuessingIsSlowed(t *testing.T) {
	e := setup(t)
	e.signup("Jose")
	var wg sync.WaitGroup
	var mu sync.Mutex
	n := map[int]int{}
	for i := range 30 {
		wg.Go(func() {
			s, _ := e.call("POST", "/v1/auth/login", "", m{"username": "Jose", "password": fmt.Sprint("guess number ", i)})
			mu.Lock()
			n[s]++
			mu.Unlock()
		})
	}
	wg.Wait()
	if n[401] > 8 || n[429] < 22 {
		t.Fatal(n)
	}
}

func TestPlayTokenAndBan(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	if p := e.want(200, "POST", "/v1/play", acc, m{}); p["cert"] != "" {
		t.Fatal("a certificate nobody sent", p)
	}
	cert := testCert(t)
	e.want(401, "PUT", "/v1/server/cert", acc, m{"pem": cert}) // or a player could put themselves between others and the server
	e.want(400, "PUT", "/v1/server/cert", e.key, m{"pem": "hello"})
	e.want(200, "PUT", "/v1/server/cert", e.key, m{"pem": cert})
	p := e.want(200, "POST", "/v1/play", acc, m{})
	if p["cert"] != cert {
		t.Fatal("another certificate", p)
	}
	tok := p["play_token"]
	e.want(401, "POST", "/v1/server/redeem", acc, m{"token": tok}) // players can't act as a server
	for range 2 {                                                  // reconnecting works
		if r := e.want(200, "POST", "/v1/server/redeem", e.key, m{"token": tok}); r["player_id"] != p["player_id"] || r["role"] != "player" {
			t.Fatal(r)
		}
	}
	e.want(401, "POST", "/v1/server/redeem", e.key, m{"token": acc})
	e.st.w.Exec(`INSERT INTO servers (id,name,address,key_hash) VALUES ('two','Two','x:1',?)`, hashToken("other"))
	e.want(401, "POST", "/v1/server/redeem", "other", m{"token": tok}) // bound to one server
	if err := userCmd(e.st, []string{"promote", "jose"}); err != nil {
		t.Fatal(err)
	}
	if r := e.want(200, "POST", "/v1/server/redeem", e.key, m{"token": tok}); r["role"] != "admin" {
		t.Fatal(r)
	}
	userCmd(e.st, []string{"ban", "jose"})
	if s, _ := e.call("POST", "/v1/server/redeem", e.key, m{"token": tok}); s == 200 {
		t.Fatal("a banned player joined")
	}
	e.want(403, "POST", "/v1/auth/login", "", m{"username": "Jose", "password": "correct horse"})
}

func TestMapShowsOnlyDiscovered(t *testing.T) {
	e := setup(t)
	acc, acc2 := e.signup("Jose")["access_token"].(string), e.signup("Ana")["access_token"].(string)
	id := e.want(200, "GET", "/v1/me", acc, nil)["id"].(string)
	e.want(401, "PUT", "/v1/server/worlds/earth", acc, m{"name": "Earth", "width": 8192, "depth": 4096})
	for _, w := range []string{"earth", "secret"} {
		e.want(200, "PUT", "/v1/server/worlds/"+w, e.key, m{"name": w, "width": 8192, "depth": 4096, "wraps_x": true})
	}
	rgb := func(v byte) string { return base64.StdEncoding.EncodeToString(bytes.Repeat([]byte{v}, 768)) }
	tiles := []m{}
	for i := range 128 {
		tiles = append(tiles, m{"x": i, "z": 1, "rgb": rgb(byte(i))})
	}
	e.want(200, "POST", "/v1/server/worlds/earth/tiles", e.key, m{"tiles": tiles})
	e.want(400, "POST", "/v1/server/worlds/earth/tiles", e.key, m{"tiles": []m{{"x": 128, "z": 1, "rgb": rgb(1)}}})
	disc := "/v1/server/players/" + id + "/discoveries"
	e.want(200, "POST", disc, e.key, m{"world": "earth", "cells": [][2]int{{3, 1}, {4, 1}, {5, 5}}, "places": []m{{"id": "a", "name": "Harbor", "x": 1, "z": 2}}})
	r := e.want(200, "GET", "/v1/me/map/earth", acc, nil)
	if len(r["tiles"].([]any)) != 2 || len(r["places"].([]any)) != 1 {
		t.Fatal(r)
	}
	if r := e.want(200, "GET", "/v1/me/map/earth", acc2, nil); len(r["tiles"].([]any)) != 0 || len(r["places"].([]any)) != 0 {
		t.Fatal("another player sees it", r)
	}
	if w := e.want(200, "GET", "/v1/me/map", acc, nil)["worlds"].([]any); len(w) != 1 {
		t.Fatal("undiscovered world leaked", w)
	}
	// Only changes come back after the cursor.
	next := func(cur any) map[string]any {
		return e.want(200, "GET", fmt.Sprintf("/v1/me/map/earth?since=%.0f", cur), acc, nil)
	}
	if n := next(r["cursor"]); len(n["tiles"].([]any)) != 0 {
		t.Fatal(n)
	}
	e.want(200, "POST", "/v1/server/worlds/earth/tiles", e.key, m{"tiles": []m{{"x": 3, "z": 1, "rgb": rgb(3)}, {"x": 4, "z": 1, "rgb": rgb(99)}, {"x": 5, "z": 5, "rgb": rgb(1)}}})
	if n := next(r["cursor"]); len(n["tiles"].([]any)) != 2 {
		t.Fatal("want the changed tile and the late one", n)
	}
}

func TestMapPaging(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	id := e.want(200, "GET", "/v1/me", acc, nil)["id"].(string)
	e.want(200, "PUT", "/v1/server/worlds/w", e.key, m{"name": "W", "width": 6400, "depth": 6400})
	rgb := base64.StdEncoding.EncodeToString(make([]byte, 768))
	for z := range 25 {
		var ts []m
		var cs [][2]int
		for x := range 100 {
			ts, cs = append(ts, m{"x": x, "z": z, "rgb": rgb}), append(cs, [2]int{x, z})
		}
		e.want(200, "POST", "/v1/server/players/"+id+"/discoveries", e.key, m{"world": "w", "cells": cs})
		e.want(200, "POST", "/v1/server/worlds/w/tiles", e.key, m{"tiles": ts})
	}
	seen, cur, more := map[string]bool{}, any(0.0), true
	for more {
		r := e.want(200, "GET", fmt.Sprintf("/v1/me/map/w?since=%.0f", cur), acc, nil)
		for _, q := range r["tiles"].([]any) {
			seen[fmt.Sprint(q.(m)["x"], q.(m)["z"])] = true
		}
		cur, more = r["cursor"], r["more"].(bool)
	}
	if len(seen) != 2500 {
		t.Fatal(len(seen))
	}
}

func TestRelease(t *testing.T) {
	e := setup(t)
	dir := t.TempDir()
	os.MkdirAll(filepath.Join(dir, "lib"), 0o755)
	os.WriteFile(filepath.Join(dir, "Globe.exe"), []byte("exe"), 0o755)
	os.WriteFile(filepath.Join(dir, "lib", "a.pck"), []byte("0123456789"), 0o644)
	os.MkdirAll(filepath.Join(dir, "server_data"), 0o755)
	os.WriteFile(filepath.Join(dir, "server_data", "world.db"), []byte("private"), 0o644)
	o := releaseOpts{product: "game", platform: "windows", version: "0.1.0", exe: "Globe.exe", dir: dir, key: filepath.Join(e.st.dir, "k")}
	for want := 1; want <= 2; want++ {
		if r, err := publishRelease(e.st.dir, o); err != nil || r.Build != want {
			t.Fatal(r, err)
		}
	}
	k, _ := loadSigningKey(o.key, false)
	res, _ := http.Get(e.url + "/v1/releases/game/windows")
	b, _ := io.ReadAll(res.Body)
	r, err := openEnvelope(b, k.Public().(ed25519.PublicKey))
	if err != nil || len(r.Files) != 2 || r.Files[1].Path != "lib/a.pck" {
		t.Fatal(r, err)
	}
	q, _ := http.NewRequest("GET", e.url+"/v1/files/"+r.Files[1].SHA256, nil)
	q.Header.Set("Range", "bytes=4-")
	res, _ = http.DefaultClient.Do(q)
	if b, _ := io.ReadAll(res.Body); res.StatusCode != 206 || string(b) != "456789" {
		t.Fatal(res.StatusCode, string(b))
	}
	for _, p := range []string{"/v1/files/..%2f..%2fglobe.db", "/v1/releases/game/..", "/v1/files/main-server.key"} {
		if s, _ := e.call("GET", p, "", nil); s != 404 {
			t.Fatal(p, s)
		}
	}
	if os.Symlink("/etc/passwd", filepath.Join(dir, "x")) != nil {
		return // Windows needs special rights to make links
	}
	if _, err := publishRelease(e.st.dir, o); err == nil {
		t.Fatal("links must be refused")
	}
}

func testCert(t *testing.T) string {
	pub, key, _ := ed25519.GenerateKey(rand.Reader)
	c := &x509.Certificate{SerialNumber: big.NewInt(1), Subject: pkix.Name{CommonName: "globe-server"}}
	b, err := x509.CreateCertificate(rand.Reader, c, c, pub, key)
	if err != nil {
		t.Fatal(err)
	}
	return string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: b}))
}
