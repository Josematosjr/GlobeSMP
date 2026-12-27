#include "wire.hpp"
#include <cstring>
#include <godot_cpp/classes/e_net_connection.hpp>
#include <godot_cpp/classes/e_net_packet_peer.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/callable_method_pointer.hpp>
using namespace godot;
namespace globe {

GlobeWire::~GlobeWire() { _close(); }

int GlobeWire::start(int port, int most, int channels, const Ref<TLSOptions> &secret, int patience_) {
	_close();
	net.instantiate();
	Error e = net->create_server(port, most, channels);
	if (e == OK && secret.is_valid()) e = net->get_host()->dtls_server_setup(secret);
	if (e != OK) {
		net->close();
		net.unref();
		return e;
	}
	net->connect("peer_connected", callable_mp(this, &GlobeWire::came));
	net->connect("peer_disconnected", callable_mp(this, &GlobeWire::left));
	patience = patience_;
	looks = secret.is_valid() ? 2 : 1;
	ends = ring = false;
	open = true;
	runner = std::thread([this] { run(); });
	return OK;
}

// Both are called by net->poll(), so on the thread.
void GlobeWire::came(int id) {
	Item i{ CAME, id };
	if (Ref<ENetPacketPeer> p = net->get_peer(id); p.is_valid()) {
		i.at = p->get_remote_address();
		p->throttle_configure(1000, 32, 0); // see _steady() in net.gd
		if (patience) p->set_timeout(0, patience, patience);
	}
	there[id] = true;
	heard.push_back(i);
}
void GlobeWire::left(int id) {
	there.erase(id);
	heard.push_back({ LEFT, id });
}

void GlobeWire::run() {
	std::vector<Item> say;
	for (bool last = false; !last;) {
		{
			std::unique_lock<std::mutex> l(m);
			bell.wait_for(l, std::chrono::milliseconds(looks > 1 ? 1 : 2), [this] { return ring || ends; });
			if (ring || ends) std::swap(say, out);
			ring = false;
			last = ends;
		}
		for (Item &i : say) {
			if (i.who > 0 && !there.count(i.who)) continue; // gone, and the game doesn't know yet
			if (i.kind != MESSAGE) {
				net->disconnect_peer(i.who, i.kind == DROP);
				continue;
			}
			net->set_target_peer(i.who);
			net->set_transfer_channel(i.channel);
			net->set_transfer_mode(i.mode);
			net->put_packet(i.data);
		}
		say.clear();
		for (int i = 0; i < looks; i++) net->poll();
		while (net->get_available_packet_count() > 0) {
			Item i{ MESSAGE, net->get_packet_peer(), net->get_packet_channel(), net->get_packet_mode() };
			i.data = net->get_packet();
			heard.push_back(std::move(i));
		}
		if (heard.empty()) continue;
		std::lock_guard<std::mutex> l(m);
		for (Item &i : heard) in.push_back(std::move(i));
		heard.clear();
	}
}

void GlobeWire::flush() {
	{
		std::lock_guard<std::mutex> l(m);
		if (out.empty()) return;
		ring = true;
	}
	bell.notify_one();
}

String GlobeWire::address(int id) const {
	auto i = places.find(id);
	return i == places.end() ? String() : i->second;
}

void GlobeWire::_poll() {
	if (!open) return;
	flush();
	std::vector<Item> got;
	{
		std::lock_guard<std::mutex> l(m);
		std::swap(got, in);
	}
	for (Item &i : got) {
		if (i.kind == MESSAGE) mine.push_back(std::move(i));
		else if (i.kind == CAME) {
			places[i.who] = i.at;
			emit_signal("peer_connected", i.who);
		} else {
			places.erase(i.who);
			emit_signal("peer_disconnected", i.who);
		}
	}
}

Error GlobeWire::_get_packet(const uint8_t **buffer, int32_t *size) {
	if (mine.empty()) return ERR_UNAVAILABLE;
	now = std::move(mine.front());
	mine.pop_front();
	*buffer = now.data.ptr();
	*size = int32_t(now.data.size());
	return OK;
}

Error GlobeWire::_put_packet(const uint8_t *buffer, int32_t size) {
	if (!open) return ERR_UNCONFIGURED;
	Item i{ MESSAGE, to, channel, mode };
	i.data.resize(size);
	if (size) memcpy(i.data.ptrw(), buffer, size);
	std::lock_guard<std::mutex> l(m);
	out.push_back(std::move(i));
	return OK;
}

void GlobeWire::_disconnect_peer(int32_t id, bool force) {
	std::lock_guard<std::mutex> l(m);
	out.push_back({ force ? DROP : KICK, id });
}

// What was said before still goes out.
void GlobeWire::_close() {
	if (runner.joinable()) {
		{
			std::lock_guard<std::mutex> l(m);
			ends = true;
		}
		bell.notify_one();
		runner.join();
	}
	if (net.is_valid()) {
		net->disconnect("peer_connected", callable_mp(this, &GlobeWire::came));
		net->disconnect("peer_disconnected", callable_mp(this, &GlobeWire::left));
		net->close();
		net.unref();
	}
	open = false;
	mine.clear();
	in.clear();
	out.clear();
	heard.clear();
	there.clear();
	places.clear();
}

void GlobeWire::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start", "port", "most", "channels", "secret", "patience"), &GlobeWire::start);
	ClassDB::bind_method(D_METHOD("flush"), &GlobeWire::flush);
	ClassDB::bind_method(D_METHOD("address", "id"), &GlobeWire::address);
}
}
