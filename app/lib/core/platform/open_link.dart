import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an address in the browser of the device. False when it could not.
final Provider<Future<bool> Function(Uri address)> openLinkProvider = Provider(
  (ref) => (address) async {
    try {
      return await launchUrl(address, mode: LaunchMode.externalApplication);
    } on PlatformException {
      return false;
    }
  },
);
