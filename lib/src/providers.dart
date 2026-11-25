import 'models/category.dart';
import 'services/category_catalog_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'services/content_api_service.dart';
import 'services/podcast_service.dart';
import 'services/study_material_builder.dart';
import 'services/app_store.dart';
import 'models/flashcard.dart';
import 'models/summary.dart';
import 'models/exercise.dart';
import 'models/video.dart';
import 'models/podcast_episode.dart';
import 'models/study_flow.dart';

// ── Singletons ───────────────────────────────────────────────
final appStoreProvider = Provider<AppStore>((_) => AppStore.instance);
final contentApiProvider = Provider<ContentApiService>(
  (ref) => ContentApiService(),
);
final podcastServiceProvider = Provider<PodcastService>(
  (ref) => PodcastService(),
);

final categoryCatalogProvider = FutureProvider<List<Category>>(
  (ref) => CategoryCatalogService().load(),
);

final selectedStudyFlowProvider = StateProvider<int?>((ref) => null);

// ── Data providers ───────────────────────────────────────────
// Keep database reads independent from the selected flow. Mutations invalidate
// the raw library; switching filters only recomputes the in-memory selection.
final allFlashcardsProvider = FutureProvider<List<Flashcard>>(
  (ref) async => (await ref.read(appStoreProvider).getAll('flashcards'))
      .map(Flashcard.fromMap)
      .toList(),
);
final allSummariesProvider = FutureProvider<List<Summary>>(
  (ref) async => (await ref.read(appStoreProvider).getAll('summaries'))
      .map(Summary.fromMap)
      .where(StudyMaterialBuilder.isSummaryValid)
      .toList(),
);
final allExercisesProvider = FutureProvider<List<Exercise>>(
  (ref) async => (await ref.read(appStoreProvider).getAll('exercises'))
      .map(Exercise.fromMap)
      .map(Exercise.sanitize)
      .toList(),
);
final allVideosProvider = FutureProvider<List<Video>>(
  (ref) async => (await ref.read(appStoreProvider).getAll('videos'))
      .map(Video.fromMap)
      .toList(),
);

final allPodcastsProvider = FutureProvider<List<PodcastEpisode>>(
  (ref) async => (await ref.read(appStoreProvider).getAll('podcasts'))
      .map(PodcastEpisode.fromMap)
      .toList(),
);
final podcastsProvider = FutureProvider<List<PodcastEpisode>>(
  (ref) async {
    final selected = ref.watch(selectedStudyFlowProvider);
    final flows = await ref.watch(studyFlowsProvider.future);
    final items = await ref.watch(allPodcastsProvider.future);
    if (selected == null) {
      final languagePodcastIds = flows
          .where((f) => f.plan.categoryId == 'languages')
          .expand((f) => f.podcastIds)
          .toSet();
      return items.where((ep) => languagePodcastIds.contains(ep.id)).toList();
    }
    final flow = flows.where((f) => f.id == selected).firstOrNull;
    if (flow == null || flow.plan.categoryId != 'languages') {
      return const <PodcastEpisode>[];
    }
    final ids = flow.podcastIds.toSet();
    return items.where((ep) => ids.contains(ep.id)).toList();
  },
);

Future<List<T>> _filterLibrary<T>(
  Ref ref,
  Future<List<T>> library,
  List<int> Function(StudyFlow) linkedIds,
  int? Function(T) id, {
  bool Function(StudyFlow, T)? matchesScope,
}) async {
  final selected = ref.watch(selectedStudyFlowProvider);
  final flows = selected == null ? null : ref.watch(studyFlowsProvider.future);
  final items = await library;
  if (flows == null) return items;
  final flow = (await flows).where((f) => f.id == selected).firstOrNull;
  if (flow == null) return <T>[];
  final ids = linkedIds(flow).toSet();
  return items.where((item) {
    final itemId = id(item);
    if (itemId != null && ids.contains(itemId)) return true;
    return matchesScope?.call(flow, item) ?? false;
  }).toList();
}

