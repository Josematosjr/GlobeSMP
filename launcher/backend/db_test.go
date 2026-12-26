package main

import (
	"database/sql"
	"errors"
	"os"
	"path/filepath"
	"testing"
)

func rawDB(t *testing.T, dir string, stmts ...string) {
	t.Helper()
	db, err := sql.Open("sqlite", filepath.Join(dir, "globe.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	for _, q := range stmts {
		if _, err := db.Exec(q); err != nil {
			t.Fatal(q, err)
		}
	}
}

func openCode(dir string) string {
	st, err := openStore(dir)
	if err == nil {
		st.Close()
		return "ok"
	}
	var p *problem
	if errors.As(err, &p) {
		return p.Code
	}
	return err.Error()
}

const someone = `INSERT INTO players (id,username,password_hash,recovery_hash,created_at) VALUES ('p1','Jo','x','y',1)`

// The schema is still the first release's, which had no format number.
func TestUpgradeFromFirstRelease(t *testing.T) {
	for _, already := range []string{"", `ALTER TABLE players ADD COLUMN globe TEXT`} {
		dir := t.TempDir()
		stmts := []string{schema, someone}
		if already != "" {
			stmts = append(stmts, already)
		}
		rawDB(t, dir, stmts...)
		for range 2 {
			st, err := openStore(dir)
			if err != nil {
				t.Fatal(err)
			}
			var v, n int
			st.r.QueryRow(`PRAGMA user_version`).Scan(&v)
			st.r.QueryRow(`SELECT count(*) FROM players WHERE username='Jo' AND globe IS NULL`).Scan(&n)
			if v != len(steps) || n != 1 {
				t.Fatal(v, n)
			}
			st.Close()
		}
	}
}

func TestFailedUpgradeChangesNothing(t *testing.T) {
	dir := t.TempDir()
	rawDB(t, dir, schema, someone)
	real := steps
	defer func() { steps = real }()
	steps = append(append([]func(*sql.Tx) error{}, real...), func(t *sql.Tx) error {
		if _, err := t.Exec(`DROP TABLE places`); err != nil {
			return err
		}
		return errors.New("on purpose")
	})
	if c := openCode(dir); c != "upgrade" {
		t.Fatal(c)
	}
	db, _ := sql.Open("sqlite", filepath.Join(dir, "globe.db"))
	defer db.Close()
	var v, places, cols int
	db.QueryRow(`PRAGMA user_version`).Scan(&v)
	db.QueryRow(`SELECT count(*) FROM sqlite_schema WHERE name='places'`).Scan(&places)
	db.QueryRow(`SELECT count(*) FROM pragma_table_info('players') WHERE name='globe'`).Scan(&cols)
	if v != 0 || places != 1 || cols != 0 {
		t.Fatal(v, places, cols)
	}
}

func TestRefusesNewerAndDamaged(t *testing.T) {
	dir := t.TempDir()
	rawDB(t, dir, schema, `PRAGMA user_version=99`)
	if c := openCode(dir); c != "newer" {
		t.Fatal(c)
	}
	dir = t.TempDir()
	rawDB(t, dir, schema, someone)
	p := filepath.Join(dir, "globe.db")
	b, _ := os.ReadFile(p)
	for i := 4096; i+300 < len(b); i += 4096 {
		copy(b[i:], make([]byte, 300))
	}
	os.WriteFile(p, b, 0o600)
	if c := openCode(dir); c != "damaged" {
		t.Fatal(c)
	}
}

func TestReleaseBuildNumber(t *testing.T) {
	dir, game := t.TempDir(), t.TempDir()
	os.WriteFile(filepath.Join(game, "Globe.x86_64"), []byte("x"), 0o755)
	o := releaseOpts{product: "game", platform: "linux", version: "0.2.0", exe: "Globe.x86_64", dir: game, key: filepath.Join(dir, "k"), build: 7}
	if m, err := publishRelease(dir, o); err != nil || m.Build != 7 {
		t.Fatal(m, err)
	}
	if _, err := publishRelease(dir, o); err == nil {
		t.Fatal("the same build number was accepted twice")
	}
	o.build = 0
	if m, err := publishRelease(dir, o); err != nil || m.Build != 8 {
		t.Fatal(m, err)
	}
}
