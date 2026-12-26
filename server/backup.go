package main

import (
	"compress/gzip"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"
)

// Backup is backup.json in a folder of backups/. Each folder is complete by itself.
type Backup struct {
	At     time.Time         `json:"at"`
	Kind   string            `json:"kind"`   // auto, update, return, restore, import or asked
	App    string            `json:"app"`    // the version that wrote this data
	Build  int               `json:"build"`  // so that a home rebuilt from backups keeps counting upwards
	Tested bool              `json:"tested"` // restored to a scratch folder and read by the game and the backend
	Counts Counts            `json:"counts"`
	Files  map[string]string `json:"files"` // SHA-256 before packing
	name   string
}

const (
	backupEvery = time.Hour
	testEvery   = 24 * time.Hour
	keepHours   = 24
	keepDays    = 14
	keepWeeks   = 8
	keepOther   = 5 // of every other kind
	keepAlways  = 3
)

// backup writes a copy of the data in use, then restores it to a scratch folder to prove that it can be read.
// With test, the game and the backend of the version in use open the restored copy as well.
func (h *Home) backup(ctx context.Context, kind string, test bool) (*Backup, error) {
	set := h.data(h.State.Data)
	h.makeRoom(dbSize(set) * 3)
	if err := h.room(dbSize(set) * 3); err != nil {
		return nil, err
	}
	b := &Backup{At: time.Now().UTC().Truncate(time.Second), Kind: kind, App: h.State.App, Build: h.State.Build, Files: map[string]string{}}
	b.name = b.At.Format("20060102-150405") + "-" + kind
	plain, tmp := h.path("scratch", "backup"), h.path("backups", "new-"+b.name)
	back := h.path("scratch", "restored")
	for _, d := range []string{plain, tmp, back} {
		os.RemoveAll(d)
	}
	defer func() {
		for _, d := range []string{plain, tmp, back} {
			os.RemoveAll(d)
		}
	}()
	// The world first: the accounts copied after it then know everyone who is in it.
	if err := copyDB(filepath.Join(set, "world", worldDB), filepath.Join(plain, "world", worldDB)); err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	if err := copyDB(filepath.Join(set, "backend", accountsDB), filepath.Join(plain, "backend", accountsDB)); err != nil {
		return nil, err
	}
	if err := copyExtras(filepath.Join(set, "backend"), filepath.Join(plain, "backend")); err != nil {
		return nil, err
	}
	if err := copyFile(h.path("release-signing.key"), filepath.Join(plain, "release-signing.key"), 0o600); err != nil && !os.IsNotExist(err) {
		return nil, err
	}
	err := filepath.WalkDir(plain, func(p string, d fs.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return err
		}
		rel, _ := filepath.Rel(plain, p)
		rel = filepath.ToSlash(rel)
		b.Files[rel], err = pack(p, filepath.Join(tmp, filepath.FromSlash(rel)+".gz"))
		return err
	})
	if err != nil {
		return nil, err
	}
	os.RemoveAll(plain)
	if err := unpack(tmp, b, back); err != nil {
		return nil, fmt.Errorf("the backup can't be read back: %w", err)
	}
	if b.Counts, err = rows(back); err != nil {
		return nil, fmt.Errorf("the backup can't be read back: %w", err)
	}
	if test {
		k, err := h.app(h.State.App)
		if err != nil {
			return nil, err
		}
		more, _, err := checkSet(ctx, k, back)
		if err != nil {
			return nil, fmt.Errorf("the backup can't be used: %w", err)
		}
		for n, v := range more {
			b.Counts[n] = v
		}
		b.Tested = true
	}
	j, _ := json.MarshalIndent(b, "", "  ")
	if err := writeAtomic(filepath.Join(tmp, "backup.json"), j); err != nil {
		return nil, err
	}
	if err := os.Rename(tmp, h.path("backups", b.name)); err != nil {
		return nil, err
	}
	syncDir(h.path("backups"))
	h.prune(h.path("backups"), false)
	h.copyAway(b)
	return b, nil
}

// pack packs a file and returns the checksum of what is inside.
func pack(src, dst string) (string, error) {
	in, err := os.Open(src)
	if err != nil {
		return "", err
	}
	defer in.Close()
	if err := os.MkdirAll(filepath.Dir(dst), 0o700); err != nil {
		return "", err
	}
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o600)
	if err != nil {
		return "", err
	}
	z, _ := gzip.NewWriterLevel(out, gzip.BestSpeed)
	sum := sha256.New()
	_, err = io.Copy(io.MultiWriter(z, sum), in)
	for _, f := range []func() error{z.Close, out.Sync, out.Close} {
		if e := f(); err == nil {
			err = e
		}
	}
	return hex.EncodeToString(sum.Sum(nil)), err
}

