package main

import (
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"database/sql"
	"encoding/base32"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"regexp"
	"strings"
	"sync"
	"time"

	"golang.org/x/crypto/argon2"
)

const (
	accessTTL    = 15 * 60
	refreshIdle  = 60 * 86400
	refreshMax   = 180 * 86400
	refreshGrace = 60 // a client that lost the reply may retry its old token this long
	playTTL      = 12 * 3600
)

var (
	errBadLogin = &apiError{401, "bad_login", "That username and password don't match."}
	errSignIn   = &apiError{401, "signed_out", "Sign in again to continue."}
	errBanned   = &apiError{403, "banned", "This account is banned from Globe."}

	usernameRe = regexp.MustCompile(`^[A-Za-z0-9_]{3,16}$`)
	hashSlots  = make(chan struct{}, 4) // caps memory used by password hashing
)

func randBytes(n int) []byte {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return b
}

func newToken(prefix string) string {
	return prefix + base64.RawURLEncoding.EncodeToString(randBytes(32))
}

// Tokens carry 256 random bits, so a plain hash is enough to store them safely.
func hashToken(t string) string {
	h := sha256.Sum256([]byte(t))
	return hex.EncodeToString(h[:])
}

func argon(pw string, salt []byte) []byte {
	hashSlots <- struct{}{}
	defer func() { <-hashSlots }()
	return argon2.IDKey([]byte(pw), salt, 2, 32*1024, 1, 32)
}

func hashPassword(pw string) string {
	salt := randBytes(16)
	e := base64.RawStdEncoding
	return "argon2id$v=19$m=32768,t=2,p=1$" + e.EncodeToString(salt) + "$" + e.EncodeToString(argon(pw, salt))
}

func checkPassword(stored, pw string) bool {
	p := strings.Split(stored, "$")
	if len(p) != 5 || p[0] != "argon2id" || p[2] != "m=32768,t=2,p=1" {
		return false
	}
	salt, e1 := base64.RawStdEncoding.DecodeString(p[3])
	want, e2 := base64.RawStdEncoding.DecodeString(p[4])
	if e1 != nil || e2 != nil {
		return false
	}
	return subtle.ConstantTimeCompare(argon(pw, salt), want) == 1
}

var dummyHash = sync.OnceValue(func() string { return hashPassword("not a real account") })

// newRecoveryCode returns 100 random bits as XXXXX-XXXXX-XXXXX-XXXXX.
func newRecoveryCode() string {
	s := base32.StdEncoding.WithPadding(base32.NoPadding).EncodeToString(randBytes(13))[:20]
	return s[:5] + "-" + s[5:10] + "-" + s[10:15] + "-" + s[15:]
}

func hashRecovery(code string) string {
	c := strings.ToUpper(code)
	c = strings.NewReplacer("-", "", " ", "", "0", "O", "1", "I").Replace(c)
	return hashToken("recovery:" + c)
}

var commonPasswords = map[string]bool{"password": true, "password1": true, "password123": true, "12345678": true,
	"123456789": true, "1234567890": true, "qwertyuiop": true, "qwerty123": true, "11111111": true, "iloveyou": true,
	"minecraft": true, "minecraft1": true, "globesmp": true, "globe123": true, "abc12345": true, "letmein1": true}

func validPassword(user, pw string) error {
	low := strings.ToLower(pw)
	switch {
	case len([]rune(pw)) < 8:
		return &apiError{400, "weak_password", "Use a password with at least 8 characters."}
	case len(pw) > 256:
		return &apiError{400, "weak_password", "Use a password shorter than 256 characters."}
	case commonPasswords[low] || low == strings.ToLower(user):
		return &apiError{400, "weak_password", "That password is too easy to guess. Pick another."}
	}
	return nil
}

type tokens struct {
	Access    string `json:"access_token"`
	ExpiresIn int    `json:"expires_in"`
	Refresh   string `json:"refresh_token"`
	Recovery  string `json:"recovery_code,omitempty"`
	Username  string `json:"username"`
}

