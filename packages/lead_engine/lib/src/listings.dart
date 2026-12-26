/// What may be read from the words of a listing on a job board. The board
/// gives its own fields, and a yearly wage in the text is no budget.
Map<String, Object?> listingFields(Map<String, Object?> found) => {
  for (final MapEntry(:key, :value) in found.entries)
    if (const {'skills', 'timeline_stated', 'flags'}.contains(key)) key: value,
  'field_sources': {
    if (found['field_sources'] case {'skills': final Object by}) 'skills': by,
  },
};
