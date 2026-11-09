import 'dart:convert';
import 'preferences_store.dart';
import 'app_store.dart';
import 'web_content_service.dart';

/// Store each article body once. Search snapshots keep only ordered URL links.
class PreferencesArticleCache implements WebArticleCache {
  PreferencesArticleCache({this.records});
  final PreferencesStore? records;
  @override
  Future<List<WebArticle>> load(String key) async {
    final db = records ?? await AppStore.instance.records;
    final links = await db.query(
      'web_article_sets',
      where: 'cacheKey = ?',
      whereArgs: [key],
      orderBy: 'position ASC',
    );
    final articlesByUrl = {
      for (final row in await db.query('web_articles')) row['url']: row,
    };
    final rows = [
      for (final link in links)
        if (articlesByUrl.containsKey(link['articleUrl']))
          {
            ...articlesByUrl[link['articleUrl']]!,
            'text': articlesByUrl[link['articleUrl']]!['content'],
          },
    ];
    if (rows.isNotEmpty) return rows.map(_article).toList();
    final legacy = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: ['article-cache:$key'],
    );
    if (legacy.isEmpty) return [];
    final articles = (jsonDecode(legacy.single['value'] as String) as List)
        .map((a) => _article(Map<String, Object?>.from(a as Map)))
        .toList();
    // Old JSON snapshots remain readable until a successful normalized write.
    await save(key, articles);
    return articles;
  }

  static WebArticle _article(Map<String, Object?> a) => WebArticle(
    title: a['title'] as String,
    text: a['text'] as String,
    url: a['url'] as String,
    source: a['source'] as String,
  );
  @override
  Future<void> save(String key, List<WebArticle> articles) async {
    final db = records ?? await AppStore.instance.records;
    await db.transaction((tx) async {
      await tx.delete(
        'web_article_sets',
        where: 'cacheKey = ?',
        whereArgs: [key],
      );
      final unique = {
        for (final article in articles) article.url: article,
      }.values;
      var position = 0;
      for (final article in unique) {
        await tx.insert('web_articles', {
          'url': article.url,
          'title': article.title,
          'content': article.text,
          'source': article.source,
        }, conflictAlgorithm: 'replace');
        await tx.insert('web_article_sets', {
          'cacheKey': key,
          'articleUrl': article.url,
          'position': position++,
        });
      }
      await tx.delete(
        'settings',
        where: 'key = ?',
        whereArgs: ['article-cache:$key'],
      );
    });
  }
}
