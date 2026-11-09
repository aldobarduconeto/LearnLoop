const _accentReplacements = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
};

final _normalizationPattern = RegExp(
  r'\s+|[' + _accentReplacements.keys.join() + ']',
);

/// Shared by search, catalog deduplication and StudyFlow rewards.
String normalizeText(String value) =>
    value.trim().toLowerCase().replaceAllMapped(
      _normalizationPattern,
      (match) => _accentReplacements[match[0]] ?? ' ',
    );