func (s *Store) newSession(t *sql.Tx, playerID, name string) (*tokens, error) {
	k := &tokens{Access: newToken("ga_"), Refresh: newToken("gr_"), ExpiresIn: accessTTL, Username: name}
	n := now()
	if _, err := t.Exec(`DELETE FROM sessions WHERE idle_expires < ? OR expires < ?`, n, n); err != nil {
		return nil, err
	}
	_, err := t.Exec(`INSERT INTO sessions (id,player_id,access_hash,access_expires,refresh_hash,rotated_at,idle_expires,expires)
		VALUES (?,?,?,?,?,?,?,?)`, newToken("s_"), playerID, hashToken(k.Access), n+accessTTL, hashToken(k.Refresh), n, n+refreshIdle, n+refreshMax)
	return k, err
}

func (s *Store) register(user, pw string) (*tokens, error) {
	if !usernameRe.MatchString(user) {
		return nil, &apiError{400, "bad_username", "Usernames are 3 to 16 letters, numbers or underscores."}
	}
	if err := validPassword(user, pw); err != nil {
		return nil, err
	}
	hash, code := hashPassword(pw), newRecoveryCode()
	var k *tokens
	err := s.tx(func(t *sql.Tx) error {
		id := "p_" + hex.EncodeToString(randBytes(10))
		res, err := t.Exec(`INSERT INTO players (id,username,password_hash,recovery_hash,created_at) VALUES (?,?,?,?,?)
			ON CONFLICT(username) DO NOTHING`, id, user, hash, hashRecovery(code), now())
		if err != nil {
			return err
		}
		if n, _ := res.RowsAffected(); n == 0 {
			return &apiError{409, "username_taken", "That username is taken. Try another."}
		}
		k, err = s.newSession(t, id, user)
		return err
	})
	if err != nil {
		return nil, err
	}
	k.Recovery = code
	return k, nil
}

func (s *Store) login(user, pw string) (*tokens, error) {
	var id, name, hash string
	var banned bool
	err := s.r.QueryRow(`SELECT id,username,password_hash,banned FROM players WHERE username=?`, user).Scan(&id, &name, &hash, &banned)
	if errors.Is(err, sql.ErrNoRows) {
		checkPassword(dummyHash(), pw) // same work either way, so timing doesn't reveal which names exist
		return nil, errBadLogin
	} else if err != nil {
		return nil, err
	}
	if !checkPassword(hash, pw) {
		return nil, errBadLogin
	}
	if banned {
		return nil, errBanned
	}
	var k *tokens
	err = s.tx(func(t *sql.Tx) error {
		// The password may have been reset or the player banned while we were hashing.
		var same bool
		if err := t.QueryRow(`SELECT password_hash=? AND banned=0 FROM players WHERE id=?`, hash, id).Scan(&same); err != nil {
			return err
		}
		if !same {
			return errBadLogin
		}
		var err error
		k, err = s.newSession(t, id, name)
		return err
	})
	return k, err
}

func (s *Store) recover(user, code, pw string) (*tokens, error) {
	if err := validPassword(user, pw); err != nil {
		return nil, err
	}
	hash, fresh := hashPassword(pw), newRecoveryCode()
	var k *tokens
	err := s.tx(func(t *sql.Tx) error {
		var id, name string
		err := t.QueryRow(`UPDATE players SET password_hash=?, recovery_hash=? WHERE username=? AND recovery_hash=? AND banned=0
			RETURNING id,username`, hash, hashRecovery(fresh), user, hashRecovery(code)).Scan(&id, &name)
		if errors.Is(err, sql.ErrNoRows) {
			return &apiError{401, "bad_recovery", "That username and recovery code don't match."}
		} else if err != nil {
			return err
		}
		if _, err := t.Exec(`DELETE FROM sessions WHERE player_id=?`, id); err != nil {
			return err
		}
		k, err = s.newSession(t, id, name)
		return err
	})
	if err != nil {
		return nil, err
	}
	k.Recovery = fresh
	return k, nil
}

