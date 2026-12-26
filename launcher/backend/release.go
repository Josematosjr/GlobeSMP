package main

import (
	"crypto/ed25519"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"
	"time"
)

type relFile struct {
	Path   string `json:"path"`
	Size   int64  `json:"size"`
	SHA256 string `json:"sha256"`
	Exec   bool   `json:"exec,omitempty"`
}
type manifest struct {
	Product  string    `json:"product"`
	Platform string    `json:"platform"`
	Version  string    `json:"version"`
	Build    int       `json:"build"`
	Exe      string    `json:"exe"`
	Notes    string    `json:"notes"`
	Released string    `json:"released"`
	Files    []relFile `json:"files"`
}

// envelope carries the exact signed bytes, so nobody has to re-create the same JSON to check them.
type envelope struct {
	Payload   string `json:"payload"`
	Signature string `json:"signature"`
}

const sigContext = "globe-release-v1\n"

var (
	productRe = regexp.MustCompile(`^(game|launcher)$`)
	platRe    = regexp.MustCompile(`^(windows|linux)$`)
	versionRe = regexp.MustCompile(`^[0-9A-Za-z][0-9A-Za-z.+-]{0,31}$`)
	pathRe    = regexp.MustCompile(`^[A-Za-z0-9 _.()+@,'-]+(/[A-Za-z0-9 _.()+@,'-]+)*$`)
	shaRe     = regexp.MustCompile(`^[0-9a-f]{64}$`)
)

func loadSigningKey(path string, create bool) (ed25519.PrivateKey, error) {
	b, err := os.ReadFile(path)
	if err == nil {
		seed, err := base64.StdEncoding.DecodeString(strings.TrimSpace(string(b)))
		if err != nil || len(seed) != ed25519.SeedSize {
			return nil, fmt.Errorf("%s is not a signing key", path)
		}
		return ed25519.NewKeyFromSeed(seed), nil
	}
	if !errors.Is(err, fs.ErrNotExist) || !create {
		return nil, err
	}
	seed := randBytes(ed25519.SeedSize)
	f, err := os.OpenFile(path, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o600)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	if _, err := f.WriteString(base64.StdEncoding.EncodeToString(seed)); err != nil {
		return nil, err
	}
	return ed25519.NewKeyFromSeed(seed), f.Sync()
}

func publicKeyText(k ed25519.PrivateKey) string {
	return base64.StdEncoding.EncodeToString(k.Public().(ed25519.PublicKey))
}

func writeAtomic(path string, b []byte, mode os.FileMode) error {
	tmp := path + ".tmp"
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, mode)
	if err != nil {
		return err
	}
	_, err = f.Write(b)
	if err == nil {
		err = f.Sync() // so a power cut can't leave an empty file under the final name
	}
	if e := f.Close(); err == nil {
		err = e
	}
	if err != nil {
		return err
	}
	return os.Rename(tmp, path)
}

// storeFile copies src into the release store under its hash.
func storeFile(src, store string) (string, int64, error) {
	in, err := os.Open(src)
	if err != nil {
		return "", 0, err
	}
	defer in.Close()
	tmp, err := os.CreateTemp(store, "in-*")
	if err != nil {
		return "", 0, err
	}
	defer os.Remove(tmp.Name())
	h := sha256.New()
	n, err := io.Copy(io.MultiWriter(tmp, h), in)
	if err == nil {
		err = tmp.Sync()
	}
	if e := tmp.Close(); err == nil {
		err = e
	}
	if err != nil {
		return "", 0, err
	}
	sum := hex.EncodeToString(h.Sum(nil))
	dst := filepath.Join(store, sum)
	if _, err := os.Stat(dst); err == nil {
		return sum, n, nil
	}
	os.Chmod(tmp.Name(), 0o644)
	return sum, n, os.Rename(tmp.Name(), dst)
}

type releaseOpts struct {
	product, platform, version, exe, dir, notes, key string
	build                                            int // 0 means one higher than the last one
}

