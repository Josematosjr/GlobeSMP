// Pictures of furniture for the inventory, so nobody has to paint them.
#include "world.h"

using namespace godot;
namespace globe {

// Three corners per triangle, colours come with their shade. Seen from the front right and above, fitted to the picture,
// with a thin dark edge. Gives size * size RGBA pixels.
PackedByteArray GlobeWorld::draw_icon(const PackedVector3Array &pos, const PackedColorArray &col, int size) {
	constexpr int S = 4; // each pixel is the mean of 4 x 4
	const int n = size * S;
	const float ya = 0.62f, pi = 0.50f;
	std::vector<Vector3> p(pos.size());
	Vector3 lo(1e9f, 1e9f, 1e9f), hi(-1e9f, -1e9f, -1e9f);
	for (int i = 0; i < pos.size(); i++) {
		const Vector3 v = pos[i];
		const float x = v.x * std::cos(ya) - v.z * std::sin(ya), z = v.x * std::sin(ya) + v.z * std::cos(ya);
		p[i] = Vector3(x, v.y * std::cos(pi) - z * std::sin(pi), v.y * std::sin(pi) + z * std::cos(pi));
		lo = lo.min(p[i]);
		hi = hi.max(p[i]);
	}
	const float k = float(n - 3 * S) / std::max(0.35f, std::max(hi.x - lo.x, hi.y - lo.y)), mx = (lo.x + hi.x) / 2, my = (lo.y + hi.y) / 2;
	std::vector<float> depth(n * n, -1e9f), cover(size * size);
	std::vector<Color> pic(n * n, Color(0, 0, 0, 0));
	for (size_t t = 0; t + 2 < p.size(); t += 3) {
		float X[3], Y[3];
		for (int j = 0; j < 3; j++) { X[j] = n * 0.5f + (p[t + j].x - mx) * k; Y[j] = n * 0.5f - (p[t + j].y - my) * k; }
		const float area = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0]);
		if (std::fabs(area) < 1e-4f) continue;
		const int x0 = std::max(0, int(std::min({ X[0], X[1], X[2] }))), x1 = std::min(n - 1, int(std::max({ X[0], X[1], X[2] })) + 1);
		const int y0 = std::max(0, int(std::min({ Y[0], Y[1], Y[2] }))), y1 = std::min(n - 1, int(std::max({ Y[0], Y[1], Y[2] })) + 1);
		for (int y = y0; y <= y1; y++)
			for (int x = x0; x <= x1; x++) {
				const float u = x + 0.5f, v = y + 0.5f;
				const float a = ((X[1] - u) * (Y[2] - v) - (X[2] - u) * (Y[1] - v)) / area, b = ((X[2] - u) * (Y[0] - v) - (X[0] - u) * (Y[2] - v)) / area;
				if (a < 0 || b < 0 || a + b > 1) continue;
				const float d = a * p[t].z + b * p[t + 1].z + (1 - a - b) * p[t + 2].z;
				if (d <= depth[y * n + x]) continue;
				depth[y * n + x] = d;
				pic[y * n + x] = col[int(t)];
			}
	}
	PackedByteArray out;
	out.resize(int64_t(size) * size * 4);
	out.fill(0);
	uint8_t *w = out.ptrw();
	for (int y = 0; y < size; y++)
		for (int x = 0; x < size; x++) {
			float r = 0, g = 0, b = 0, m = 0;
			for (int j = 0; j < S * S; j++) {
				const Color &c = pic[(y * S + j / S) * n + x * S + j % S];
				if (c.a > 0) { r += c.r; g += c.g; b += c.b; m += 1; }
			}
			cover[y * size + x] = m / (S * S);
			uint8_t *q = w + (y * size + x) * 4;
			if (m > 0) { q[0] = uint8_t(clampf(r / m, 0, 1) * 255); q[1] = uint8_t(clampf(g / m, 0, 1) * 255); q[2] = uint8_t(clampf(b / m, 0, 1) * 255); }
		}
	for (int y = 0; y < size; y++)
		for (int x = 0; x < size; x++) {
			const float c = cover[y * size + x];
			float beside = c;
			if (x > 0) beside = std::max(beside, cover[y * size + x - 1]);
			if (y > 0) beside = std::max(beside, cover[y * size + x - size]);
			if (x < size - 1) beside = std::max(beside, cover[y * size + x + 1]);
			if (y < size - 1) beside = std::max(beside, cover[y * size + x + size]);
			uint8_t *q = w + (y * size + x) * 4;
			const float e = std::max(c, beside * 0.75f), f = e > 0 ? c / e : 0;
			for (int j = 0; j < 3; j++) q[j] = uint8_t(q[j] * f + (j == 2 ? 26 : 14) * (1 - f));
			q[3] = uint8_t(e * 255);
		}
	return out;
}
} // namespace globe
