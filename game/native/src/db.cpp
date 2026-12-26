#include "world.h"
#include "../sqlite/sqlite3.h"
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/utility_functions.hpp>
using namespace godot;
namespace globe {
GlobeDB::~GlobeDB() { close(); }
void GlobeDB::close() { if (db) sqlite3_close_v2(db); db = nullptr; }
bool GlobeDB::open(const String &path) {
	close();
	if (sqlite3_open(path.utf8().get_data(), &db) != SQLITE_OK) { err = sqlite3_errmsg(db); close(); return false; }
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
	return true;
}
Array GlobeDB::query(const String &sql, const Array &args) {
	Array out;
	err = "";
	if (!db) { err = "the save is not open"; return out; }
	sqlite3_stmt *st = nullptr;
	CharString cs = sql.utf8();
	if (sqlite3_prepare_v2(db, cs.get_data(), -1, &st, nullptr) != SQLITE_OK) { err = sqlite3_errmsg(db); UtilityFunctions::push_error("db: ", err, " in ", sql); return out; }
	for (int i = 0; i < args.size(); i++) {
		const Variant &v = args[i];
		switch (v.get_type()) {
			case Variant::NIL: sqlite3_bind_null(st, i + 1); break;
			case Variant::BOOL: case Variant::INT: sqlite3_bind_int64(st, i + 1, int64_t(v)); break;
			case Variant::FLOAT: sqlite3_bind_double(st, i + 1, double(v)); break;
			case Variant::PACKED_BYTE_ARRAY: { PackedByteArray b = v; sqlite3_bind_blob64(st, i + 1, b.ptr(), b.size(), SQLITE_TRANSIENT); } break;
			default: { CharString s = String(v).utf8(); sqlite3_bind_text(st, i + 1, s.get_data(), s.length(), SQLITE_TRANSIENT); }
		}
	}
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
	ClassDB::bind_method(D_METHOD("error"), &GlobeDB::error);
	ClassDB::bind_method(D_METHOD("in_transaction"), &GlobeDB::in_transaction);
}
}
