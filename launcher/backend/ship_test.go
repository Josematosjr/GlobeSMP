package main

import "testing"

func TestShipLeftInFlight(t *testing.T) {
	e := setup(t)
	acc := e.signup("Jose")["access_token"].(string)
	me := func() m { t.Helper(); return e.want(200, "GET", "/v1/me", acc, nil) }
	sum := "/v1/server/players/" + me()["id"].(string) + "/summary"
	if me()["ship"] != nil {
		t.Fatal("a new player has no ship")
	}
	ship := func() m {
		return m{"item": "ship_wren", "name": "Wren", "near": "luna", "frame": "space", "pos": []float64{0, 14000.5, -20}, "q": []float64{0, 0.6, 0, 0.8}}
	}
	e.want(200, "PUT", sum, e.key, m{"ship": ship()})
	e.want(200, "PUT", sum, e.key, m{"credits": 5}) // says nothing about the ship
	got, _ := me()["ship"].(m)
	if got["near"] != "luna" || got["pos"].([]any)[1] != 14000.5 || got["q"].([]any)[3] != 0.8 {
		t.Fatal(got)
	}
	wrong := m{"item": "../x", "near": "", "frame": "up", "pos": []float64{1e9, 0, 0}, "q": []float64{0, 0, 0, 0}}
	for k, v := range wrong {
		s := ship()
		s[k] = v
		e.want(400, "PUT", sum, e.key, m{"ship": s})
	}
	e.want(400, "PUT", sum, e.key, m{"ship": 7})
	e.want(200, "PUT", sum, e.key, m{"ship": nil}) // on foot again
	if s := me()["ship"]; s != nil {
		t.Fatal(s)
	}
}
