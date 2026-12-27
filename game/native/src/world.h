#pragma once
#include "lod.h"
#include "places.h"
#include <atomic>
#include <condition_variable>
#include <deque>
#include <functional>
#include <mutex>
#include <thread>
#include <unordered_set>
#include <godot_cpp/classes/image_texture.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/variant/aabb.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_byte_array.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_float64_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/typed_array.hpp>
#include <godot_cpp/variant/string.hpp>

struct sqlite3;
struct sqlite3_stmt;

namespace globe {

class Pool {
	std::vector<std::thread> t;
	std::deque<std::function<void()>> q;
	std::mutex m;
	std::condition_variable cv;
	bool stop = false;
public:
	static Pool &get();
	int threads() const { return int(t.size()); }
	static int share; // how many games run on this computer at once
	static int workers() { return std::max(1, int(std::thread::hardware_concurrency()) / share - 1); }
	void start();
	void push(std::function<void()> f, bool front = false);
	~Pool();
	void shutdown();
	static void step_back(); // lets the game and drawing threads go first
};

class GlobeWorld : public godot::RefCounted {
	GDCLASS(GlobeWorld, godot::RefCounted)

	// Geometry in the renderer's own layout, packed on a worker thread.
	struct SurfaceData { godot::PackedByteArray v, a, i; int verts = 0, indices = 0; godot::Vector3 lo, hi; };
	struct MeshResult { uint64_t key; int sy; uint32_t ver; SurfaceData s[5]; };
	struct LodResult { uint64_t key; SurfaceData s; float lo, hi; };
	struct Look { Links link[SECS]; uint8_t lit = 0; }; // what each section lets through, and which ones the sky shines into
	struct Fresh { uint64_t key; ColPtr col; std::shared_ptr<Look> look; };
	struct Shared {
		std::mutex m;
		std::vector<Fresh> cols;
		std::vector<MeshResult> meshes;
		std::vector<LodResult> lods;
		std::vector<std::pair<uint64_t, godot::PackedByteArray>> lands;
		std::vector<std::tuple<int64_t, int64_t, godot::PackedInt32Array>> starters;
	};
	struct PartR { godot::RID mesh, inst; bool shown = false; int tris = 0; };
	struct ChunkR { PartR lit, dark; uint32_t want = 0, have = 0; bool dirty = false, full = false, rough = false; }; // full: the pitch-dark faces were asked for too
	struct ColR { int cx = 0, cz = 0; uint32_t born = 0; uint8_t see = 0, see_dark = 0; bool done = false; ChunkR sec[SECS]; };
	struct LodR { godot::RID mesh, inst; bool ready = false, asked = false, shown = false; uint64_t used = 0; int tx = 0, tz = 0, step = 0; float lo = 0, hi = 0; godot::Vector3 at; int tris = 0; };
	struct LodDraw { LodR *n; godot::Vector3 mid; float size; };

	std::shared_ptr<Generator> gen;
	std::shared_ptr<PlaceBuilder> built;
	std::shared_ptr<Shared> sh = std::make_shared<Shared>();
	std::unordered_map<uint64_t, ColPtr> cols;
	std::unordered_set<uint64_t> asked;
	std::unordered_map<uint64_t, std::unordered_map<uint32_t, uint16_t>> edits;
	std::unordered_set<uint64_t> dirty_cols;
	std::unordered_map<uint64_t, std::unordered_set<uint32_t>> grown; // parts of trees that grew from saplings: changes that still count as nature
	std::unordered_set<uint64_t> grown_dirty;
	bool last_natural = false;
	mutable std::unordered_map<uint64_t, ColPtr> origins; // columns that changed, as the land was made, for origin()
	void remember(uint64_t k, const ColPtr &c) const;
	std::unordered_set<uint64_t> land_asked;
	// Stored land that replaces the generator's result (see kept.h). It outlives unload(), like edits do.
	using KeptPtr = std::shared_ptr<const std::vector<uint8_t>>;
	std::unordered_map<uint64_t, KeptPtr> kept;
	std::unordered_set<uint64_t> kept_late; // changed while the column was still being generated
	std::deque<uint64_t> fluid;
	std::unordered_set<uint64_t> fluid_set;

