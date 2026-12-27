// Who is told about whom, for the server: every player against every other and against the animals, 15 times a second.
#include "world.h"
#include <algorithm>
#include <cmath>
#include <cstring>
#ifdef __linux__
#include <dirent.h>
#include <netinet/in.h>
#include <sys/socket.h>
#endif

using namespace godot;
namespace globe {

static double around(double d, double width) { // the short way round a world
	return width > 0 ? d - width * std::floor(d / width + 0.5) : d;
}

// What arrives for the server between two frames waits in a buffer of the computer. It is 208 KB by default: with 300 players
// it overflows as soon as they all answer the same news, and who has just lost their "hello" waits for half a minute.
// This makes it larger for the socket on this port. Returns the bytes it has then, or -1 where that can't be asked.
int GlobeWorld::network_room(int port, int bytes) {
	int got = -1;
#ifdef __linux__
	DIR *d = opendir("/proc/self/fd");
	if (!d) return got;
	while (dirent *e = readdir(d)) {
		const int fd = atoi(e->d_name);
		int kind = 0;
		socklen_t n = sizeof(kind);
		if (fd <= 0 || getsockopt(fd, SOL_SOCKET, SO_TYPE, &kind, &n) != 0 || kind != SOCK_DGRAM) continue;
		sockaddr_storage at{};
		n = sizeof(at);
		if (getsockname(fd, reinterpret_cast<sockaddr *>(&at), &n) != 0) continue;
		const int p = at.ss_family == AF_INET ? ntohs(reinterpret_cast<sockaddr_in *>(&at)->sin_port)
				: at.ss_family == AF_INET6 ? ntohs(reinterpret_cast<sockaddr_in6 *>(&at)->sin6_port) : 0;
		if (p != port) continue;
		for (int what : { SO_RCVBUF, SO_SNDBUF })
			if (setsockopt(fd, SOL_SOCKET, what == SO_RCVBUF ? SO_RCVBUFFORCE : SO_SNDBUFFORCE, &bytes, sizeof(bytes)) != 0) // more than the computer's own limit, for its administrator
				setsockopt(fd, SOL_SOCKET, what, &bytes, sizeof(bytes));
		n = sizeof(got);
		getsockopt(fd, SOL_SOCKET, SO_RCVBUF, &got, &n);
		got /= 2; // Linux counts its own notes too
	}
	closedir(d);
#endif
	return got;
}

static PackedByteArray join(const uint8_t *text, const std::vector<std::pair<int, int>> &parts, int size) {
	PackedByteArray out;
	out.resize(size);
	uint8_t *to = out.ptrw();
	for (auto &p : parts) {
		memcpy(to, text + p.first, p.second - p.first);
		to += p.second - p.first;
	}
	return out;
}

// In a crowd nobody can watch everybody: the closest ones are told every time, some more three times as seldom, all others
// now and then. The game walks them on in between (ents.gd). So what one player is sent has an end, however many are there.
constexpr int CLOSE = 24, SOME = 64, SOME_TURNS = 3, REST_TURNS = 10;

// who: six numbers for each player, see server.gd states(). ends: where the text of each player ends. One answer for each player.
Array GlobeWorld::share_out(const PackedFloat64Array &who, const PackedByteArray &text, const PackedInt32Array &ends, int turn) {
	Array out;
	const int n = int(who.size() / 6);
	if (ends.size() != n || (n && ends[n - 1] > text.size())) return out;
	const double *w = who.ptr();
	const int *end = ends.ptr();
	std::vector<std::pair<int, int>> parts;
	std::vector<std::pair<double, int>> seen; // distance, number
	for (int i = 0; i < n; i++) {
		const double *p = w + i * 6;
		parts.clear();
		seen.clear();
		int size = 0;
		for (int j = 0; j < n; j++) {
			const double *e = w + j * 6;
			if (j == i || ((int(e[5]) & 2) && !(int(p[5]) & 2))) continue;
			if (e[1] == p[1] && p[1] >= 0) {
				const double d = std::max(std::fabs(around(e[2] - p[2], p[4])), std::fabs(e[3] - p[3]));
				if (d > 4000 && turn % 15) continue; // hardly a dot: once a second is enough
				if (d > 200 && !(int(e[5]) & 1) && (turn + int64_t(e[0])) % 3) continue; // far away and on foot
				seen.push_back({ d, j });
				continue;
			} else if (e[1] != p[1] && e[1] >= 0 && p[1] >= 0 && turn % 15) continue;
			const int from = j ? end[j - 1] : 0;
			parts.push_back({ from, end[j] });
			size += end[j] - from;
		}
		const int m = int(seen.size());
		if (m > CLOSE) std::nth_element(seen.begin(), seen.begin() + CLOSE, seen.end());
		if (m > SOME) std::nth_element(seen.begin() + CLOSE, seen.begin() + SOME, seen.end());
		for (int k = 0; k < m; k++) {
			const int j = seen[k].second, from = j ? end[j - 1] : 0;
			if (k >= CLOSE && (turn + int64_t(w[j * 6])) % (k < SOME ? SOME_TURNS : REST_TURNS)) continue;
			parts.push_back({ from, end[j] });
			size += end[j] - from;
		}
		out.push_back(join(text.ptr(), parts, size));
	}
	return out;
}

// Which of these places (x and z of each) is closest, -1 when there are none.
// Which of these places [x, z, ...] are inside a square of this many blocks to each side.
PackedInt32Array GlobeWorld::within(const PackedFloat64Array &places, double x, double z, double width, double r) {
	PackedInt32Array out;
	const double *p = places.ptr();
	for (int i = 0, n = int(places.size() / 2); i < n; i++)
		if (std::abs(p[i * 2 + 1] - z) < r && std::abs(around(p[i * 2] - x, width)) < r) out.push_back(i);
	return out;
}
// The same, but their names (numbers of players or creatures).
PackedInt32Array GlobeWorld::names_near(const PackedFloat64Array &places, const PackedInt32Array &names, double x, double z, double width, double r) {
	PackedInt32Array out;
	const double *p = places.ptr();
	for (int i = 0, n = int(std::min(places.size() / 2, names.size())); i < n; i++)
		if (std::abs(p[i * 2 + 1] - z) < r && std::abs(around(p[i * 2] - x, width)) < r) out.push_back(names[i]);
	return out;
}
// For each of these places [x, y, z, ...] the numbers of all others within r blocks, in their order.
Array GlobeWorld::pairs(const PackedFloat64Array &places, const PackedInt32Array &names, double width, double r) {
	Array out;
	const double *p = places.ptr();
	const int n = int(std::min(places.size() / 3, names.size()));
	for (int i = 0; i < n; i++) {
		PackedInt32Array l;
		for (int j = 0; j < n; j++) {
			if (i == j) continue;
			const double dz = p[j * 3 + 2] - p[i * 3 + 2];
			if (std::abs(dz) >= r) continue;
			const double dx = around(p[j * 3] - p[i * 3], width), dy = p[j * 3 + 1] - p[i * 3 + 1];
			if (dx * dx + dy * dy + dz * dz < r * r) l.push_back(names[j]);
		}
		out.push_back(l);
	}
	return out;
}
int GlobeWorld::closest(const PackedFloat64Array &places, double x, double z, double width) {
	int out = -1;
	double best = 1e300;
	const double *p = places.ptr();
	for (int i = 0, n = int(places.size() / 2); i < n; i++) {
		const double dx = around(p[i * 2] - x, width), dz = p[i * 2 + 1] - z, d = dx * dx + dz * dz;
		if (d < best) { best = d; out = i; }
	}
	return out;
}

// The closest creatures are told every time, all others every third time. Records that belong to the one before them (report.gd, ARMS) stay with it.
constexpr int BEASTS = 32;
// eyes: x and z of each player. at: x and z of each animal, whose text is always `size` bytes long.
Array GlobeWorld::share_near(const PackedFloat64Array &eyes, const PackedFloat64Array &at, const PackedByteArray &text, int size, double width, double r, int turn) {
	Array out;
	std::vector<std::pair<double, int>> seen;
	const int n = int(at.size() / 2);
	if (size <= 0 || int64_t(n) * size > text.size()) return out;
	std::vector<std::pair<int, int>> parts;
	for (int i = 0; i + 1 < int(eyes.size()); i += 2) {
		parts.clear();
		seen.clear();
		for (int j = 0; j < n; j++) {
			if (size >= 6 && text[j * size + 4] == 0xff && text[j * size + 5] == 0xff) continue;
			const double dx = std::fabs(around(at[j * 2] - eyes[i], width)), dz = std::fabs(at[j * 2 + 1] - eyes[i + 1]);
			if (dx < r && dz < r) seen.push_back({ std::max(dx, dz), j });
		}
		if (int(seen.size()) > BEASTS) std::nth_element(seen.begin(), seen.begin() + BEASTS, seen.end());
		int all = 0;
		for (int k = 0; k < int(seen.size()); k++) {
			const int j = seen[k].second;
			if (k >= BEASTS && (turn + int(text[j * size])) % 3) continue;
			int end = j + 1;
			while (end < n && size >= 6 && text[end * size + 4] == 0xff && text[end * size + 5] == 0xff) end++;
			parts.push_back({ j * size, end * size });
			all += (end - j) * size;
		}
		out.push_back(join(text.ptr(), parts, all));
	}
	return out;
}
} // namespace globe