func (s *Store) refresh(token string) (*tokens, error) {
	h, n := hashToken(token), now()
	k := &tokens{Access: newToken("ga_"), Refresh: newToken("gr_"), ExpiresIn: accessTTL}
	reused := false
	err := s.tx(func(t *sql.Tx) error {
		var sid, cur string
		var rotated, idle, exp int64
		var banned bool
		err := t.QueryRow(`SELECT s.id,s.refresh_hash,s.rotated_at,s.idle_expires,s.expires,p.username,p.banned
			FROM sessions s JOIN players p ON p.id=s.player_id WHERE s.refresh_hash=? OR s.prev_refresh_hash=?`, h, h).
			Scan(&sid, &cur, &rotated, &idle, &exp, &k.Username, &banned)
		if errors.Is(err, sql.ErrNoRows) {
			return errSignIn
		} else if err != nil {
			return err
		}
		if idle < n || exp < n {
			return errSignIn
		}
		if banned {
			return errBanned
		}
		if cur != h {
			if n-rotated > refreshGrace {
				// An old token came back late: someone copied it. End the session for both sides.
				reused = true
				_, err := t.Exec(`DELETE FROM sessions WHERE id=?`, sid)
				return err
			}
			_, err = t.Exec(`UPDATE sessions SET access_hash=?,access_expires=?,refresh_hash=?,idle_expires=? WHERE id=?`,
				hashToken(k.Access), n+accessTTL, hashToken(k.Refresh), n+refreshIdle, sid)
			return err
		}
		_, err = t.Exec(`UPDATE sessions SET access_hash=?,access_expires=?,refresh_hash=?,prev_refresh_hash=?,rotated_at=?,idle_expires=? WHERE id=?`,
			hashToken(k.Access), n+accessTTL, hashToken(k.Refresh), h, n, n+refreshIdle, sid)
		return err
	})
	if err == nil && reused {
		return nil, errSignIn
	}
	if err != nil {
		return nil, err
	}
	return k, nil
}

type principal struct{ playerID, sessionID, username, role string }

func (s *Store) authAccess(token string) (*principal, error) {
	p := &principal{}
	var banned bool
	err := s.r.QueryRow(`SELECT p.id,s.id,p.username,p.role,p.banned FROM sessions s JOIN players p ON p.id=s.player_id
		WHERE s.access_hash=? AND s.access_expires>=? AND s.expires>=?`, hashToken(token), now(), now()).
		Scan(&p.playerID, &p.sessionID, &p.username, &p.role, &banned)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, errSignIn
	}
	if err == nil && banned {
		return nil, errBanned
	}
	return p, err
}

func (s *Store) authServer(key string) (string, error) {
	var id string
	err := s.r.QueryRow(`SELECT id FROM servers WHERE key_hash=?`, hashToken(key)).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		return "", &apiError{401, "bad_server_key", "Unknown server key."}
	}
	return id, err
}

func (s *Store) redeem(serverID, token string) (*principal, error) {
	p := &principal{}
	var banned bool
	err := s.r.QueryRow(`SELECT p.id,p.username,p.role,p.banned FROM play_tokens t JOIN players p ON p.id=t.player_id
		WHERE t.hash=? AND t.server_id=? AND t.expires>=?`, hashToken(token), serverID, now()).
		Scan(&p.playerID, &p.username, &p.role, &banned)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, &apiError{401, "bad_token", "This play token is not valid here."}
	}
	if err == nil && banned {
		return nil, errBanned
	}
	return p, err
}

// limiter slows password guessing, per account and per address.
type limiter struct {
	mu sync.Mutex
	m  map[string]*attempts
}
type attempts struct {
	n     int
	until time.Time
	seen  time.Time
}

func newLimiter() *limiter { return &limiter{m: map[string]*attempts{}} }

// take counts one attempt and refuses once more than free were made; waits double up to max.
// Counting before the check means parallel guesses can't slip through together.
func (l *limiter) take(key string, free int, max time.Duration) error {
	l.mu.Lock()
	defer l.mu.Unlock()
	t := time.Now()
	if len(l.m) > 50000 {
		for k, a := range l.m {
			if t.Sub(a.seen) > 15*time.Minute {
				delete(l.m, k)
			}
		}
	}
	a := l.m[key]
	if a == nil || t.Sub(a.seen) > time.Hour {
		a = &attempts{}
		l.m[key] = a
	}
	if t.Before(a.until) {
		s := int(time.Until(a.until).Seconds()) + 1
		return &apiError{429, "slow_down", fmt.Sprintf("Too many tries. Wait %d seconds and try again.", s)}
	}
	a.n++
	a.seen = t
	if a.n > free {
		d := time.Second << min(a.n-free, 12)
		a.until = t.Add(min(d, max))
	}
	return nil
}

func (l *limiter) reset(key string) { l.mu.Lock(); delete(l.m, key); l.mu.Unlock() }
