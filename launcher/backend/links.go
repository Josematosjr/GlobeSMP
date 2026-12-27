package main

import (
	_ "embed"
	"encoding/json"
	"net/http"
	"net/url"
)

// Where people can help with the costs of Globe, and later its YouTube channel. links.json is the only place for these
// addresses: the website and the launcher both ask here, and show nothing for one that is empty.

//go:embed links.json
var linksFile []byte

type links struct {
	Donate  *string `json:"donate"`
	YouTube *string `json:"youtube"`
}

// readLinks keeps only addresses that are safe to open.
func readLinks(b []byte) (links, error) {
	var in struct{ Donate, YouTube string }
	if err := json.Unmarshal(b, &in); err != nil {
		return links{}, err
	}
	web := func(s string) *string {
		if u, err := url.Parse(s); err != nil || u.Scheme != "https" || u.Host == "" {
			return nil
		}
		return &s
	}
	return links{web(in.Donate), web(in.YouTube)}, nil
}

var siteLinks = func() links {
	l, err := readLinks(linksFile)
	if err != nil {
		panic("links.json: " + err.Error()) // built in, so a test finds it first
	}
	return l
}()

func (a *API) getLinks(http.ResponseWriter, *http.Request) (any, error) { return siteLinks, nil }
