// The block layout of the station. Pure function of position, the same on every computer.
#pragma once
#include "voxel.h"

namespace globe {

// ---- station: a round deck with a glass dome, four arms and landing pads
inline uint16_t station_block(const Generator &g, int x, int y, int z) {
	int dx = x - g.W / 2, dz = z - g.D / 2;
	int r2 = dx * dx + dz * dz, ax = std::abs(dx), az = std::abs(dz);
	const int F = 100, R = 44;
	bool arm = (ax <= 6 && az < 92) || (az <= 6 && ax < 92);
	bool pad = false, pad_edge = false;
	for (int k = 0; k < 4; k++) {
		int px = k == 0 ? 92 : (k == 1 ? -92 : 0), pz = k == 2 ? 92 : (k == 3 ? -92 : 0);
		int q = (dx - px) * (dx - px) + (dz - pz) * (dz - pz);
		if (q <= 18 * 18) pad = true;
		if (q <= 18 * 18 && q > 16 * 16) pad_edge = true;
	}
	bool deck = r2 <= R * R;
	if (y == F) {
		if (deck) {
			if (r2 <= 9 || (r2 > 30 * 30 && r2 <= 32 * 32)) return g.st_accent;
			if ((ax == 16 && az == 16) || (ax == 0 && az % 10 == 5) || (az == 0 && ax % 10 == 5)) return g.st_lamp;
			return g.st_floor;
		}
		if (pad) return pad_edge ? ((x + z) % 6 == 0 ? g.st_lamp : g.st_accent) : g.st_floor;
		if (arm) return (ax == 0 && az % 8 == 0) || (az == 0 && ax % 8 == 0) ? g.st_lamp : ((ax == 6 || az == 6) ? g.st_accent : g.st_floor);
	}
	if (y < F && y >= F - 5 && r2 <= (R - (F - y) * 7) * (R - (F - y) * 7)) return g.st_wall;
	if (y == F - 1 && (arm || pad)) return g.st_wall;
	// dome shell
	if (y > F && y <= F + R) {
		int yy = (y - F) * 3 / 2, d2 = r2 + yy * yy;
		if (d2 <= R * R && d2 > (R - 2) * (R - 2)) {
			if (y <= F + 5 && (ax <= 4 || az <= 4)) return 0; // doors
			if (y <= F + 2) return g.st_wall;
			return (ax % 11 == 0 || az % 11 == 0 || y % 12 == 0) ? g.st_wall : g.st_glass;
		}
	}
	// kiosks: trade, nations, travel, rest
	if (y > F && y <= F + 5 && ax >= 14 && ax <= 22 && az >= 14 && az <= 22) {
		bool wall = ax == 14 || ax == 22 || az == 14 || az == 22;
		if (y == F + 5) return (ax == 18 && az == 18) ? g.st_lamp : g.st_wall;
		if (y == F + 1 && ax == 18 && az == 20) return g.st_terminal;
		if (wall) {
			if (ax >= 17 && ax <= 19 && y <= F + 3) return 0;
			return (y == F + 2 || y == F + 3) ? g.st_glass : g.st_wall;
		}
	}
	return 0;
}

} // namespace globe
