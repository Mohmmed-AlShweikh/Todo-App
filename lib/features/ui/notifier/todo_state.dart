import 'package:freezed_annotation/freezed_annotation.dart';
import '../../data/model/todo.dart';

part 'todo_state.freezed.dart';

@freezed
class TodoState with _$TodoState {
  const factory TodoState.initial() = _Initial;

  const factory TodoState.loading() = _Loading;

  const factory TodoState.loaded({
    required List<Todo> todos,
    required List<Todo> allTodos,
    required bool hasMore,
    required int page,
    @Default(false) bool isLoadingMore,
    @Default('') String searchQuery,
  }) = _Loaded;

  const factory TodoState.error(String message) = _Error;
}
