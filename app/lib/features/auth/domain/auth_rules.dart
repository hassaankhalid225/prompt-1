/// Section 4.1 of docs/prd/01_start_account_settings.md.
abstract final class AuthRules {
  static const passwordMin = 10;
  static const passwordMax = 72;
  static const codeLength = 6;
  static const codeLife = Duration(minutes: 15);
  static const sendWait = Duration(seconds: 60);
  static const wrongCodes = 5;

  static final _email = RegExp(r'^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$');

  static String cleanEmail(String typed) => typed.trim().toLowerCase();

  static bool isEmail(String email) =>
      email.length <= 254 && _email.hasMatch(email);

  /// Digits only, so a code pasted with spaces works.
  static String cleanCode(String typed) =>
      typed.replaceAll(RegExp('[^0-9]'), '');

  /// The address to open after signing in. Only a path inside the app is
  /// accepted; anything that a browser could read as another site is dropped.
  static String? safeNext(String? next) {
    if (next == null || !next.startsWith('/') || next.startsWith('//')) {
      return null;
    }
    if (next.contains(r'\') || next.contains(RegExp(r'[\x00-\x1f]'))) {
      return null;
    }
    final uri = Uri.tryParse(next);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
    return next;
  }
}