final flashcardsProvider = FutureProvider<List<Flashcard>>(
  (ref) => _filterLibrary(
    ref,
    ref.watch(allFlashcardsProvider.future),
    (flow) => flow.flashcardIds,
    (card) => card.id,
    matchesScope: (flow, card) => flow.plan.containsMaterial(
      question: card.question,
      materialCategory: card.categoryId,
      materialSubcategory: card.subcategory,
    ),
  ),
);
final summariesProvider = FutureProvider<List<Summary>>(
  (ref) => _filterLibrary(
    ref,
    ref.watch(allSummariesProvider.future),
    (flow) => flow.summaryIds,
    (summary) => summary.id,
    matchesScope: (flow, summary) =>
        StudyMaterialBuilder.isSummaryValid(summary, activePlan: flow.plan),
  ),
);
final exercisesProvider = FutureProvider<List<Exercise>>(
  (ref) => _filterLibrary(
    ref,
    ref.watch(allExercisesProvider.future),
    (flow) => flow.exerciseIds,
    (exercise) => exercise.id,
    matchesScope: (flow, exercise) => flow.plan.containsMaterial(
      question: exercise.question,
      materialCategory: exercise.categoryId,
      materialSubcategory: exercise.subcategory,
    ),
  ),
);
final videosProvider = FutureProvider<List<Video>>(
  (ref) => _filterLibrary(
    ref,
    ref.watch(allVideosProvider.future),
    (flow) => flow.videoIds,
    (video) => video.id,
  ),
);

class StudyFlowNotifier extends AsyncNotifier<List<StudyFlow>> {
  AppStore get db => ref.read(appStoreProvider);
  @override
  Future<List<StudyFlow>> build() async =>
      (await db.getAll('studyflows')).map(StudyFlow.fromMap).toList();

  Future<void> loadStudyFlows() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> addStudyFlow(StudyFlow flow) async {
    await db.insert('studyflows', flow.toMap());
    await loadStudyFlows();
  }

  Future<void> updateStudyFlow(StudyFlow flow) async {
    if (flow.id == null) return;
    await db.update(
      'studyflows',
      flow.id!,
      flow.copyWith(updatedAt: DateTime.now()).toMap(),
    );
    await loadStudyFlows();
  }

  Future<void> deleteStudyFlow(int id) async {
    await db.deleteStudyFlow(id);
    await loadStudyFlows();
  }
}

final studyFlowNotifierProvider =
    AsyncNotifierProvider<StudyFlowNotifier, List<StudyFlow>>(
      StudyFlowNotifier.new,
    );
// Compatibility name: both consumers now share exactly one async state/query.
final studyFlowsProvider = studyFlowNotifierProvider;

final isLawStudyFlowSelectedProvider = Provider<bool>((ref) {
  final selected = ref.watch(selectedStudyFlowProvider);
  if (selected == null) return false;
  final flows = ref.watch(studyFlowsProvider).asData?.value;
  final flow = flows?.where((f) => f.id == selected).firstOrNull;
  return flow?.isLaw ?? false;
});

final userFilesProvider = FutureProvider<List<Map<String, Object?>>>(
  (ref) async => (await ref.read(appStoreProvider).records).query(
    'user_files',
    columns: ['id', 'name', 'extension', 'size', 'createdAt'],
    orderBy: 'id DESC',
  ),
);

/// All material mutations share these invalidation rules.
final _libraryProviders = {
  'exercises': allExercisesProvider,
  'flashcards': allFlashcardsProvider,
  'summaries': allSummariesProvider,
  'videos': allVideosProvider,
  'podcasts': allPodcastsProvider,
};

Future<void> refreshLibrary(WidgetRef ref, String table) async {
  final provider = _libraryProviders[table];
  if (provider == null) throw ArgumentError.value(table, 'table');
  ref.invalidate(provider);
  await ref.read(studyFlowNotifierProvider.notifier).loadStudyFlows();
}

Future<void> refreshStudyContent(
  WidgetRef ref, {
  bool includeFiles = false,
}) async {
  if (includeFiles) ref.invalidate(userFilesProvider);
  for (final provider in _libraryProviders.values) {
    ref.invalidate(provider);
  }
  await ref.read(studyFlowNotifierProvider.notifier).loadStudyFlows();
}
