package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"runtime"
	"strings"
	"time"
)

// Kit is app/app.json in a kit, written by tools/make_kit.py.
type Kit struct {
	Version  string            `json:"version"`
	Made     int64             `json:"made"` // seconds since 1970. The newer kit wins.
	Notes    string            `json:"notes"`
	Releases []Release         `json:"releases"`        // what players' launchers download
	Fewer    []string          `json:"fewer,omitempty"` // counts that this version lowers on purpose, for example "world.things"
	Files    map[string]string `json:"files"`           // SHA-256 of every file, so a half unzipped kit is noticed
	Key      string            `json:"key,omitempty"`   // public key of the releases in signed/, or "" if this computer signs them
	dir      string
}
type Release struct {
	Product  string `json:"product"`
	Platform string `json:"platform"`
	Version  string `json:"version"`
	Exe      string `json:"exe"`
	Dir      string `json:"dir"`
}

var kitVersionRe = regexp.MustCompile(`^[0-9A-Za-z][0-9A-Za-z.+-]{0,31}$`)

func (k *Kit) id() string {
	return k.Version + "-" + time.Unix(k.Made, 0).UTC().Format("20060102-150405")
}

func loadKit(dir string) (*Kit, error) {
	k := &Kit{dir: dir}
	if err := readJSON(filepath.Join(dir, "app.json"), k); err != nil {
		return nil, err
	}
	if !kitVersionRe.MatchString(k.Version) || k.Made <= 0 {
		return nil, fmt.Errorf("%s is not a Globe Server version", dir)
	}
	return k, nil
}

func (h *Home) app(id string) (*Kit, error) { return loadKit(h.path("app", id)) }

func exeName(n string) string {
	if runtime.GOOS == "windows" {
		return n + ".exe"
	}
	return n
}
func (k *Kit) backend() string { return filepath.Join(k.dir, exeName("globe-backend")) }
func (k *Kit) game() string {
	if runtime.GOOS == "windows" {
		return filepath.Join(k.dir, "game-windows", "Globe.exe")
	}
	return filepath.Join(k.dir, "game-linux", "Globe.x86_64")
}

// install copies a kit's app folder into the home and checks every file.
func (h *Home) install(k *Kit) (*Kit, error) {
	dst := h.path("app", k.id())
	if have, err := loadKit(dst); err == nil {
		return have, nil // the folder gets its name only when it is complete
	}
	tmp := h.path("app", "new-"+k.id())
	os.RemoveAll(tmp)
	for name, want := range k.Files {
		if !filepath.IsLocal(filepath.FromSlash(name)) {
			return nil, fmt.Errorf("the kit names a file outside its folder: %s", name)
		}
		src, to := filepath.Join(k.dir, filepath.FromSlash(name)), filepath.Join(tmp, filepath.FromSlash(name))
		mode := os.FileMode(0o644)
		if i, err := os.Stat(src); err == nil && i.Mode()&0o100 != 0 {
			mode = 0o755
		}
		if b := filepath.Base(to); b == "globe-backend" || b == "Globe-Server" || strings.HasSuffix(b, ".x86_64") || strings.HasSuffix(b, ".sh") {
			mode = 0o755 // unzipping on Linux can lose this
		}
		if err := copyFile(src, to, mode); err != nil {
			os.RemoveAll(tmp)
			return nil, fmt.Errorf("copy %s: %w", name, err)
		}
		if got, err := sumFile(to); err != nil || got != want {
			os.RemoveAll(tmp)
			return nil, fmt.Errorf("%s in the new version is damaged or was changed. Unzip the whole kit again", name)
		}
	}
	if err := copyFile(filepath.Join(k.dir, "app.json"), filepath.Join(tmp, "app.json"), 0o644); err != nil {
		os.RemoveAll(tmp)
		return nil, err
	}
	if err := os.Rename(tmp, dst); err != nil {
		return nil, err
	}
	return loadKit(dst)
}

func sumFile(p string) (string, error) {
	f, err := os.Open(p)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	_, err = io.Copy(h, f)
	return hex.EncodeToString(h.Sum(nil)), err
}

func treeSize(dir string) (n int64) {
	filepath.WalkDir(dir, func(_ string, d os.DirEntry, err error) error {
		if err == nil && d.Type().IsRegular() {
			if i, err := d.Info(); err == nil {
				n += i.Size()
			}
		}
		return nil
	})
	return n
}

func mb(n int64) string { return fmt.Sprintf("%.0f MB", float64(n)/(1<<20)) }

// room makes sure that an update can't run into a full disk halfway.
func (h *Home) room(need int64) error {
	free, err := freeSpace(h.dir)
	if err != nil {
		return nil // unknown, so rely on every write being checked
	}
	need += 100 << 20 // for the world to keep growing
	if free < need {
		return fmt.Errorf("not enough free space on the disk: %s are free and this needs %s", mb(free), mb(need))
	}
	return nil
}

// signedFor is the folder with the releases of a version that were signed where the key is. A kit also brings those of
// the versions before it with higher numbers, because launchers never go to a lower one: that is the way back.
func (k *Kit) signedFor(id string) string {
	if id == k.id() {
		return filepath.Join(k.dir, "signed")
	}
	return filepath.Join(k.dir, "signed", "back", id)
}

func signedName(r Release) string { return r.Product + "-" + r.Platform + ".json" }

// signedBuild reads the number of a signed release. The backend checks the signature.
func signedBuild(file string) (int, error) {
	var e struct{ Payload []byte }
	var m struct{ Build int }
	err := readJSON(file, &e)
	if err == nil {
		err = json.Unmarshal(e.Payload, &m)
	}
	if err == nil && m.Build <= 0 {
		err = fmt.Errorf("%s has no number", file)
	}
	return m.Build, err
}

// wayBack tells whether launchers can be sent back from version k to version to.
func (k *Kit) wayBack(to *Kit) error {
	if to.Key == "" { // signed here
		return nil
	}
	for _, r := range to.Releases {
		if _, err := signedBuild(filepath.Join(k.signedFor(to.id()), signedName(r))); err != nil {
			return fmt.Errorf("version %s has no signed way back to %s", k.Version, to.Version)
		}
	}
	return nil
}
