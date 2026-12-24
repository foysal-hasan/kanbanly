import 'package:kanbanly/core/core.dart';

/// Workspace preferences and read inbox items.
class WorkspaceSettings extends Equatable {
  const WorkspaceSettings({
    this.strictLimits = false,
    this.compactCards = false,
    this.staleDays = 5,
    this.readInbox = const {},
  });

  /// Refuse moves into full columns instead of only warning.
  final bool strictLimits;
  final bool compactCards;

  /// Days in one column before a card counts as stuck.
  final int staleDays;
  final Set<String> readInbox;

  WorkspaceSettings copyWith({
    bool? strictLimits,
    bool? compactCards,
    int? staleDays,
    Set<String>? readInbox,
  }) => WorkspaceSettings(
    strictLimits: strictLimits ?? this.strictLimits,
    compactCards: compactCards ?? this.compactCards,
    staleDays: staleDays ?? this.staleDays,
    readInbox: readInbox ?? this.readInbox,
  );

  @override
  List<Object?> get props => [strictLimits, compactCards, staleDays, readInbox];
}

class WorkspaceCubit extends Cubit<WorkspaceSettings> {
  WorkspaceCubit(this._services) : super(_restore(_services));

  final AppServices _services;

  static String _key(AppServices s, String name) =>
      '${s.namespace}.workspace.$name';

  static WorkspaceSettings _restore(AppServices s) {
    const defaults = WorkspaceSettings();
    final p = s.preferences;
    return WorkspaceSettings(
      strictLimits: p.getBool(_key(s, 'strict')) ?? defaults.strictLimits,
      compactCards: p.getBool(_key(s, 'compact')) ?? defaults.compactCards,
      staleDays: p.getInt(_key(s, 'stale')) ?? defaults.staleDays,
      readInbox: {...?p.getStringList(_key(s, 'read'))},
    );
  }

  Future<void> save(WorkspaceSettings next) async {
    emit(next);
    final p = _services.preferences;
    await p.setBool(_key(_services, 'strict'), next.strictLimits);
    await p.setBool(_key(_services, 'compact'), next.compactCards);
    await p.setInt(_key(_services, 'stale'), next.staleDays);
    await p.setStringList(_key(_services, 'read'), next.readInbox.toList());
  }

  /// Marks [ids] read and forgets everything not in [current].
  void markRead(Iterable<String> ids, Iterable<String> current) => save(
    state.copyWith(
      readInbox: {...state.readInbox, ...ids}.intersection(current.toSet()),
    ),
  );
}
