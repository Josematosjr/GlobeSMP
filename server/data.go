package main

import (
	"database/sql"
	"errors"
	"fmt"
	"io/fs"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strings"

	_ "modernc.org/sqlite"
)

// A set of player data is a folder with backend/globe.db (accounts), backend/main-server.key and world/world.db.

const (
	accountsDB = "globe.db"
	worldDB    = "world.db"
	serverKey  = "main-server.key"
)

func openDB(path, mode string) (*sql.DB, error) {
	if _, err := os.Stat(path); err != nil {
		return nil, err
	}
	u := url.URL{Scheme: "file", Opaque: (&url.URL{Path: filepath.ToSlash(path)}).EscapedPath()}
	db, err := sql.Open("sqlite", u.String()+"?mode="+mode+"&_pragma=busy_timeout(10000)")
	if err == nil {
		db.SetMaxOpenConns(1)
	}
	return db, err
}

// copyDB writes a complete, compact copy, also while the original is in use, and reads the whole copy back.
func copyDB(src, dst string) error {
	db, err := openDB(src, "rw")
	if err != nil {
		return err
	}
	defer db.Close()
	if err := os.MkdirAll(filepath.Dir(dst), 0o700); err != nil {
		return err
	}
	var fine string
	if err := db.QueryRow(`PRAGMA quick_check(1)`).Scan(&fine); err != nil || fine != "ok" {
		return fmt.Errorf("%s is damaged: %s %v", filepath.Base(src), fine, err)
	}
	if _, err := db.Exec(`VACUUM INTO ?`, dst); err != nil {
		os.Remove(dst)
		return fmt.Errorf("copy %s: %w", filepath.Base(src), err)
	}
	f, err := os.OpenFile(dst, os.O_RDWR, 0)
	if err != nil {
		return err
	}
	err = errors.Join(f.Sync(), f.Chmod(0o600), f.Close())
	if err != nil {
		return err
	}
	return integrity(dst)
}

func integrity(path string) error {
	db, err := openDB(path, "ro")
	if err != nil {
		return err
	}
	defer db.Close()
	var fine string
	if err := db.QueryRow(`PRAGMA integrity_check(1)`).Scan(&fine); err != nil || fine != "ok" {
		return fmt.Errorf("%s is damaged: %s %v", filepath.Base(path), fine, err)
	}
	return nil
}

// Counts are numbers that must not get smaller when data is copied or updated, such as "world.players".
type Counts map[string]int64

var plainName = regexp.MustCompile(`^[A-Za-z0-9_]+$`)

// These come and go by themselves.
var comesAndGoes = map[string]bool{"accounts.sessions": true, "accounts.play_tokens": true, "accounts.tiles": true, "world.kept": true, "world.meta": true}

// rows counts the rows of every table, whatever the version.
func rows(set string) (Counts, error) {
	out := Counts{}
	for prefix, p := range map[string]string{"accounts.": filepath.Join(set, "backend", accountsDB), "world.": filepath.Join(set, "world", worldDB)} {
		db, err := openDB(p, "rw")
		if errors.Is(err, fs.ErrNotExist) {
			continue
		} else if err != nil {
			return nil, err
		}
		names := []string{}
		r, err := db.Query(`SELECT name FROM sqlite_schema WHERE type='table' AND name NOT LIKE 'sqlite_%'`)
		if err != nil {
			db.Close()
			return nil, err
		}
		for r.Next() {
			var n string
			if err = r.Scan(&n); err == nil && plainName.MatchString(n) {
				names = append(names, n)
			}
		}
		err = errors.Join(err, r.Err(), r.Close())
		for _, n := range names {
			var c int64
			if err == nil && !comesAndGoes[prefix+n] {
				err = db.QueryRow(`SELECT count(*) FROM "` + n + `"`).Scan(&c)
				out[prefix+n] = c
			}
		}
		db.Close()
		if err != nil {
			return nil, err
		}
	}
	return out, nil
}

// clearedLand is how many records of changed land the game has taken out on purpose since the world began (clear_land in
// store.gd). 0 for worlds of versions before 0.10.0, which didn't count.
func clearedLand(set string) (n int64) {
	db, err := openDB(filepath.Join(set, "world", worldDB), "rw")
	if err != nil {
		return 0
	}
	defer db.Close()
	db.QueryRow(`SELECT CAST(value AS INTEGER) FROM meta WHERE key='cleared'`).Scan(&n)
	return n
}

// lost lists what became fewer. Tables or counts that only one side knows are not compared.
func lost(before, after Counts, onPurpose []string) (out []string) {
	for k, b := range before {
		a, ok := after[k]
		if !ok || a >= b || comesAndGoes[k] {
			continue
		}
		allowed := false
		for _, p := range onPurpose {
			allowed = allowed || p == k
		}
		if !allowed {
			out = append(out, fmt.Sprintf("%s went from %d to %d", strings.ReplaceAll(k, "_", " "), b, a))
		}
	}
	return out
}

// copySet copies player data to an empty folder. Old releases and logs stay behind, they can be made again.
func copySet(src, dst string) error {
	if err := copyDB(filepath.Join(src, "backend", accountsDB), filepath.Join(dst, "backend", accountsDB)); err != nil {
		return err
	}
	if err := copyDB(filepath.Join(src, "world", worldDB), filepath.Join(dst, "world", worldDB)); err != nil && !errors.Is(err, fs.ErrNotExist) {
		return err // without a world.db the game server simply never ran
	}
	return copyExtras(src, dst)
}

// copyExtras takes the small files beside the two databases, such as keys, news and pictures.
func copyExtras(src, dst string) error {
	return filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, _ := filepath.Rel(src, p)
		name := filepath.ToSlash(rel)
		if d.IsDir() {
			// Releases are published again. The game's own backups and damaged files are not part of the data.
			if name == "backend/releases" || name == "world/backups" || strings.HasPrefix(name, "world/damaged-") {
				return filepath.SkipDir
			}
			return os.MkdirAll(filepath.Join(dst, rel), 0o700)
		}
		skip := strings.HasPrefix(name, "backend/"+accountsDB) || strings.HasPrefix(name, "world/"+worldDB) ||
			name == "backend/release-signing.key" || strings.HasSuffix(name, ".tmp") || !strings.Contains(name, "/")
		if skip || !d.Type().IsRegular() {
			return nil
		}
		return copyFile(p, filepath.Join(dst, rel), 0o600)
	})
}

func copyTree(src, dst string) error {
	return filepath.WalkDir(src, func(p string, d fs.DirEntry, err error) error {
		if err != nil || !d.Type().IsRegular() {
			return err
		}
		rel, _ := filepath.Rel(src, p)
		return copyFile(p, filepath.Join(dst, rel), 0o600)
	})
}

// rawCopy takes the files of a database as they are, for data from old kits (which must stay untouched) and damaged data.
func rawCopy(src, dst string) error {
	for _, end := range []string{"", "-wal"} {
		if err := copyFile(src+end, dst+end, 0o600); err != nil && (end == "" || !errors.Is(err, fs.ErrNotExist)) {
			return err
		}
	}
	return nil
}

func dbSize(set string) (n int64) {
	for _, p := range []string{filepath.Join(set, "backend", accountsDB), filepath.Join(set, "world", worldDB)} {
		for _, end := range []string{"", "-wal"} {
			if i, err := os.Stat(p + end); err == nil {
				n += i.Size()
			}
		}
	}
	return n
}