func publishRelease(dataDir string, o releaseOpts) (*manifest, error) {
	switch {
	case !productRe.MatchString(o.product):
		return nil, errors.New("--product must be game or launcher")
	case !platRe.MatchString(o.platform):
		return nil, errors.New("--platform must be windows or linux")
	case !versionRe.MatchString(o.version):
		return nil, errors.New("--version must look like 0.1.0")
	case o.dir == "" || o.exe == "":
		return nil, errors.New("--dir and --exe are required")
	}
	key, err := loadSigningKey(o.key, true)
	if err != nil {
		return nil, err
	}
	rel := filepath.Join(dataDir, "releases")
	store := filepath.Join(rel, "files")
	if err := os.MkdirAll(store, 0o755); err != nil {
		return nil, err
	}
	m := &manifest{Product: o.product, Platform: o.platform, Version: o.version, Exe: filepath.ToSlash(o.exe), Notes: o.notes,
		Released: time.Now().UTC().Format(time.RFC3339), Build: 1, Files: []relFile{}}
	out := filepath.Join(rel, o.product+"-"+o.platform+".json")
	if b, err := os.ReadFile(out); err == nil {
		old, err := openEnvelope(b, key.Public().(ed25519.PublicKey))
		if err != nil {
			return nil, fmt.Errorf("the current release %s: %w", out, err)
		}
		m.Build = old.Build + 1
	} else if !errors.Is(err, fs.ErrNotExist) {
		return nil, err
	}
	if o.build > 0 {
		if o.build < m.Build {
			return nil, fmt.Errorf("build %d is not higher than the current release, so launchers would ignore it", o.build)
		}
		m.Build = o.build
	}
	seen, hasExe := map[string]bool{}, false
	err = filepath.WalkDir(o.dir, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			if d.Name() == "server_data" || d.Name() == "server-data" {
				return filepath.SkipDir // a world saved beside the game must never reach players
			}
			return nil
		}
		if !d.Type().IsRegular() {
			return fmt.Errorf("%s is a link or special file, which releases can't contain", p)
		}
		r, _ := filepath.Rel(o.dir, p)
		r = filepath.ToSlash(r)
		if !pathRe.MatchString(r) {
			return fmt.Errorf("rename %q: use plain letters, numbers, spaces and . _ - only", r)
		}
		if low := strings.ToLower(r); seen[low] {
			return fmt.Errorf("%q differs from another file only in upper and lower case, which Windows can't store", r)
		} else {
			seen[low] = true
		}
		sum, n, err := storeFile(p, store)
		if err != nil {
			return err
		}
		m.Files = append(m.Files, relFile{Path: r, Size: n, SHA256: sum, Exec: r == m.Exe || strings.HasSuffix(r, ".sh") || strings.HasSuffix(r, ".so")})
		hasExe = hasExe || r == m.Exe
		return nil
	})
	if err != nil {
		return nil, err
	}
	if !hasExe {
		return nil, fmt.Errorf("%s is not in %s", o.exe, o.dir)
	}
	sort.Slice(m.Files, func(i, j int) bool { return m.Files[i].Path < m.Files[j].Path })
	body, err := json.Marshal(m)
	if err != nil {
		return nil, err
	}
	env, _ := json.Marshal(envelope{base64.StdEncoding.EncodeToString(body),
		base64.StdEncoding.EncodeToString(ed25519.Sign(key, append([]byte(sigContext), body...)))})
	return m, writeAtomic(out, env, 0o644)
}

func openEnvelope(b []byte, pub ed25519.PublicKey) (*manifest, error) {
	var e envelope
	if err := json.Unmarshal(b, &e); err != nil {
		return nil, err
	}
	body, e1 := base64.StdEncoding.DecodeString(e.Payload)
	sig, e2 := base64.StdEncoding.DecodeString(e.Signature)
	if e1 != nil || e2 != nil || !ed25519.Verify(pub, append([]byte(sigContext), body...), sig) {
		return nil, errors.New("was signed with a different key")
	}
	m := &manifest{}
	return m, json.Unmarshal(body, m)
}
