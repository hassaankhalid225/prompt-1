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

const _legal = String.fromEnvironment('LEGAL_SITE');

/// The website with the terms and the privacy policy, or null while they are
/// not in force. Then the app does not speak of them.
final Provider<Uri?> legalSiteProvider = Provider(
  (ref) => _legal.isEmpty ? null : Uri.parse(_legal),
);

/// A chat in WhatsApp with a number that has its country, or null. The person
/// writes and sends there. The form of the link is WhatsApp's own:
/// https://faq.whatsapp.com/5913398998672934
Uri? whatsAppChat(String? phone) {
  final number = phone?.trim() ?? '';
  if (!number.startsWith('+') && !number.startsWith('00')) return null;
  final digits = number
      .replaceAll('(0)', '')
      .replaceAll(RegExp(r'\D'), '')
      .replaceFirst(RegExp('^0+'), '');
  return digits.length < 8 || digits.length > 15
      ? null
      : Uri.https('wa.me', '/$digits');
}
