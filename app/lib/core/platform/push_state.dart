/// Whether this device shows notifications of the app when it is closed.
enum PushState { cannot, off, on, blocked }

/// What the server needs to reach this device.
class PushTicket {
  const PushTicket({
    required this.kind,
    required this.address,
    required this.name,
    this.p256dh,
    this.auth,
  });

  final String kind;
  final String address;
  final String name;
  final String? p256dh;
  final String? auth;

  Map<String, Object?> get json => {
    'kind': kind,
    'address': address,
    'name': name,
    'p256dh': p256dh,
    'auth': auth,
  };
}

/// The notifications of this device. A test and the demo have one of their own.
abstract interface class DevicePush {
  Future<PushState> state();

  /// The address the server has for this device, when it is on.
  Future<String?> address();

  /// Asks the person when the device has not asked yet. Null: not allowed, or
  /// it did not work; [state] tells which.
  Future<PushTicket?> turnOn(String? key);
  Future<void> turnOff();

  /// The place in the app of each notification that is pressed.
  Stream<String> get opened;
}

class NoPush implements DevicePush {
  const NoPush();

  @override
  Future<PushState> state() async => PushState.cannot;
  @override
  Future<String?> address() async => null;
  @override
  Future<PushTicket?> turnOn(String? key) async => null;
  @override
  Future<void> turnOff() async {}
  @override
  Stream<String> get opened => const Stream.empty();
}
