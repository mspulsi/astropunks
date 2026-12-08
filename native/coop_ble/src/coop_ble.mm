// CoreBluetooth side of CoopBLE (see coop_ble.h). Compiled as Objective-C++
// with clang modules, so the object file asks the linker for CoreBluetooth
// itself and the iOS export needs no extra framework settings.
#include "coop_ble.h"

#include <godot_cpp/core/class_db.hpp>

#import <CoreBluetooth/CoreBluetooth.h>
#import <Foundation/Foundation.h>

using namespace godot;

// The game's own service, and the prefix of every name it advertises.
static NSString *const kServiceUUID = @"7A1C2E3D-5B4F-4C6A-9E8D-1F2A3B4C5D6E";
static NSString *const kNamePrefix = @"CG ";

static String state_name(CBManagerState s) {
	switch (s) {
		case CBManagerStatePoweredOn: return "on";
		case CBManagerStatePoweredOff: return "off";
		case CBManagerStateUnauthorized: return "unauthorized";
		case CBManagerStateUnsupported: return "unsupported";
		case CBManagerStateResetting: return "resetting";
		default: return "unknown";
	}
}

@interface CoopBLEDelegate : NSObject <CBCentralManagerDelegate, CBPeripheralManagerDelegate>
@property(nonatomic, assign) CoopBLE *owner;
@property(nonatomic, strong) CBCentralManager *central;
@property(nonatomic, strong) CBPeripheralManager *peripheral;
@property(nonatomic, copy) NSString *advertisedName; // nil: not advertising
@property(nonatomic, assign) BOOL scanning;
@property(nonatomic, assign) BOOL debug; // also report every device heard ("seen")
@end

@implementation CoopBLEDelegate

// The managers are made on first use, so the Bluetooth permission is only
// asked for when the player Hosts or Joins. Callbacks come on the main queue.
- (CBCentralManager *)centralManager {
	if (!self.central) {
		self.central = [[CBCentralManager alloc] initWithDelegate:self queue:nil];
	}
	return self.central;
}

- (CBPeripheralManager *)peripheralManager {
	if (!self.peripheral) {
		self.peripheral = [[CBPeripheralManager alloc] initWithDelegate:self queue:nil];
	}
	return self.peripheral;
}

- (void)advertise {
	if (self.advertisedName == nil || self.peripheral.state != CBManagerStatePoweredOn) {
		return;
	}
	[self.peripheral stopAdvertising];
	[self.peripheral startAdvertising:@{
		CBAdvertisementDataServiceUUIDsKey : @[ [CBUUID UUIDWithString:kServiceUUID] ],
		CBAdvertisementDataLocalNameKey : self.advertisedName,
	}];
}

- (void)scan {
	if (!self.scanning || self.central.state != CBManagerStatePoweredOn) {
		return;
	}
	// No system-level service filter: an advertisement only holds 31 bytes, and
	// macOS may move the 128-bit service UUID out of the main packet when the
	// name is long, which a filtered iOS scan never sees (found in testing:
	// the phone saw nothing the Mac advertised). Matching happens below instead.
	[self.central scanForPeripheralsWithServices:nil
										 options:@{CBCentralManagerScanOptionAllowDuplicatesKey : @YES}];
}

- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
	if (self.owner) {
		self.owner->emit_state(state_name(central.state));
	}
	[self scan];
}

- (void)peripheralManagerDidUpdateState:(CBPeripheralManager *)peripheral {
	if (self.owner) {
		self.owner->emit_state(state_name(peripheral.state));
	}
	[self advertise];
}

- (void)peripheralManagerDidStartAdvertising:(CBPeripheralManager *)peripheral error:(NSError *)error {
	if (self.owner) {
		self.owner->emit_advertising(error == nil, error ? String::utf8(error.localizedDescription.UTF8String) : String());
	}
}

