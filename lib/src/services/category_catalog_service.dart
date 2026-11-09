import '../utils/text_normalization.dart';
import 'dart:convert';
import 'app_settings.dart';
import '../models/category.dart';

class CategoryCatalogService {
  static const storageKey = 'study_category_catalog_v1';
  static final _whitespaceRegex = RegExp(r'\s+');

  static String normalize(String value) => normalizeText(value);

  static String _validate(String value, String label, int limit) {
    final clean = value.trim().replaceAll(_whitespaceRegex, ' ');
    if (clean.isEmpty) throw ArgumentError('Informe $label.');
    if (clean.length > limit)
      throw ArgumentError('$label deve ter até $limit caracteres.');
    return clean;
  }

  static List<Category>? _cachedCategories;

  Future<List<Category>> load({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCategories != null) return _cachedCategories!;
    final prefs = await AppSettings.getInstance();
    final saved = prefs.getString(storageKey);
    final categories = [...Category.allCategories];
    if (saved == null) return _cachedCategories = categories;
    for (final item in jsonDecode(saved) as List) {
      final entry = Category.fromMap((item as Map).cast<String, dynamic>());
      final index = categories.indexWhere((c) => c.id == entry.id);
      if (index < 0) {
        categories.add(entry);
      } else {
        final original = categories[index];
        final merged = [...original.subcategories];
        for (final topic in entry.subcategories) {
          if (!merged.any((s) => normalize(s) == normalize(topic)))
            merged.add(topic);
        }
        categories[index] = Category(
          id: original.id,
          name: original.name,
          icon: original.icon,
          subcategories: merged,
        );
      }
    }
    return _cachedCategories = categories;
  }

  Future<void> _save(List<Category> categories) async {
    _cachedCategories = categories;
    final prefs = await AppSettings.getInstance();
    final ok = await prefs.setString(
      storageKey,
      jsonEncode(categories.map((c) => c.toMap()).toList()),
    );
    if (!ok)
      throw StateError('Não foi possível salvar o catálogo. Tente novamente.');
  }

  Future<Category> addCategory(String name, String firstTopic) async {
    final cleanName = _validate(name, 'o nome da categoria', 80);
    final cleanTopic = _validate(firstTopic, 'o tema específico', 160);
    final categories = await load();
    final index = categories.indexWhere(
      (c) => normalize(c.name) == normalize(cleanName),
    );
    final category = index < 0
        ? Category(
            id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
            name: cleanName,
            icon: '📚',
            subcategories: [cleanTopic],
          )
        : _withTopic(categories[index], cleanTopic);
    if (index < 0) {
      categories.add(category);
    } else {
      categories[index] = category;
    }
    await _save(categories);
    return category;
  }

  Category _withTopic(Category category, String topic) {
    final topics = [...category.subcategories];
    if (!topics.any((t) => normalize(t) == normalize(topic))) topics.add(topic);
    return Category(
      id: category.id,
      name: category.name,
      icon: category.icon,
      subcategories: topics,
    );
  }

  Future<Category> addTopic(String categoryId, String topic) async {
    final clean = _validate(topic, 'o tema específico', 160);
    final categories = await load();
    final index = categories.indexWhere((c) => c.id == categoryId);
    if (index < 0)
      throw StateError('Categoria não encontrada. Atualize o catálogo.');
    final updated = _withTopic(categories[index], clean);
    categories[index] = updated;
    await _save(categories);
    return updated;
  }
}
