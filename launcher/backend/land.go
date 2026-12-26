package main

import (
	"database/sql"
	"encoding/json"
	"fmt"
	"hash/fnv"
	"net/http"
	"regexp"
	"strings"
)

// Land: who holds which cells of a world. The game server reports it whole for each holder. A player hears only
// about cells they have discovered, plus their own plot and their nation's land.

var (
	holderRe = regexp.MustCompile(`^[np]:[A-Za-z0-9_-]{1,64}$`)
	colorRe  = regexp.MustCompile(`^#[0-9a-f]{6}$`)
)

const landTables = `
CREATE TABLE holders (id TEXT PRIMARY KEY, name TEXT NOT NULL, color TEXT NOT NULL, emblem TEXT) STRICT;
CREATE TABLE land (
  world TEXT NOT NULL REFERENCES worlds(id), x INTEGER NOT NULL, z INTEGER NOT NULL,
  holder TEXT NOT NULL REFERENCES holders(id) ON DELETE CASCADE,
  part INTEGER NOT NULL CHECK (part BETWEEN 1 AND 15),
  PRIMARY KEY (world, x, z, holder)
) STRICT, WITHOUT ROWID;
CREATE INDEX land_holder ON land(holder);
`

// putLand replaces everything one holder has. No cells: the holder is gone.
func (a *API) putLand(r *http.Request, _ string) (any, error) {
	var in struct {
		Name   string              `json:"name"`
		Color  string              `json:"color"`
		Emblem []string            `json:"emblem"` // the picture, one line of colours for each row, or left out
		Land   map[string][][3]int `json:"land"`   // world: [x, z, part]
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	id := r.PathValue("holder")
	if !holderRe.MatchString(id) || in.Name == "" || len(in.Name) > 80 || !colorRe.MatchString(in.Color) {
		return nil, bad("Land needs a holder, a name and a colour.")
	}
	var emblem any
	if len(in.Emblem) > 0 {
		if len(in.Emblem) > 32 {
			return nil, bad("The emblem is too large.")
		}
		for _, row := range in.Emblem {
			if len(row) != 6*len(in.Emblem) || strings.Trim(row, "0123456789abcdef-") != "" {
				return nil, bad("Each row of the emblem needs one colour for each pixel.")
			}
		}
		b, err := json.Marshal(in.Emblem)
		if err != nil {
			return nil, err
		}
		emblem = string(b)
	}
	return okay, a.st.tx(func(t *sql.Tx) error {
		if _, err := t.Exec(`DELETE FROM holders WHERE id=?`, id); err != nil {
			return err
		}
		made := false
		for world, cells := range in.Land {
			if len(cells) == 0 {
				continue
			}
			cx, cz, err := worldCells(t, world)
			if err != nil {
				return err
			}
			if !made {
				if _, err := t.Exec(`INSERT INTO holders (id,name,color,emblem) VALUES (?,?,?,?)`, id, in.Name, in.Color, emblem); err != nil {
					return err
				}
				made = true
			}
			for _, c := range cells {
				if c[0] < 0 || c[0] >= cx || c[1] < 0 || c[1] >= cz || c[2] < 1 || c[2] > 15 {
					return bad("A cell is outside its world.")
				}
				if _, err := t.Exec(`INSERT INTO land (world,x,z,holder,part) VALUES (?,?,?,?,?) ON CONFLICT DO UPDATE SET part=part|excluded.part`,
					world, c[0], c[1], id, c[2]); err != nil {
					return err
				}
			}
		}
		return nil
	})
}

// keepHolders forgets everybody who isn't named. The game server sends it at start, for what changed while one of the two was away.
func (a *API) keepHolders(r *http.Request, _ string) (any, error) {
	var in struct {
		Holders []string `json:"holders"`
	}
	if err := read(r, &in); err != nil {
		return nil, err
	}
	if in.Holders == nil {
		return nil, bad("Name the holders to keep.")
	}
	b, err := json.Marshal(in.Holders)
	if err != nil {
		return nil, err
	}
	_, err = a.st.w.Exec(`DELETE FROM holders WHERE id NOT IN (SELECT value FROM json_each(?))`, string(b))
	return okay, err
}

type spot struct {
	World string `json:"world"`
	X     int64  `json:"x"`
	Z     int64  `json:"z"`
}

// sleeps checks a reported bed and returns what to store: JSON, or nil when there is none.
func sleeps(raw json.RawMessage) (any, error) {
	if raw == nil || string(raw) == "null" {
		return nil, nil
	}
	var s spot
	if json.Unmarshal(raw, &s) != nil || !idRe.MatchString(s.World) || s.X < 0 || s.Z < 0 || s.X > 1<<20 || s.Z > 1<<20 {
		return nil, bad("The bed needs a world and a position.")
	}
	b, err := json.Marshal(s)
	return string(b), err
}

type holding struct {
	Name   string           `json:"name"`
	Color  string           `json:"color"`
	Emblem *json.RawMessage `json:"emblem,omitempty"`
	Own    string           `json:"own,omitempty"` // "me", "nation", or left out for others
	Cells  [][3]int         `json:"cells"`
}

// landFor is what a player may know about the land of one world, and a stamp that changes when the answer does.
func (s *Store) landFor(player, world string) ([]*holding, string, error) {
	var nation sql.NullString
	if err := s.r.QueryRow(`SELECT nation_id FROM players WHERE id=?`, player).Scan(&nation); err != nil {
		return nil, "", err
	}
	mine, ours := "p:"+player, "n:"+nation.String
	rows, err := s.r.Query(`SELECT l.holder,h.name,h.color,h.emblem,l.x,l.z,l.part FROM land l JOIN holders h ON h.id=l.holder
		WHERE l.world=? AND (l.holder IN (?,?) OR EXISTS (SELECT 1 FROM discoveries d WHERE d.player_id=? AND d.world=l.world AND d.x=l.x AND d.z=l.z))
		ORDER BY l.holder,l.x,l.z`, world, mine, ours, player)
	if err != nil {
		return nil, "", err
	}
	defer rows.Close()
	out, last, sum := []*holding{}, "", fnv.New64a()
	for rows.Next() {
		var id string
		var h holding
		var emblem sql.NullString
		var c [3]int
		if err := rows.Scan(&id, &h.Name, &h.Color, &emblem, &c[0], &c[1], &c[2]); err != nil {
			return nil, "", err
		}
		if id != last || len(out) == 0 {
			last = id
			switch id {
			case mine:
				h.Own = "me"
			case ours:
				h.Own = "nation"
			}
			if emblem.Valid {
				raw := json.RawMessage(emblem.String)
				h.Emblem = &raw
			}
			out = append(out, &h)
			fmt.Fprintln(sum, id, h.Name, h.Color, emblem.String, h.Own)
		}
		q := out[len(out)-1]
		q.Cells = append(q.Cells, c)
		fmt.Fprintln(sum, c)
	}
	return out, fmt.Sprintf("%x", sum.Sum64()), rows.Err()
}

// homes says where a player's bed, plot and nation are, for the buttons that fly there.
func (s *Store) homes(player string) (map[string]*spot, error) {
	out := map[string]*spot{"bed": nil, "plot": nil, "nation": nil}
	var bed, nation sql.NullString
	if err := s.r.QueryRow(`SELECT bed,nation_id FROM players WHERE id=?`, player).Scan(&bed, &nation); err != nil {
		return nil, err
	}
	if bed.Valid {
		out["bed"] = &spot{}
		if err := json.Unmarshal([]byte(bed.String), out["bed"]); err != nil {
			return nil, err
		}
	}
	for k, id := range map[string]string{"plot": "p:" + player, "nation": "n:" + nation.String} {
		var q spot // the world with most of the land, and there the cell closest to the middle of it
		err := s.r.QueryRow(`WITH w AS (SELECT world,avg(x) ax,avg(z) az FROM land WHERE holder=?1 GROUP BY world ORDER BY count(*) DESC,world LIMIT 1)
			SELECT l.world,l.x,l.z FROM land l JOIN w ON w.world=l.world WHERE l.holder=?1
			ORDER BY (l.x-ax)*(l.x-ax)+(l.z-az)*(l.z-az),l.x,l.z LIMIT 1`, id).Scan(&q.World, &q.X, &q.Z)
		if err == sql.ErrNoRows {
			continue
		} else if err != nil {
			return nil, err
		}
		q.X, q.Z = q.X*cellBlocks+cellBlocks/2, q.Z*cellBlocks+cellBlocks/2
		out[k] = &q
	}
	return out, nil
}
