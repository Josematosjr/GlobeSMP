package main

import (
	"encoding/json"
	"math"
)

// aboard is the ship a player was flying in when they left, and where it was from the closest world or station.
type aboard struct {
	Item  string     `json:"item"`
	Name  string     `json:"name"`
	Near  string     `json:"near"`
	Frame string     `json:"frame"` // "space": fixed axes; "world": turns with the world, given for spin 0
	Pos   [3]float64 `json:"pos"`   // blocks from the centre of near
	Q     [4]float64 `json:"q"`     // rotation, nose at -Z
}

// flight checks a reported ship and returns what to store: JSON, or nil when the player isn't flying.
func flight(raw json.RawMessage) (any, error) {
	if raw == nil || string(raw) == "null" {
		return nil, nil
	}
	var s aboard
	if json.Unmarshal(raw, &s) != nil || !idRe.MatchString(s.Item) || !idRe.MatchString(s.Near) || len(s.Name) > 80 || (s.Frame != "space" && s.Frame != "world") {
		return nil, bad("The ship needs an item, a name, the closest world, a frame, a position and a rotation.")
	}
	turn := 0.0
	for _, v := range s.Q {
		turn += v * v
	}
	if math.Abs(turn-1) > 0.05 {
		return nil, bad("The ship's rotation has to be a unit quaternion.")
	}
	for _, v := range s.Pos {
		if math.Abs(v) > 1e8 {
			return nil, bad("The ship is too far away.")
		}
	}
	b, err := json.Marshal(s)
	return string(b), err
}