- (void)centralManager:(CBCentralManager *)central
	didDiscoverPeripheral:(CBPeripheral *)peripheral
		advertisementData:(NSDictionary<NSString *, id> *)advertisementData
					 RSSI:(NSNumber *)RSSI {
	NSString *name = advertisementData[CBAdvertisementDataLocalNameKey] ?: peripheral.name;
	if (self.owner == nullptr) {
		return;
	}
	if (self.debug) {
		NSMutableArray *ids = [NSMutableArray array];
		for (CBUUID *u in (advertisementData[CBAdvertisementDataServiceUUIDsKey] ?: @[])) [ids addObject:u.UUIDString];
		for (CBUUID *u in (advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] ?: @[])) [ids addObject:[@"overflow:" stringByAppendingString:u.UUIDString]];
		self.owner->emit_seen(String::utf8(peripheral.identifier.UUIDString.UTF8String), String::utf8((name ?: @"").UTF8String),
			String::utf8([ids componentsJoinedByString:@","].UTF8String), RSSI.intValue);
	}
	// Ours only if this advertisement itself carries our service UUID (main
	// packet or overflow area) or a name with the game's prefix. Never trust
	// peripheral.name here: it is a cache, and an iPhone keeps sending other
	// advertisements (Continuity) under the name it last used, so a phone that
	// stopped advertising the game still matched (found in the spike, ticket 09).
	NSString *advertised = advertisementData[CBAdvertisementDataLocalNameKey];
	CBUUID *ours = [CBUUID UUIDWithString:kServiceUUID];
	NSArray *uuids = [(advertisementData[CBAdvertisementDataServiceUUIDsKey] ?: @[])
		arrayByAddingObjectsFromArray:(advertisementData[CBAdvertisementDataOverflowServiceUUIDsKey] ?: @[])];
	BOOL has_service = [uuids containsObject:ours];
	if (!has_service && ![advertised hasPrefix:kNamePrefix]) {
		return;
	}
	// Only the name in this advertisement, never peripheral.name: that cache can
	// hold a Lobby's older token, which the Host refused (TestFlight, 2026-12-07).
	// A packet without the name (the scan response comes separately) is skipped.
	if (advertised == nil) {
		return;
	}
	self.owner->emit_found(String::utf8(advertised.UTF8String), RSSI.intValue);
}

@end

CoopBLE::CoopBLE() {
	CoopBLEDelegate *d = [[CoopBLEDelegate alloc] init];
	d.owner = this;
	impl = (__bridge_retained void *)d;
}

CoopBLE::~CoopBLE() {
	CoopBLEDelegate *d = (__bridge_transfer CoopBLEDelegate *)impl;
	d.owner = nullptr;
	[d.central stopScan];
	[d.peripheral stopAdvertising];
	impl = nullptr;
}

void CoopBLE::start_advertising(const String &name) {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	d.advertisedName = [NSString stringWithUTF8String:name.utf8().get_data()];
	[d peripheralManager];
	[d advertise];
}

void CoopBLE::stop_advertising() {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	d.advertisedName = nil;
	[d.peripheral stopAdvertising];
}

void CoopBLE::start_scanning() {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	d.scanning = YES;
	[d centralManager];
	[d scan];
}

void CoopBLE::stop_scanning() {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	d.scanning = NO;
	[d.central stopScan];
}

String CoopBLE::get_state() const {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	CBManager *m = d.central ? (CBManager *)d.central : (CBManager *)d.peripheral;
	return m ? state_name(m.state) : String("unknown");
}

void CoopBLE::emit_found(const String &name, int rssi) {
	emit_signal("found", name, rssi);
}

void CoopBLE::emit_state(const String &state) {
	emit_signal("state_changed", state);
}

void CoopBLE::emit_advertising(bool ok, const String &error) {
	emit_signal("advertising", ok, error);
}

void CoopBLE::emit_seen(const String &id, const String &name, const String &services, int rssi) {
	emit_signal("seen", id, name, services, rssi);
}

void CoopBLE::set_debug(bool on) {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	d.debug = on;
}

bool CoopBLE::is_scanning() const {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	return d.central != nil && d.central.isScanning;
}

bool CoopBLE::is_advertising() const {
	CoopBLEDelegate *d = (__bridge CoopBLEDelegate *)impl;
	return d.peripheral != nil && d.peripheral.isAdvertising;
}

void CoopBLE::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start_advertising", "name"), &CoopBLE::start_advertising);
	ClassDB::bind_method(D_METHOD("stop_advertising"), &CoopBLE::stop_advertising);
	ClassDB::bind_method(D_METHOD("start_scanning"), &CoopBLE::start_scanning);
	ClassDB::bind_method(D_METHOD("stop_scanning"), &CoopBLE::stop_scanning);
	ClassDB::bind_method(D_METHOD("get_state"), &CoopBLE::get_state);
	ClassDB::bind_method(D_METHOD("set_debug", "on"), &CoopBLE::set_debug);
	ClassDB::bind_method(D_METHOD("is_scanning"), &CoopBLE::is_scanning);
	ClassDB::bind_method(D_METHOD("is_advertising"), &CoopBLE::is_advertising);
	ADD_SIGNAL(MethodInfo("seen", PropertyInfo(Variant::STRING, "id"), PropertyInfo(Variant::STRING, "name"),
		PropertyInfo(Variant::STRING, "services"), PropertyInfo(Variant::INT, "rssi")));
	ADD_SIGNAL(MethodInfo("found", PropertyInfo(Variant::STRING, "name"), PropertyInfo(Variant::INT, "rssi")));
	ADD_SIGNAL(MethodInfo("state_changed", PropertyInfo(Variant::STRING, "state")));
	ADD_SIGNAL(MethodInfo("advertising", PropertyInfo(Variant::BOOL, "ok"), PropertyInfo(Variant::STRING, "error")));
}
