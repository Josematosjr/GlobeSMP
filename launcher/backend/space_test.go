package main

import (
	"bytes"
	"database/sql"
	"image"
	"image/png"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"testing"
)

func (e *env) putRaw(want int, path, token string, b []byte) {
	e.t.Helper()
	r, _ := http.NewRequest("PUT", e.url+path, bytes.NewReader(b))
	r.Header.Set("Authorization", "Bearer "+token)
	res, err := http.DefaultClient.Do(r)
	if err != nil {
		e.t.Fatal(err)
	}
	defer res.Body.Close()
	if res.StatusCode != want {
		msg, _ := io.ReadAll(res.Body)
		e.t.Fatalf("PUT %s: got %d, want %d: %s", path, res.StatusCode, want, msg)
	}
}

func pic(w, h int, shade uint8) []byte {
	im := image.NewGray(image.Rect(0, 0, w, h))
	im.Pix[0] = shade
	var b bytes.Buffer
	png.Encode(&b, im)
	return b.Bytes()
}

func TestUniverse(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	earth := m{"id": "earth", "name": "Earth", "kind": "planet", "radius": 50196.2, "pos": []float64{0, 0, 0}, "day_minutes": 20, "air": "#7db8f0"}
	luna := m{"id": "luna", "name": "Luna", "kind": "moon", "parent": "earth", "radius": 12549, "pos": []float64{150000, 24000, 170000}, "day_minutes": 40}
	sun := []float64{-0.8, 0, 0.6}

	if u := e.want(200, "GET", "/v1/universe", "", nil); u["universe"] != nil || u["time"] != nil {
		t.Fatal(u)
	}
	e.want(401, "PUT", "/v1/server/universe", acc, m{"sun": sun, "bodies": []m{earth}})
	e.want(400, "PUT", "/v1/server/universe", e.key, m{"sun": sun, "bodies": []m{luna}}) // no such parent
	e.want(400, "PUT", "/v1/server/universe", e.key, m{"sun": []float64{0, 0, 0}, "bodies": []m{earth}})
	e.want(400, "PUT", "/v1/server/universe", e.key, m{"sun": sun, "bodies": []m{earth, earth}})
	e.want(200, "PUT", "/v1/server/universe", e.key, m{"sun": sun, "bodies": []m{earth, luna}})
	e.want(200, "POST", "/v1/server/heartbeat", e.key, m{"players": 1, "max_players": 50, "time": 1234.5})
	e.want(200, "POST", "/v1/server/heartbeat", e.key, m{"players": 1, "max_players": 50}) // an older game server
	u := e.want(200, "GET", "/v1/universe", "", nil)
	if n := len(u["universe"].(m)["bodies"].([]any)); n != 2 {
		t.Fatal(u)
	}
	if s := u["time"].(float64); s < 1234.5 || s > 1240 {
		t.Fatal("time", s)
	}
}

func TestOrbitImages(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	path := "/v1/server/worlds/earth/orbit"
	e.putRaw(404, path, e.key, pic(128, 64, 1)) // not registered yet
	e.want(200, "PUT", "/v1/server/worlds/earth", e.key, m{"name": "Earth", "width": 1024, "depth": 512, "wraps_x": true})
	e.putRaw(401, path, acc, pic(128, 64, 1))
	e.putRaw(400, path, e.key, pic(128, 128, 1))
	e.putRaw(400, path, e.key, []byte("not a picture"))
	e.putRaw(400, path, e.key, pic(128, 64, 1)[:60])
	e.putRaw(413, path, e.key, make([]byte, maxOrbitImage+1))
	sha := ""
	for _, shade := range []uint8{1, 2} {
		img := pic(128, 64, shade)
		e.putRaw(200, path, e.key, img)
		old := sha
		sha = e.want(200, "GET", "/v1/universe", "", nil)["orbits"].(m)["earth"].(string)
		res, err := http.Get(e.url + "/v1/orbits/" + sha)
		if err != nil {
			t.Fatal(err)
		}
		got, _ := io.ReadAll(res.Body)
		res.Body.Close()
		if !bytes.Equal(got, img) || old == sha {
			t.Fatal("wrong picture")
		}
	}
	e.putRaw(200, "/v1/server/worlds/earth/glow", e.key, pic(128, 64, 3))
	if g := e.want(200, "GET", "/v1/universe", "", nil)["glows"].(m)["earth"]; g == nil || g == sha {
		t.Fatal("night lights", g)
	}
	if ents, _ := os.ReadDir(filepath.Join(e.st.dir, "orbits")); len(ents) != 2 {
		t.Fatal("the replaced picture is still there", ents)
	}
}

// The home screen shows the last planet or moon, also after the player docks at a station.
func TestLastGlobe(t *testing.T) {
	e := setup(t)
	a := e.signup("Jose")
	acc := a["access_token"].(string)
	id := e.want(200, "GET", "/v1/me", acc, nil)["id"].(string)
	for w, wraps := range map[string]bool{"earth": true, "luna": true, "meridian": false} {
		e.want(200, "PUT", "/v1/server/worlds/"+w, e.key, m{"name": w, "width": 1024, "depth": 512, "wraps_x": wraps})
	}
	globe := func(want any) {
		t.Helper()
		if me := e.want(200, "GET", "/v1/me", acc, nil); me["globe"] != want {
			t.Fatalf("got %v, want %v", me["globe"], want)
		}
	}
	globe(nil)
	for _, w := range []string{"earth", "meridian"} { // from discoveries, for players from before this was kept
		e.want(200, "POST", "/v1/server/players/"+id+"/discoveries", e.key, m{"world": w, "cells": [][2]int{{0, 0}}})
	}
	globe("earth")
	sum := "/v1/server/players/" + id + "/summary"
	e.want(200, "PUT", sum, e.key, m{"world": "luna"})
	globe("luna")
	e.want(200, "PUT", sum, e.key, m{"world": "meridian"})
	globe("luna")
	if me := e.want(200, "GET", "/v1/me", acc, nil); me["world"] != "meridian" {
		t.Fatal(me)
	}
}

func TestOldDatabaseGetsNewColumns(t *testing.T) {
	dir := t.TempDir()
	db, err := sql.Open("sqlite", filepath.Join(dir, "globe.db"))
	if err != nil {
		t.Fatal(err)
	}
	if _, err := db.Exec(schema); err != nil { // the schema is still the first release's
		t.Fatal(err)
	}
	db.Close()
	for range 2 {
		st, err := openStore(dir)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := st.w.Exec(`UPDATE players SET globe='earth'`); err != nil {
			t.Fatal(err)
		}
		st.Close()
	}
}
