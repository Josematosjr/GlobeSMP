package main

import (
	"strings"
	"testing"
)

func TestLinks(t *testing.T) {
	if _, err := readLinks(linksFile); err != nil {
		t.Fatal("links.json: ", err)
	}
	l, err := readLinks([]byte(`{"donate":"https://ko-fi.com/globe","youtube":""}`))
	if err != nil || l.Donate == nil || *l.Donate != "https://ko-fi.com/globe" || l.YouTube != nil {
		t.Fatal(l, err)
	}
	for _, s := range []string{"javascript:alert(1)", "http://ko-fi.com/globe", "ko-fi.com/globe", "https://"} {
		if l, _ := readLinks([]byte(`{"donate":"` + s + `"}`)); l.Donate != nil {
			t.Fatal(s)
		}
	}
	e := setup(t)
	if got := e.want(200, "GET", "/v1/links", "", nil); len(got) != 2 {
		t.Fatal(got)
	}
}

// Visitors hear which nations there are, and nothing about where they live or who the players are.
func TestCommunity(t *testing.T) {
	e := setup(t)
	id := e.want(200, "GET", "/v1/me", e.signup("Jose")["access_token"].(string), nil)["id"].(string)
	e.want(200, "PUT", "/v1/server/worlds/earth", e.key, m{"name": "Earth", "width": 8192, "depth": 4096, "wraps_x": true})
	e.want(200, "PUT", "/v1/server/players/"+id+"/summary", e.key, m{"playtime_s": 7300})
	for h, name := range map[string]string{"n:1": "Auria", "p:" + id: "Jose's land"} {
		e.want(200, "PUT", "/v1/server/land/"+h, e.key, m{"name": name, "color": "#3f86d8", "land": m{"earth": [][3]int{{3, 4, 15}}}})
	}
	got := e.want(200, "GET", "/v1/community", "", nil)
	list := got["nations"].([]any)
	if got["players"] != 1.0 || got["hours"] != 2.0 || len(list) != 1 || list[0].(m)["name"] != "Auria" {
		t.Fatal(got)
	}
	for k := range list[0].(m) {
		if !strings.Contains("name color emblem", k) {
			t.Fatal("says more than it should: ", k)
		}
	}
}