	godot::RID scenario, mats[5]; // solid, cutout, liquid, distant land, models
	std::unordered_map<uint64_t, std::shared_ptr<Look>> looks;
	std::unordered_map<uint64_t, ColR> rcols;
	std::unordered_map<uint64_t, LodR> lods;
	std::vector<LodDraw> lod_list;
	std::vector<uint64_t> dirty_secs; // column key and section, for edits
	std::vector<std::array<int, 3>> ring, steps; // columns by distance, and by steps from the centre
	int ring_r = -1;
	int64_t ox = 0, oz = 0;
	// The ground around the player as a picture, 4 x 4 columns: which face lies on top, how high. For ground.gdshaderinc.
	static constexpr int GM = 128;
	godot::Ref<godot::ImageTexture> ground_tex;
	godot::PackedByteArray ground_px;
	ColPtr ground_of[16];
	void draw_ground(int64_t pax, int64_t paz);
	uint64_t frame = 0, away_since = 0;
	int inflight = 0, lod_inflight = 0, gen_inflight = 0;
	float near_r = 0;
	int most = 0; // triangles of real blocks around the player before the simpler far land takes over, 0: no limit
	int cut = 1 << 30; // where that is now, in columns squared
	int near_gap = 0; // every column nearer than this, in columns squared from the player's, is drawn for real
	bool near_on = true, force_place = false, stale = true, busy = true, lod_stale = true;
	int last_cx = 0, last_cz = 0, last_sy = 0;
	godot::Vector3 lod_at;
	float lod_far = 0;
	// set by the view before each update
	std::vector<godot::Plane> planes;
	float lod_detail = 1.0f;
	int fine = 5; // columns within which land has soft shading and plants
	int deep = 5; // columns within which dark caves are drawn when looking from outside
	godot::Vector4 bend_v;
	godot::Vector3 bend_at;
	godot::Transform3D bend_out;
	int drawn_lods = 0;
	uint32_t versions = 0;

	uint64_t ck(int cx, int cz) const { return uint64_t(uint32_t(wrap_col(cx))) << 32 | uint32_t(cz); }
	const Column *col(int x, int z) const;
	KeptPtr find_kept(uint64_t k) const { auto it = kept.find(k); return it == kept.end() ? nullptr : it->second; }
	std::unordered_map<uint64_t, KeptPtr> kept_around(int64_t sx, int64_t sz) const;
	static godot::PackedInt32Array starter_of(const Generator &g, const std::unordered_map<uint64_t, KeptPtr> &kp, int64_t sx, int64_t sz);
	static ColPtr make_base(const Generator &g, int cx, int cz, const KeptPtr &kp); // safe on worker threads
	ColPtr base_column(int cx, int cz) const { return make_base(*gen, wrap_col(cx), cz, find_kept(ck(cx, cz))); }
	ColPtr with_edits(const ColPtr &c, const std::unordered_map<uint32_t, uint16_t> &e) const;
	int wrap_col(int cx) const { return gen->wrap ? imod(cx, gen->W / CS) : cx; }
	int wrapx(int64_t x) const { return int(((x % gen->W) + gen->W) % gen->W); }
	int64_t near_x(int64_t x, int64_t ref) const;
	const BlockDef &def_at(int64_t x, int y, int64_t z) const { const int b = get_block(x, y, z); return REG[uint16_t(b < 0 ? 0 : b)]; }
	uint8_t links(int64_t x, int y, int64_t z, const BlockDef &d) const;
	template <class F> bool meet(int64_t bx, int64_t bz, const godot::Vector3 &p, float half, float hgt, F f) const;
	void mark(int x, int y, int z, int rad);
	void write(int x, int y, int z, uint16_t id);
	void wake(int x, int y, int z);
	bool drawing() const { return scenario.is_valid(); }
	static void pack_near(const Geo &g, SurfaceData &s);
	static void pack_lod(const Geo &g, int step, SurfaceData &s);
	static void upload(godot::RID mesh, const SurfaceData &s, const godot::AABB &frame, const godot::RID &mat);
	static std::shared_ptr<Look> look_at(const Column &c);
	void relook(uint64_t key, int sy, bool links);
	bool submit_mesh(ColR &c, uint64_t key, int sy, bool rough, bool front);
	static void show(PartR &c, bool on);
	void place(PartR &c, const ColR &rc, int sy, const SurfaceData *s, int n, bool on);
	godot::Transform3D spot(const ColR &c, int sy) const;
	void free_col(ColR &c);
	void find_visible(int pcx, int pcz, int sy, int radius);
	uint8_t half = 255; // the sections that are drawn at all, one bit each
	void scan(int pcx, int pcz, int sy, int radius, int64_t pax);
	bool lod_visit(int step, int tx, int tz, int64_t pax, int64_t paz, float alt);
	void draw_lods(const godot::Vector3 &p);
	godot::Vector3 bent(const godot::Vector3 &v) const;
	void forget_near();
	static uint64_t lod_key(int step, int tx, int tz) { return uint64_t(step) << 48 | uint64_t(uint32_t(tx) & 0xFFFFFF) << 24 | (uint32_t(tz) & 0xFFFFFF); }

protected:
	static void _bind_methods();

public:
	~GlobeWorld();
	static void set_blocks(const godot::Array &defs);
	static void set_models(const godot::Array &list);
	godot::Vector2 light_near(int64_t x, int y, int64_t z) const;
	static godot::PackedByteArray draw_icon(const godot::PackedVector3Array &pos, const godot::PackedColorArray &col, int size);
	static void set_save_ids(const godot::PackedInt32Array &to_save, const godot::PackedInt32Array &also);
	void configure(const godot::Dictionary &cfg);

