#include "world.h"
#include "../sqlite/sqlite3.h"
#include <chrono>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
using namespace godot;
namespace globe {
GlobeDB::~GlobeDB() { close(); }
void GlobeDB::close() {
	if (writer.joinable()) writer.join();
	if (scribe) sqlite3_close_v2(scribe);
	scribe = nullptr;
	if (tidier.joinable()) {
		{ std::lock_guard<std::mutex> l(tidy_lock); tidy_stop = true; }
		tidy_wake.notify_all();
		tidier.join();
	}
	if (db) sqlite3_close_v2(db); // the last one to close moves the rest of the log into the file
	db = nullptr;
}
// Saves go into a log next to the file. Moving them into the file has to wait for the disk, a tenth of a second or more on
// a hard disk, so a second connection does it here while the game goes on. It never blocks a save, and a sudden stop in
// the middle of it loses nothing: the log stays until everything in it has arrived.
void GlobeDB::tidy_loop(std::string path) {
	sqlite3 *side = nullptr;
	const bool open = sqlite3_open(path.c_str(), &side) == SQLITE_OK;
	if (open) sqlite3_exec(side, "PRAGMA synchronous=NORMAL; PRAGMA busy_timeout=0;", nullptr, nullptr, nullptr);
	std::unique_lock<std::mutex> l(tidy_lock);
	while (!tidy_stop) {
		tidy_wake.wait_for(l, std::chrono::seconds(6), [this] { return tidy_stop; });
		if (tidy_stop || !tidy_due) continue;
		tidy_due = false;
		l.unlock();
		if (open) sqlite3_wal_checkpoint_v2(side, nullptr, SQLITE_CHECKPOINT_PASSIVE, nullptr, nullptr);
		l.lock();
	}
	l.unlock();
	sqlite3_close_v2(side);
}
bool GlobeDB::open(const String &path) {
	close();
	if (sqlite3_open(path.utf8().get_data(), &db) != SQLITE_OK) { err = sqlite3_errmsg(db); close(); return false; }
	where = path.utf8().get_data();
	tidy_stop = false;
	return exec("PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA foreign_keys=ON; PRAGMA busy_timeout=3000;");
}
bool GlobeDB::in_transaction() const { return db && !sqlite3_get_autocommit(db); }
bool GlobeDB::exec(const String &sql) {
	err = "";
	if (!db) { err = "the save is not open"; return false; }
	char *e = nullptr;
	if (sqlite3_exec(db, sql.utf8().get_data(), nullptr, nullptr, &e) != SQLITE_OK) {
		err = e ? e : "error"; sqlite3_free(e);
		UtilityFunctions::push_error("db: ", err);
		return false;
	}
	if (sql == "COMMIT") tidy();
	return true;
}
void GlobeDB::tidy() {
	std::lock_guard<std::mutex> l(tidy_lock);
	tidy_due = true;
	if (tidier.joinable()) return;
	sqlite3_wal_autocheckpoint(db, 20000); // from the first save of a running server on: only if the thread could not keep up for 80 MB
	tidier = std::thread(&GlobeDB::tidy_loop, this, where);
}
int GlobeDB::bind(sqlite3_stmt *st, const Array &args) {
	for (int i = 0; i < args.size(); i++) {
		const Variant &v = args[i];
		switch (v.get_type()) {
			case Variant::NIL: sqlite3_bind_null(st, i + 1); break;
			case Variant::BOOL: case Variant::INT: sqlite3_bind_int64(st, i + 1, int64_t(v)); break;
			case Variant::FLOAT: sqlite3_bind_double(st, i + 1, double(v)); break;
			case Variant::PACKED_BYTE_ARRAY: { PackedByteArray b = v; sqlite3_bind_blob64(st, i + 1, b.ptr(), b.size(), SQLITE_TRANSIENT); } break;
			case Variant::PACKED_STRING_ARRAY: { // one text in pieces: they are put together here, on the thread that writes
				const PackedStringArray l = v;
				std::string s;
				for (int k = 0; k < l.size(); k++) { const CharString u = l[k].utf8(); s.append(u.get_data(), u.length()); }
				sqlite3_bind_text(st, i + 1, s.data(), int(s.size()), SQLITE_TRANSIENT);
			} break;
			default: { CharString s = String(v).utf8(); sqlite3_bind_text(st, i + 1, s.get_data(), s.length(), SQLITE_TRANSIENT); }
		}
	}
	return args.size();
}
// Writes a list of [sql, values] in one step while the game goes on, on a connection of its own: all of it or nothing.
// saved() says how it went. Others may read meanwhile, they see what was there before.
void GlobeDB::save(const Array &batch) {
	saved(true);
	if (!db) { state = 3; trouble = "the save is not open"; return; }
	state = 1;
	writer = std::thread([this, batch] {
		bool ok = true;
		auto fail = [&](const char *why) { if (ok) trouble = why; ok = false; };
		if (!scribe) {
			if (sqlite3_open(where.c_str(), &scribe) != SQLITE_OK || sqlite3_exec(scribe, "PRAGMA synchronous=NORMAL; PRAGMA foreign_keys=ON; PRAGMA busy_timeout=3000;", nullptr, nullptr, nullptr) != SQLITE_OK) {
				fail(sqlite3_errmsg(scribe));
				sqlite3_close_v2(scribe);
				scribe = nullptr;
				state = 3;
				return;
			}
			sqlite3_wal_autocheckpoint(scribe, 20000); // see tidy_loop()
		}
		if (sqlite3_exec(scribe, "BEGIN IMMEDIATE", nullptr, nullptr, nullptr) != SQLITE_OK) fail(sqlite3_errmsg(scribe));
		std::unordered_map<std::string, sqlite3_stmt *> known;
		for (int i = 0; ok && i < batch.size(); i++) {
			const Array row = batch[i];
			sqlite3_stmt *&st = known[std::string(String(row[0]).utf8().get_data())];
			if (!st && sqlite3_prepare_v2(scribe, String(row[0]).utf8().get_data(), -1, &st, nullptr) != SQLITE_OK) { fail(sqlite3_errmsg(scribe)); break; }
			bind(st, row[1]);
			int rc;
			while ((rc = sqlite3_step(st)) == SQLITE_ROW) {}
			if (rc != SQLITE_DONE) fail(sqlite3_errmsg(scribe));
			sqlite3_reset(st);
			sqlite3_clear_bindings(st);
		}
		for (auto &k : known) sqlite3_finalize(k.second);
		if (ok && sqlite3_exec(scribe, "COMMIT", nullptr, nullptr, nullptr) != SQLITE_OK) fail(sqlite3_errmsg(scribe));
		if (!ok && !sqlite3_get_autocommit(scribe)) sqlite3_exec(scribe, "ROLLBACK", nullptr, nullptr, nullptr);
		state = ok ? 2 : 3;
	});
}
// 0: nothing to tell, 1: still writing, 2: it is saved, 3: nothing of it is (error() says why). 2 and 3 are told once.
int GlobeDB::saved(bool wait) {
	if (!wait && state == 1) return 1;
	if (writer.joinable()) writer.join();
	const int how = state.exchange(0);
	if (how == 3) {
		err = String::utf8(trouble.c_str());
		UtilityFunctions::push_error("db: ", err);
	} else if (how == 2) tidy();
	return how;
}
Array GlobeDB::query(const String &sql, const Array &args) {
	Array out;
	err = "";
	if (!db) { err = "the save is not open"; return out; }
	sqlite3_stmt *st = nullptr;
	CharString cs = sql.utf8();
	if (sqlite3_prepare_v2(db, cs.get_data(), -1, &st, nullptr) != SQLITE_OK) { err = sqlite3_errmsg(db); UtilityFunctions::push_error("db: ", err, " in ", sql); return out; }
	bind(st, args);
	int rc;
	while ((rc = sqlite3_step(st)) == SQLITE_ROW) {
		Dictionary r;
		for (int i = 0; i < sqlite3_column_count(st); i++) {
			Variant v;
			switch (sqlite3_column_type(st, i)) {
				case SQLITE_INTEGER: v = int64_t(sqlite3_column_int64(st, i)); break;
				case SQLITE_FLOAT: v = sqlite3_column_double(st, i); break;
				case SQLITE_TEXT: v = String::utf8((const char *)sqlite3_column_text(st, i)); break;
				case SQLITE_BLOB: { PackedByteArray b; int n = sqlite3_column_bytes(st, i); b.resize(n); if (n) memcpy(b.ptrw(), sqlite3_column_blob(st, i), n); v = b; } break;
			}
			r[String::utf8(sqlite3_column_name(st, i))] = v;
		}
		out.push_back(r);
	}
	if (rc != SQLITE_DONE) { err = sqlite3_errmsg(db); UtilityFunctions::push_error("db: ", err, " in ", sql); }
	sqlite3_finalize(st);
	return out;
}
void GlobeDB::_bind_methods() {
	ClassDB::bind_method(D_METHOD("open", "path"), &GlobeDB::open);
	ClassDB::bind_method(D_METHOD("close"), &GlobeDB::close);
	ClassDB::bind_method(D_METHOD("exec", "sql"), &GlobeDB::exec);
	ClassDB::bind_method(D_METHOD("query", "sql", "args"), &GlobeDB::query, DEFVAL(Array()));
	ClassDB::bind_method(D_METHOD("save", "batch"), &GlobeDB::save);
	ClassDB::bind_method(D_METHOD("saved", "wait"), &GlobeDB::saved);
	ClassDB::bind_method(D_METHOD("error"), &GlobeDB::error);
	ClassDB::bind_method(D_METHOD("in_transaction"), &GlobeDB::in_transaction);
}
}
