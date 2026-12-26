// <town>.land from dump.gd -> <town>.vox: width, depth, x and z of the corner as int32, then a uint16 for each block, height running fastest.
#include "../../native/src/kept.h"
#include <cstdio>
#include <cstring>
#include <string>
#include <vector>
int main(int n_, char **arg) {
	for (int f_ = 1; f_ < n_; f_++) {
		FILE *f = fopen(arg[f_], "rb");
		if (!f) return 2;
		std::vector<uint8_t> raw;
		uint8_t buf[65536];
		for (size_t k; (k = fread(buf, 1, sizeof buf, f)) > 0;) raw.insert(raw.end(), buf, buf + k);
		fclose(f);
		size_t at = 0;
		auto num = [&] { int32_t v; memcpy(&v, &raw[at], 4); at += 4; return int(v); };
		int nx = num(), nz = num(), ox = num(), oz = num();
		const int W = nx * 32, D = nz * 32;
		std::vector<uint16_t> v(size_t(W) * D * 256);
		for (int cz = 0; cz < nz; cz++) for (int cx = 0; cx < nx; cx++) {
			size_t n = size_t(num());
			kept::decode(&raw[at], n, [&](int i, uint16_t b) { v[(size_t(cz * 32 + (i >> 5 & 31)) * W + cx * 32 + (i & 31)) * 256 + (i >> 10)] = b; });
			at += n;
		}
		std::string out = std::string(arg[f_], strlen(arg[f_]) - 5) + ".vox";
		f = fopen(out.c_str(), "wb");
		int32_t head[4] = { W, D, ox, oz };
		fwrite(head, 4, 4, f);
		fwrite(v.data(), 2, v.size(), f);
		fclose(f);
	}
}
