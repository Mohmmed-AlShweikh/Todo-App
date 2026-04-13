import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../../data/model/todo.dart';
import 'todo_state.dart';
import '../../../../core/network/dioProvider.dart';

final todoProvider = StateNotifierProvider<TodoNotifier, TodoState>((ref) {
  final dio = ref.read(dioProvider);
  return TodoNotifier(dio);
});

class TodoNotifier extends StateNotifier<TodoState> {
  final Dio dio;

  TodoNotifier(this.dio) : super(const TodoState.initial());

  static const int limit = 10;

void addTodo(String title) {
  state = state.map(
    initial: (s) => s,
    loading: (s) => s,
    error: (s) => s,
    loaded: (s) {
      final newTodo = Todo(
        id: DateTime.now().millisecondsSinceEpoch,
        title: title,
        completed: false,
      );

      final updatedAll = [newTodo, ...s.allTodos];

      return s.copyWith(
        allTodos: updatedAll,
        todos: _applySearch(updatedAll, s.searchQuery),
      );
    },
  );
}

void toggleTodo(int id) {
  state = state.map(
    initial: (s) => s,
    loading: (s) => s,
    error: (s) => s,
    loaded: (s) {
      final updatedAll = s.allTodos.map((todo) {
        if (todo.id == id) {
          return todo.copyWith(
            completed: !todo.completed,
          );
        }
        return todo;
      }).toList();

      return s.copyWith(
        allTodos: updatedAll,
        todos: _applySearch(updatedAll, s.searchQuery),
      );
    },
  );
}




void deleteTodo(int id) {
  state = state.map(
    initial: (s) => s,
    loading: (s) => s,
    error: (s) => s,
    loaded: (s) {
      final updatedAll =
          s.allTodos.where((todo) => todo.id != id).toList();

      return s.copyWith(
        allTodos: updatedAll,
        todos: _applySearch(updatedAll, s.searchQuery),
      );
    },
  );
}
  // 🟢 تحميل أول مرة
  Future<void> fetchTodos() async {
    try {
      state = const TodoState.loading();

      final response = await dio.get(
        '/todos',
        queryParameters: {'_page': 1, '_limit': limit},
      );

      final todos = (response.data as List)
          .map((e) => Todo.fromJson(e))
          .toList();

      state = TodoState.loaded(
        todos: todos,
        allTodos: todos,
        hasMore: true,
        page: 1,
      );
    } catch (e) {
      state = TodoState.error(e.toString());
    }
  }

  // 🔍 Search function
  void search(String query) {
    state = state.map(
      initial: (s) => s,
      loading: (s) => s,
      error: (s) => s,
      loaded: (s) {
        final filtered = _applySearch(s.allTodos, query);

        return s.copyWith(todos: filtered, searchQuery: query);
      },
    );
  }

  // 🔧 Helper function
  List<Todo> _applySearch(List<Todo> todos, String query) {
    if (query.isEmpty) return todos;

   final lowerQuery = query.toLowerCase();

return todos.where((todo) {
  return todo.title.toLowerCase().contains(lowerQuery);
}).toList();
  }

  // 🔥 Pagination (تحميل المزيد)
  Future<void> loadMore() async {
    state = await state.map(
      initial: (s) async => s,
      loading: (s) async => s,
      error: (s) async => s,
      loaded: (s) async {
        if (s.isLoadingMore || !s.hasMore) return s;

        final nextPage = s.page + 1;

        try {
          final response = await dio.get(
            '/todos',
            queryParameters: {'_page': nextPage, '_limit': limit},
          );

          final newTodos = (response.data as List)
              .map((e) => Todo.fromJson(e))
              .toList();

          return s.copyWith(
            allTodos: [...s.allTodos, ...newTodos],
            todos: [...s.todos, ...newTodos],
            page: nextPage,
            isLoadingMore: false,
            hasMore: newTodos.isNotEmpty,
          );
        } catch (e) {
          return s.copyWith(isLoadingMore: false);
        }
      },
    );
  }

  // 🔄 Refresh
  Future<void> refresh() async {
    await fetchTodos();
  }
}
