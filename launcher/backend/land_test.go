package main

import (
	"encoding/json"
	"fmt"
	"testing"
)

func TestLandOnlyWhereDiscovered(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	id := e.want(200, "GET", "/v1/me", acc, nil)["id"].(string)
	for _, w := range []string{"earth", "luna"} {
		e.want(200, "PUT", "/v1/server/worlds/"+w, e.key, m{"name": w, "width": 8192, "depth": 4096, "wraps_x": true})
	}
	land := func(holder string, status int, name string, land m) {
		t.Helper()
		e.want(status, "PUT", "/v1/server/land/"+holder, e.key, m{"name": name, "color": "#3366cc", "emblem": []string{"3366cc------", "------ffffff"}, "land": land})
	}
	see := func(stamp string) (string, m) { // name -> its cells as text
		t.Helper()
		r := e.want(200, "GET", "/v1/me/map/earth?stamp="+stamp, acc, nil)
		got := m{}
		if r["land"] == nil {
			return r["stamp"].(string), nil
		}
		for _, q := range r["land"].([]any) {
			own, _ := q.(m)["own"].(string)
			b, _ := json.Marshal(q.(m)["cells"])
			got[q.(m)["name"].(string)] = own + string(b)
		}
		return r["stamp"].(string), got
	}
	e.want(200, "POST", "/v1/server/players/"+id+"/discoveries", e.key, m{"world": "earth", "cells": [][2]int{{3, 1}, {4, 1}}})

	e.want(401, "PUT", "/v1/server/land/n:7", acc, m{"name": "x", "color": "#000000"})
	land("n:7", 200, "Auria", m{"earth": [][3]int{{3, 1, 15}, {90, 9, 15}}})
	land("n:8", 200, "Hidden", m{"earth": [][3]int{{50, 9, 15}}})
	land("p:p_ben", 200, "Ben", m{"earth": [][3]int{{4, 1, 3}}})
	stamp, got := see("")
	if fmt.Sprint(got) != "map[Auria:[[3,1,15]] Ben:[[4,1,3]]]" {
		t.Fatal(got)
	}
	if again, same := see(stamp); same != nil || again != stamp {
		t.Fatal("sent twice", same)
	}

	// Their own nation and plot show whole, and me says where everything is.
	sum := "/v1/server/players/" + id + "/summary"
	e.want(200, "PUT", sum, e.key, m{"nation": "Auria", "nation_id": "7", "bed": m{"world": "earth", "x": 200, "z": 70}})
	land("p:"+id, 200, "Jose", m{"luna": [][3]int{{2, 2, 15}}})
	stamp, got = see(stamp)
	if fmt.Sprint(got) != "map[Auria:nation[[3,1,15],[90,9,15]] Ben:[[4,1,3]]]" {
		t.Fatal(got)
	}
	homes := func() string {
		b, _ := json.Marshal(e.want(200, "GET", "/v1/me", acc, nil)["homes"])
		return string(b)
	}
	if h := homes(); h != `{"bed":{"world":"earth","x":200,"z":70},"nation":{"world":"earth","x":224,"z":96},"plot":{"world":"luna","x":160,"z":160}}` {
		t.Fatal(h)
	}
	e.want(200, "PUT", sum, e.key, m{"credits": 5}) // says nothing about bed and nation
	if h := homes(); h[:30] != `{"bed":{"world":"earth","x":20` {
		t.Fatal(h)
	}
	e.want(200, "PUT", sum, e.key, m{"nation": "", "nation_id": "", "bed": nil})
	land("p:"+id, 200, "Jose", m{})
	if h := homes(); h != `{"bed":null,"nation":null,"plot":null}` {
		t.Fatal(h)
	}

	// Given up, and forgotten when the server no longer names them.
	land("n:7", 200, "Auria", m{"earth": [][3]int{{90, 9, 15}}})
	if stamp, got = see(stamp); fmt.Sprint(got) != "map[Ben:[[4,1,3]]]" {
		t.Fatal(got)
	}
	e.want(200, "PUT", "/v1/server/land", e.key, m{"holders": []string{"n:7"}})
	if _, got = see(stamp); got == nil || len(got) != 0 {
		t.Fatal(got)
	}

	land("n:7", 400, "Auria", m{"earth": [][3]int{{128, 0, 15}}})
	land("n:7", 400, "Auria", m{"earth": [][3]int{{1, 0, 16}}})
	land("n:7", 404, "Auria", m{"nowhere": [][3]int{{1, 0, 1}}})
	land("x:7", 400, "Auria", m{})
	land("n:7", 400, "", m{})
	e.want(400, "PUT", "/v1/server/land", e.key, m{})
	e.want(400, "PUT", "/v1/server/land/n:7", e.key, m{"name": "A", "color": "red", "land": m{}})
	e.want(400, "PUT", "/v1/server/land/n:7", e.key, m{"name": "A", "color": "#000000", "emblem": []string{"<b>"}, "land": m{}})
	e.want(400, "PUT", sum, e.key, m{"bed": m{"world": "earth", "x": -1, "z": 0}})
}
