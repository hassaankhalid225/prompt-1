import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the device has a network. It says nothing about the server: a call
/// can still fail, and each screen handles that. Until the device answers it
/// counts as online, so nothing is switched off for no reason.
final onlineProvider = StreamProvider<bool>((ref) async* {
  bool online(List<ConnectivityResult> found) =>
      found.any((result) => result != ConnectivityResult.none);
  final connectivity = Connectivity();
  yield online(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(online);
});