	int get_block(int64_t x, int y, int64_t z) const;
	bool set_block(int64_t x, int y, int64_t z, int id);
	godot::Vector3 current(int64_t x, int y, int64_t z) const;
	void remote_block(int64_t x, int y, int64_t z, int id);
	void set_edits(int cx, int cz, const godot::PackedInt32Array &pairs);
	bool is_loaded(int64_t x, int64_t z) const;
	void ensure(int cx, int cz);
	void request(int cx, int cz);
	godot::PackedInt32Array poll();
	void unload(int cx, int cz, bool drop_edits);
	godot::PackedInt32Array loaded_columns() const;
	void apply_edits(int cx, int cz, const godot::PackedInt32Array &pairs, bool saved_ids);
	godot::PackedInt32Array get_edits(int cx, int cz, bool saved_ids) const;
	int edit_count(int cx, int cz) const;
	godot::PackedInt32Array take_dirty();
	bool set_kept(int cx, int cz, const godot::PackedByteArray &bytes, bool saved_ids);
	godot::PackedByteArray get_kept(int cx, int cz) const;
	godot::PackedByteArray land(int cx, int cz) const;
	void ask_land(int cx, int cz, bool soon);
	godot::Array take_land();
	static void set_share(int games);
	static bool kept_ok(const godot::PackedByteArray &bytes);
	static godot::String land_code();
	godot::PackedInt32Array regrow(int64_t x, int64_t z, int rmin, int rmax, const godot::PackedInt32Array &ids);
	godot::PackedInt32Array restore(const godot::PackedInt32Array &places);
	godot::PackedInt32Array starter(int64_t x, int64_t z) const;
	void ask_starter(int64_t sx, int64_t sz);
	godot::Array take_starters();
	void look_after(const godot::PackedInt32Array &centres, int r, const godot::PackedInt32Array &also);
	static int network_room(int port, int bytes);
	godot::PackedInt32Array missing(const godot::PackedInt32Array &list) const;
	godot::PackedInt32Array find_block(const godot::Vector3i &a, const godot::Vector3i &b, int id) const;
	double height(int64_t x, int64_t z) const;
	int biome(int64_t x, int64_t z) const;
	int biome_at(int64_t x, int64_t z, double y) const;
	double height_at(int64_t x, int64_t z, double y) const;
	int top_at(int64_t x, int64_t z, double y) const;
	int floor_y(int64_t x, int y, int64_t z) const;
	godot::PackedFloat32Array sky_falls(double x, double z, double r) const;
	godot::PackedFloat32Array sky_vents(double x, double z, double r) const;
	godot::PackedFloat32Array rocks() const;
	godot::PackedInt32Array hidden_near(int64_t x, int64_t z, int r) const;
	int cave_at(int64_t x, int y, int64_t z) const; // the block that gives the cave here its colour, 0 in plain rock
	godot::Array places() const;
	int top_y(int64_t x, int64_t z) const;
	godot::PackedByteArray roofs(int64_t x, int64_t z, int n, int y) const;
	godot::PackedInt32Array room(int64_t x, int y, int64_t z) const;
	godot::PackedByteArray shore(int64_t x, int64_t z, int n) const;
	godot::PackedFloat32Array plumes(double x, double z, double r) const;
	bool sky_open(int64_t x, int y, int64_t z) const;
	godot::PackedInt32Array spots(int64_t x, int y, int64_t z, int r, int h, const godot::PackedByteArray &kinds, int luck) const;
	int pocket(double x, double y, double z, int most) const;
	godot::PackedInt32Array forage(double x, double y, double z, int r, const godot::PackedInt32Array &ids) const;
	godot::PackedFloat32Array move(int64_t ox, int64_t oz, godot::Vector3 pos, float half, float height, godot::Vector3 motion) const;
	bool overlaps(int64_t ox, int64_t oz, godot::Vector3 pos, float half, float height) const;
	int links_at(int64_t x, int y, int64_t z) const;
	godot::Dictionary raycast(int64_t ox, int64_t oz, godot::Vector3 from, godot::Vector3 dir, float len, bool liquids) const;
	bool natural(int64_t x, int y, int64_t z) const;
	int origin(int64_t x, int y, int64_t z) const;
	bool was_natural() const { return last_natural; } // the block that set_block() last replaced
	void set_grown(int cx, int cz, const godot::PackedInt32Array &list);
	godot::PackedInt32Array get_grown(int cx, int cz) const;
	void add_grown(const godot::PackedInt32Array &xyz);
	godot::PackedInt32Array take_grown();
	godot::PackedInt32Array falling_logs(int64_t x, int y, int64_t z, int id) const;
	godot::PackedInt32Array loose_leaves(const godot::PackedInt32Array &logs, int id) const;
	godot::PackedInt32Array tree_shape(int kind, int log, int leaves, int seed) const;
	godot::PackedInt32Array tick_fluids(int budget);
	godot::PackedByteArray map_image(int w, int h) const;
	godot::PackedByteArray sky_image(int w, int h) const;
	int lamps(int cx, int cz) const;
	static godot::PackedByteArray sky_pixels(const godot::PackedByteArray &sky, const godot::PackedInt32Array &placed, const godot::String &kind);
#ifdef GLOBE_DEV
	godot::PackedByteArray dev_view(double x, double y, double z, double yaw, double pitch, int w, int h, int near_); // see devview.h
#endif
	godot::PackedByteArray map_tile(int cx, int cz) const;
	godot::PackedByteArray map_page(int bx, int bz, int step, int n, const godot::PackedByteArray &found) const;
	godot::PackedByteArray map_live(const godot::PackedByteArray &page, int bx, int bz, int step, int n) const;
	godot::PackedByteArray map_plan() const; // the station from above, one pixel per block, RGBA. Safe on any thread.

