package main

import (
	"os"
	"path/filepath"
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
