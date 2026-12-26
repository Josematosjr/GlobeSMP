package main

import (
	"database/sql"
	"fmt"
	"net/url"
	"os"
	"path/filepath"
	"time"

	_ "modernc.org/sqlite"
)

// Store keeps one writing connection, so revisions always commit in order,
// and a separate pool for reads.
type Store struct {
	w, r *sql.DB
	dir  string
}

const schema = `
CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v INTEGER NOT NULL) STRICT;
INSERT OR IGNORE INTO meta VALUES ('rev', 0);
CREATE TABLE IF NOT EXISTS players (
  id TEXT PRIMARY KEY,
  username TEXT NOT NULL UNIQUE COLLATE NOCASE,
  password_hash TEXT NOT NULL,
  recovery_hash TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'player' CHECK (role IN ('player','admin')),
  banned INTEGER NOT NULL DEFAULT 0 CHECK (banned IN (0,1)),
  created_at INTEGER NOT NULL,
  world TEXT, x INTEGER, z INTEGER, credits INTEGER, nation TEXT,
  playtime_s INTEGER NOT NULL DEFAULT 0,
  last_seen INTEGER
) STRICT;
CREATE TABLE IF NOT EXISTS sessions (
  id TEXT PRIMARY KEY,
  player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  access_hash TEXT NOT NULL UNIQUE,
  access_expires INTEGER NOT NULL,
  refresh_hash TEXT NOT NULL UNIQUE,
  prev_refresh_hash TEXT,
  rotated_at INTEGER NOT NULL,
  idle_expires INTEGER NOT NULL,
  expires INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS sessions_player ON sessions(player_id);
CREATE INDEX IF NOT EXISTS sessions_prev ON sessions(prev_refresh_hash);
CREATE TABLE IF NOT EXISTS servers (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  address TEXT NOT NULL,
  key_hash TEXT NOT NULL UNIQUE,
  is_default INTEGER NOT NULL DEFAULT 0,
  players INTEGER NOT NULL DEFAULT 0,
  max_players INTEGER NOT NULL DEFAULT 0,
  last_heartbeat INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE TABLE IF NOT EXISTS play_tokens (
  hash TEXT PRIMARY KEY,
  session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
  player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  server_id TEXT NOT NULL REFERENCES servers(id) ON DELETE CASCADE,
  expires INTEGER NOT NULL
) STRICT;
CREATE INDEX IF NOT EXISTS play_tokens_session ON play_tokens(session_id);
CREATE INDEX IF NOT EXISTS play_tokens_player ON play_tokens(player_id);
CREATE TABLE IF NOT EXISTS worlds (
  id TEXT PRIMARY KEY, name TEXT NOT NULL,
  width INTEGER NOT NULL CHECK (width > 0), depth INTEGER NOT NULL CHECK (depth > 0),
  wraps_x INTEGER NOT NULL DEFAULT 1, ord INTEGER NOT NULL DEFAULT 0
) STRICT;
CREATE TABLE IF NOT EXISTS tiles (
  world TEXT NOT NULL REFERENCES worlds(id), x INTEGER NOT NULL, z INTEGER NOT NULL,
  rgb BLOB NOT NULL CHECK (length(rgb) = 768), rev INTEGER NOT NULL,
  PRIMARY KEY (world, x, z)
) STRICT, WITHOUT ROWID;
CREATE TABLE IF NOT EXISTS discoveries (
  player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  world TEXT NOT NULL REFERENCES worlds(id), x INTEGER NOT NULL, z INTEGER NOT NULL,
  rev INTEGER NOT NULL,
  PRIMARY KEY (player_id, world, x, z)
) STRICT, WITHOUT ROWID;
CREATE TABLE IF NOT EXISTS places (
  player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  world TEXT NOT NULL REFERENCES worlds(id), id TEXT NOT NULL,
  name TEXT NOT NULL, kind TEXT NOT NULL, x INTEGER NOT NULL, z INTEGER NOT NULL,
  found_at INTEGER NOT NULL,
  PRIMARY KEY (player_id, world, id)
) STRICT, WITHOUT ROWID;
`

// Columns added after the first release, for databases that already exist.
var added = []struct{ table, name, def string }{
	{"players", "globe", "TEXT"},
	{"players", "ship", "TEXT"},
	{"servers", "universe", "TEXT"},
	{"servers", "game_time", "REAL"},
	{"servers", "game_time_ms", "INTEGER NOT NULL DEFAULT 0"},
	{"worlds", "orbit", "TEXT"},
	{"worlds", "glow", "TEXT"},
}

func addColumns(db *sql.DB) error {
	for _, c := range added {
		var n int
		if err := db.QueryRow(`SELECT count(*) FROM pragma_table_info(?) WHERE name=?`, c.table, c.name).Scan(&n); err != nil {
			return err
		}
		if n == 0 {
			if _, err := db.Exec("ALTER TABLE " + c.table + " ADD COLUMN " + c.name + " " + c.def); err != nil {
				return err
			}
		}
	}
	return nil
}

func now() int64 { return time.Now().Unix() }

func openStore(dir string) (*Store, error) {
	if err := os.MkdirAll(dir, 0o700); err != nil {
		return nil, err
	}
	q := url.Values{}
	for _, p := range []string{"busy_timeout(5000)", "journal_mode(WAL)", "foreign_keys(1)", "synchronous(NORMAL)"} {
		q.Add("_pragma", p)
	}
	path := filepath.ToSlash(filepath.Join(dir, "globe.db"))
	w, err := sql.Open("sqlite", "file:"+path+"?_txlock=immediate&"+q.Encode())
	if err != nil {
		return nil, err
	}
	w.SetMaxOpenConns(1)
	if _, err := w.Exec(schema); err != nil {
		return nil, fmt.Errorf("prepare database: %w", err)
	}
	if err := addColumns(w); err != nil {
		return nil, fmt.Errorf("update database: %w", err)
	}
	r, err := sql.Open("sqlite", "file:"+path+"?"+q.Encode())
	if err != nil {
		return nil, err
	}
	r.SetMaxOpenConns(8)
	s := &Store{w: w, r: r, dir: dir}
	return s, s.ensureDefaultServer()
}

func (s *Store) Close() { s.r.Close(); s.w.Close() }

func (s *Store) keyPath(id string) string { return filepath.Join(s.dir, id+"-server.key") }

func (s *Store) ensureDefaultServer() error {
	var n int
	if err := s.r.QueryRow(`SELECT count(*) FROM servers`).Scan(&n); err != nil || n > 0 {
		return err
	}
	key := newToken("gsk_")
	// The key file is written first: a crash in between leaves an unused file, not a lost key.
	if err := os.WriteFile(s.keyPath("main"), []byte(key), 0o600); err != nil {
		return err
	}
	_, err := s.w.Exec(`INSERT INTO servers (id,name,address,key_hash,is_default) VALUES ('main','Globe','127.0.0.1:24565',?,1)`, hashToken(key))
	return err
}

// tx runs fn in a write transaction.
func (s *Store) tx(fn func(*sql.Tx) error) error {
	t, err := s.w.Begin()
	if err != nil {
		return err
	}
	defer t.Rollback()
	if err := fn(t); err != nil {
		return err
	}
	return t.Commit()
}

// reserveRevs returns the first of n new revision numbers.
func reserveRevs(t *sql.Tx, n int) (int64, error) {
	var last int64
	err := t.QueryRow(`UPDATE meta SET v = v + ? WHERE k='rev' RETURNING v`, n).Scan(&last)
	return last - int64(n) + 1, err
}