	void set_render(const godot::RID &p_scenario, const godot::TypedArray<godot::RID> &materials);
	void set_origin(int64_t x, int64_t z);
	godot::Ref<godot::ImageTexture> ground_picture();
	void set_camera(const godot::Array &frustum, float detail, int deep_columns, int fine_columns);
	void set_bend(const godot::Vector4 &bend, const godot::Vector3 &anchor, const godot::Transform3D &out);
	int near_columns() const { return near_gap; }
	void set_most(int tris) { if (tris != most) stale = true; most = tris; }
	double update_view(godot::Vector3 pos, int radius, float lod_radius, bool near, int budget_us);
	void clear_render();
	void clear_lods();
	godot::Dictionary stats() const;
	int64_t bench(int cx, int cz, int n);
	static int64_t process_memory();
	static void tidy_memory();
	static godot::Array share_out(const godot::PackedFloat64Array &who, const godot::PackedByteArray &text, const godot::PackedInt32Array &ends, int turn);
	static godot::Array share_near(const godot::PackedFloat64Array &eyes, const godot::PackedFloat64Array &at, const godot::PackedByteArray &text, int size, double width, double r, int turn);
	static godot::PackedInt32Array within(const godot::PackedFloat64Array &places, double x, double z, double width, double r);
	static godot::Array pairs(const godot::PackedFloat64Array &places, const godot::PackedInt32Array &names, double width, double r);
	static godot::PackedInt32Array names_near(const godot::PackedFloat64Array &places, const godot::PackedInt32Array &names, double x, double z, double width, double r);
	static int closest(const godot::PackedFloat64Array &places, double x, double z, double width);
	godot::Dictionary survey(int cx, int cz, int n) const;
};

class GlobeDB : public godot::RefCounted {
	GDCLASS(GlobeDB, godot::RefCounted)
	sqlite3 *db = nullptr;
	godot::String err;
	std::string where;
	std::thread tidier;
	std::mutex tidy_lock;
	std::condition_variable tidy_wake;
	bool tidy_stop = false, tidy_due = false;
	void tidy_loop(std::string path);
	void tidy();
	sqlite3 *scribe = nullptr; // a connection of its own for save(), used only by its thread while that runs
	std::thread writer;
	std::atomic<int> state{ 0 }; // of save(): 0 nothing to tell, 1 writing, 2 saved, 3 failed
	std::string trouble;
	static int bind(sqlite3_stmt *st, const godot::Array &args);
protected:
	static void _bind_methods();
public:
	~GlobeDB();
	bool open(const godot::String &path);
	void close();
	godot::Array query(const godot::String &sql, const godot::Array &args);
	bool exec(const godot::String &sql);
	bool in_transaction() const;
	void save(const godot::Array &batch);
	int saved(bool wait);
	godot::String error() const { return err; }
};

} // namespace globe