// unpack restores a backup to a folder and checks every file against its checksum.
func unpack(dir string, b *Backup, dst string) error {
	for name, want := range b.Files {
		if !filepath.IsLocal(filepath.FromSlash(name)) {
			return fmt.Errorf("the backup names a file outside its folder: %s", name)
		}
		if err := unzip(filepath.Join(dir, filepath.FromSlash(name)+".gz"), filepath.Join(dst, filepath.FromSlash(name)), want); err != nil {
			return fmt.Errorf("%s: %w", name, err)
		}
	}
	for _, p := range []string{filepath.Join(dst, "backend", accountsDB), filepath.Join(dst, "world", worldDB)} {
		if err := integrity(p); err != nil && !os.IsNotExist(err) {
			return err
		}
	}
	return nil
}

func unzip(src, dst, want string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	z, err := gzip.NewReader(in)
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(dst), 0o700); err != nil {
		return err
	}
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0o600)
	if err != nil {
		return err
	}
	sum := sha256.New()
	_, err = io.Copy(io.MultiWriter(out, sum), z)
	for _, f := range []func() error{out.Sync, out.Close} {
		if e := f(); err == nil {
			err = e
		}
	}
	if err == nil && hex.EncodeToString(sum.Sum(nil)) != want {
		err = fmt.Errorf("is damaged")
	}
	return err
}

// backups lists the complete ones, newest first.
func backups(dir string) (out []*Backup) {
	es, _ := os.ReadDir(dir)
	for _, e := range es {
		b := &Backup{name: e.Name()}
		if !strings.HasPrefix(e.Name(), "new-") && readJSON(filepath.Join(dir, e.Name(), "backup.json"), b) == nil && b.Files["backend/"+accountsDB] != "" {
			out = append(out, b)
		}
	}
	sort.Slice(out, func(i, j int) bool { return out[i].name > out[j].name })
	return out
}

// spare picks what can go: beyond one per hour, day and week for the regular ones, and beyond a few of every other kind.
func spare(all []*Backup, tight bool) (out []*Backup) {
	hours, days, weeks, others := map[string]bool{}, map[string]bool{}, map[string]bool{}, map[string]int{}
	tested := false
	for i, b := range all {
		keep := i < keepAlways
		if b.Tested && !tested {
			keep, tested = true, true
		}
		if tight {
			keep = keep || i < keepAlways*2
		} else if b.Kind != "auto" {
			others[b.Kind]++
			keep = keep || others[b.Kind] <= keepOther
		} else {
			y, w := b.At.ISOWeek()
			for _, s := range []struct {
				seen map[string]bool
				key  string
				max  int
			}{{hours, b.At.Format("2006010215"), keepHours}, {days, b.At.Format("20060102"), keepDays}, {weeks, fmt.Sprint(y, w), keepWeeks}} {
				if !s.seen[s.key] && len(s.seen) < s.max {
					s.seen[s.key] = true
					keep = true
				}
			}
		}
		if !keep {
			out = append(out, b)
		}
	}
	return out
}

func (h *Home) prune(dir string, tight bool) {
	for _, b := range spare(backups(dir), tight) {
		os.RemoveAll(filepath.Join(dir, b.name))
	}
}

// makeRoom gives up older backups when the disk is getting full, but never the newest ones.
func (h *Home) makeRoom(need int64) {
	if free, err := freeSpace(h.dir); err == nil && free < need+(300<<20) {
		if n := len(spare(backups(h.path("backups")), true)); n > 0 {
			h.say("The disk is nearly full, so %d older backups are removed. The newest ones stay.", n)
			h.prune(h.path("backups"), true)
		}
	}
}

// copyAway puts the backup in a second place, such as another disk, if settings.json names one.
func (h *Home) copyAway(b *Backup) {
	to := h.Set.BackupCopyTo
	if to == "" {
		return
	}
	tmp := filepath.Join(to, "new-"+b.name)
	os.RemoveAll(tmp)
	src := h.path("backups", b.name)
	err := os.MkdirAll(to, 0o700)
	if err == nil {
		err = filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() {
				return err
			}
			rel, _ := filepath.Rel(src, p)
			return copyFile(p, filepath.Join(tmp, rel), 0o600)
		})
	}
	if err == nil {
		err = os.Rename(tmp, filepath.Join(to, b.name))
	}
	if err != nil {
		os.RemoveAll(tmp)
		h.say("WARNING: the backup is fine here, but could not be copied to %s: %v", to, err)
		return
	}
	h.prune(to, false)
}
