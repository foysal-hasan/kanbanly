import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'network.dart';

/// A domain object with a stable identity.
abstract class Entity extends Equatable {
  const Entity();

  String get id;
}

/// Domain-facing contract for a collection of entities.
abstract interface class CrudRepository<T extends Entity> {
  Future<List<T>> fetchAll();
  Future<T> create(T item);
  Future<T> update(T item);
  Future<void> delete(String id);
}

/// REST implementation of [CrudRepository].
class RestRepository<T extends Entity> implements CrudRepository<T> {
  const RestRepository({
    required this.api,
    required this.path,
    required this.fromJson,
    required this.toJson,
  });

  final ApiClient api;

  /// Collection path, for example `/products`.
  final String path;
  final T Function(Json json) fromJson;
  final Json Function(T item) toJson;

  @override
  Future<List<T>> fetchAll() async =>
      (await api.getList(path)).map(fromJson).toList();

  @override
  Future<T> create(T item) async =>
      fromJson(await api.post(path, toJson(item)));

  @override
  Future<T> update(T item) async =>
      fromJson(await api.put('$path/${item.id}', toJson(item)));

  @override
  Future<void> delete(String id) => api.delete('$path/$id');
}

/// Failed writes, shown to the user as a snack bar.
final StreamController<AppFailure> writeFailures =
    StreamController<AppFailure>.broadcast();

enum LoadStatus { loading, ready, failure }

class CollectionState<T> extends Equatable {
  const CollectionState({
    this.status = LoadStatus.loading,
    this.items = const [],
    this.error,
  });

  final LoadStatus status;
  final List<T> items;
  final String? error;

  @override
  List<Object?> get props => [status, items, error];
}

/// Loads and mutates a collection. Writes are optimistic and roll back, with
/// [CollectionState.error] set, when the request fails.
class CollectionCubit<T extends Entity> extends Cubit<CollectionState<T>> {
  CollectionCubit(this.repository) : super(CollectionState<T>()) {
    load();
  }

  final CrudRepository<T> repository;

  List<T> get items => state.items;

  T? byId(String id) {
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Future<void> load() async {
    emit(CollectionState<T>(items: state.items));
    try {
      final items = await repository.fetchAll();
      _emit(items);
    } on AppFailure catch (failure) {
      if (isClosed) return;
      emit(
        CollectionState<T>(
          status: LoadStatus.failure,
          items: state.items,
          error: failure.message,
        ),
      );
    }
  }

  /// Inserts [item] at the front of the list.
  Future<bool> add(T item) =>
      _write([item, ...state.items], () => repository.create(item));

  Future<bool> update(T item) => _write([
    for (final current in state.items) current.id == item.id ? item : current,
  ], () => repository.update(item));

  Future<bool> remove(String id) => _write(
    state.items.where((item) => item.id != id).toList(),
    () => repository.delete(id),
  );

  Future<bool> _write(List<T> next, Future<void> Function() request) async {
    final previous = state.items;
    _emit(next);
    try {
      await request();
      return true;
    } on AppFailure catch (failure) {
      _emit(previous, error: failure.message);
      writeFailures.add(failure);
      return false;
    }
  }

  void _emit(List<T> items, {String? error}) {
    if (isClosed) return;
    emit(
      CollectionState<T>(status: LoadStatus.ready, items: items, error: error),
    );
  }
}
