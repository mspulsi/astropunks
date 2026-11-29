// CoopBLE: Bluetooth Low Energy for the Lobby (tickets 09 and 21, ADR 0002).
// A Godot singleton ("CoopBLE") on iOS and macOS, backed by CoreBluetooth.
// The Host advertises a short name (its Join Code and a token) under the
// game's service UUID; joining phones scan for that service and report every
// name they see with its signal strength. Nothing here is security: it is a
// convenience guard that the players are in the same room.
#pragma once

#include <godot_cpp/classes/object.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

class CoopBLE : public Object {
	GDCLASS(CoopBLE, Object)

	void *impl = nullptr; // the Objective-C delegate (retained)

protected:
	static void _bind_methods();

public:
	CoopBLE();
	~CoopBLE();

	// Advertise `name` (kept short, starting "CG ") until stopped; "advertising"
// reports whether it started.
	void start_advertising(const String &name);
	void stop_advertising();
	// Report every advertiser of the game's service through "found".
	void start_scanning();
	void stop_scanning();
	// "unknown", "resetting", "unsupported", "unauthorized", "off" or "on".
	String get_state() const;

	// Called from the Objective-C side, on the main thread.
	void emit_found(const String &name, int rssi);
	void emit_state(const String &state);
	void emit_advertising(bool ok, const String &error);
	void emit_seen(const String &id, const String &name, const String &services, int rssi);
	// Diagnostics: report every device heard through "seen" (id, name, service UUIDs, rssi).
	void set_debug(bool on);
	bool is_scanning() const;
	bool is_advertising() const;
};

} // namespace godot
