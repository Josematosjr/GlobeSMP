#pragma once
#include <atomic>
#include <condition_variable>
#include <deque>
#include <map>
#include <unordered_map>
#include <mutex>
#include <thread>
#include <vector>
#include <godot_cpp/classes/e_net_multiplayer_peer.hpp>
#include <godot_cpp/classes/multiplayer_peer_extension.hpp>
#include <godot_cpp/classes/tls_options.hpp>
namespace globe {
// The server's side of the connection: ENet as always, but on a thread of its own. Taking packets apart, putting them together,
// encrypting them and asking again for lost ones costs the thread that runs the game nothing, and nobody loses the server
// because one of its frames takes long. The players' games use ENetMultiplayerPeer and see no difference.
class GlobeWire : public godot::MultiplayerPeerExtension {
	GDCLASS(GlobeWire, godot::MultiplayerPeerExtension)
	enum Kind { MESSAGE, MAIL, CAME, LEFT, KICK, DROP };
	struct Item { Kind kind; int who = 0, channel = 0; TransferMode mode = TRANSFER_MODE_RELIABLE; godot::PackedByteArray data; godot::String at; std::vector<godot::PackedByteArray> mail; };
	godot::Ref<godot::ENetMultiplayerPeer> net; // only the thread touches it while it runs
	std::thread runner;
	std::mutex m; // of what follows
	std::condition_variable bell;
	std::vector<Item> out, in;
	bool ring = false, ends = false;
	// of the game's thread
	std::deque<Item> got, mine; // not looked at yet, and messages for the engine
	Item now;
	std::unordered_map<int, std::vector<godot::PackedByteArray>> mail; // for whoever listens, until deliver()
	std::map<int, godot::String> places; // who is connected, from where
	int to = 0, channel = 0;
	TransferMode mode = TRANSFER_MODE_RELIABLE;
	bool open = false, refuses = false;
	int patience = 0;
	int looks = 1; // with encryption ENet lets in one new player each time it looks and forgets who comes while 16 wait: 300 who come back at once would try for minutes
	// of the thread
	std::map<int, bool> there;
	std::vector<Item> heard, gone;
	void run();
	void came(int id);
	void left(int id);
	static godot::PackedByteArray letter(const std::vector<godot::PackedByteArray> &mail);

protected:
	static void _bind_methods();

public:
	~GlobeWire();
	int start(int port, int most, int channels, const godot::Ref<godot::TLSOptions> &secret, int patience);
	void flush(); // what was said until now goes out at once
	godot::String address(int id) const;
	void listen(int id, bool does); // only those who listen are sent what post() says
	bool post(int id, const godot::PackedByteArray &m);
	int post_many(const godot::PackedInt32Array &ids, const godot::PackedByteArray &m); // to how many
	void deliver(int id); // one of them, before something reliable that doesn't go through post()
	void deliver_all();

	godot::Error _get_packet(const uint8_t **buffer, int32_t *size) override;
	godot::Error _put_packet(const uint8_t *buffer, int32_t size) override;
	int32_t _get_available_packet_count() const override { return int32_t(mine.size()); }
	int32_t _get_max_packet_size() const override { return 1 << 24; }
	int32_t _get_packet_channel() const override { return mine.empty() ? 0 : mine.front().channel; }
	TransferMode _get_packet_mode() const override { return mine.empty() ? TRANSFER_MODE_RELIABLE : mine.front().mode; }
	int32_t _get_packet_peer() const override { return mine.empty() ? 0 : mine.front().who; }
	void _set_transfer_channel(int32_t c) override { channel = c; }
	int32_t _get_transfer_channel() const override { return channel; }
	void _set_transfer_mode(TransferMode v) override { mode = v; }
	TransferMode _get_transfer_mode() const override { return mode; }
	void _set_target_peer(int32_t id) override { to = id; }
	bool _is_server() const override { return true; }
	void _poll() override;
	void _close() override;
	void _disconnect_peer(int32_t id, bool force) override;
	int32_t _get_unique_id() const override { return 1; }
	void _set_refuse_new_connections(bool v) override { refuses = v; }
	bool _is_refusing_new_connections() const override { return refuses; }
	bool _is_server_relay_supported() const override { return true; }
	ConnectionStatus _get_connection_status() const override { return open ? CONNECTION_CONNECTED : CONNECTION_DISCONNECTED; }
};
}
