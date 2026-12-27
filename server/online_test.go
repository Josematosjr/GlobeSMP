package main

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"io"
	"strings"
	"testing"
	"time"
)

func TestNote(t *testing.T) {
	pub, key, _ := ed25519.GenerateKey(nil)
	trust := base64.StdEncoding.EncodeToString(pub)
	seal := func(context, body string) []byte {
		b, _ := json.Marshal(map[string][]byte{"payload": []byte(body), "signature": ed25519.Sign(key, []byte(context+body))})
		return b
	}
	good := `{"version":"0.3.1","made":1766730000,"file":"Globe-Server-0.3.1-Linux.tar.gz","size":5,"sha256":"00"}`
	if n, err := openNote(seal(noteContext, good), trust); err != nil || n.id() != "0.3.1-20251226-062000" {
		t.Fatal(n, err)
	}
	if _, err := openNote(seal("globe-release-v1\n", good), trust); err == nil {
		t.Fatal("a signature for something else")
	}
	for _, bad := range []string{strings.Replace(good, "Globe-Server-0.3.1", "../../Globe", 1), strings.Replace(good, "0.3.1\"", "../x\"", 1), strings.Replace(good, "1766730000", "0", 1)} {
		if n, err := openNote(seal(noteContext, bad), trust); err == nil {
			t.Fatal(n)
		}
	}
}

type notes struct{ strings.Builder }

func (*notes) Close() error { return nil }

var _ io.WriteCloser = &notes{}

// Without its accounts the program believes that somebody plays, so these are the warnings.
func TestWarnings(t *testing.T) {
	p := &Program{Home: &Home{dir: t.TempDir(), log: &Log{}, Set: Settings{UpdateWarning: 10}}}
	said := &notes{}
	s := &servers{game: &child{in: said}}
	p.comes(&fresh{"0.3.1-20251226-062000", "/new"})
	for sec := 0; sec < 600; sec += 5 {
		p.coming.at = time.Now().Add(10*time.Minute - time.Duration(sec)*time.Second)
		if p.updateNow(s) {
			t.Fatal("too early", sec)
		}
	}
	want := []string{"10 minutes", "5 minutes", "2 minutes", "one minute"}
	lines := strings.Split(strings.TrimSpace(said.String()), "\n")
	if len(lines) != len(want) {
		t.Fatal(lines)
	}
	for i := range want {
		if !strings.HasPrefix(lines[i], "say Globe updates in "+want[i]+".") {
			t.Fatal(lines[i])
		}
	}
	p.coming.at = time.Now()
	if !p.updateNow(s) || p.next != "/new" {
		t.Fatal("not at the end")
	}
}
