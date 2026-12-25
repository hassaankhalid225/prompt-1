/// Web addresses as people type them.
abstract final class WebAddress {
  static bool isValid(String text) {
    final uri = Uri.tryParse(text);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.contains('.') &&
        !text.contains(' ');
  }
}
