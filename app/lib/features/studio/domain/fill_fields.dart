/// Puts values into a reusable text. A field with no value becomes a blank,
/// so that nobody sends it by accident.
abstract final class Fields {
  static final _field = RegExp(r'\{\{\s*([a-z_.]+)\s*\}\}');

  /// The fields a reply can use, in the order of the picker.
  static const all = [
    'my.name',
    'my.business_name',
    'client.name',
    'client.first_name',
    'client.company',
    'lead.title',
    'today',
  ];

  static String fill(String body, Map<String, String?> values) =>
      body.replaceAllMapped(_field, (match) {
        final value = values[match[1]]?.replaceAll(RegExp(r'\s+'), ' ').trim();
        // A value is plain text: it must not look like a field or a blank.
        return value == null || value.isEmpty
            ? '[[${match[1]!.replaceAll(RegExp('[._]'), ' ')}]]'
            : value.replaceAll('[[', '[').replaceAll('{{', '{');
      });
}
