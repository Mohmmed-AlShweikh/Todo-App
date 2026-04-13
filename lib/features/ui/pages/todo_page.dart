import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifier/todo_notifier.dart';
import '../notifier/todo_state.dart';

class TodoPage extends ConsumerStatefulWidget {
  const TodoPage({super.key});

  @override
  ConsumerState<TodoPage> createState() => _TodoPageState();
}

class _TodoPageState extends ConsumerState<TodoPage> {
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    // أول تحميل
    Future.microtask(() {
      ref.read(todoProvider.notifier).fetchTodos();
    });

    // Pagination
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200) {
        ref.read(todoProvider.notifier).loadMore();
      }
    });
  }

  void _showAddDialog(BuildContext context) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Todo'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'Enter todo...'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  ref
                      .read(todoProvider.notifier)
                      .addTodo(controller.text.trim());
                }
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(todoProvider);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
  title: const Text(
    'Todo App',
    style: TextStyle(fontWeight: FontWeight.bold),
  ),
  centerTitle: true,
  elevation: 0,
),
      body: state.when(
        initial: () => const Center(child: Text('Start')),

        loading: () => const Center(child: CircularProgressIndicator()),

        error: (msg) => Center(child: Text(msg)),

        loaded: (todos, allTodos, hasMore, page, isLoadingMore, searchQuery) {
          return Column(
            children: [
              // 🔍 SEARCH
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search todos...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (value) {
                    if (_debounce?.isActive ?? false) {
                      _debounce!.cancel();
                    }

                    _debounce = Timer(const Duration(milliseconds: 400), () {
                      ref.read(todoProvider.notifier).search(value);
                    });
                  },
                ),
              ),

              // 📋 LIST
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(todoProvider.notifier).refresh();
                  },
                  child: todos.isEmpty
                      ? const Center(child: Text('No results found'))
                      : ListView.builder(
                          controller: _scrollController,
                          itemCount: todos.length + (isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            // 🔄 Loader تحت
                            if (index >= todos.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final todo = todos[index];

                            return Card(
                              elevation: 3,
                              shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  ),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: ListTile(
                                title: Text(
  todo.title,
  style: TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    decoration: todo.completed
        ? TextDecoration.lineThrough
        : null,
    color: todo.completed ? Colors.grey : Colors.black,
  ),
),
                                leading: IconButton(
                                  icon: Icon(
                                    todo.completed
                                        ? Icons.check_circle
                                        : Icons.radio_button_unchecked,
                                    color: todo.completed
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(todoProvider.notifier)
                                        .toggleTodo(todo.id);
                                  },
                                ),
                                trailing: IconButton(
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  onPressed: () {
                                    ref
                                        .read(todoProvider.notifier)
                                        .deleteTodo(todo.id);

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Todo deleted'),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, size: 28),
        onPressed: () => _showAddDialog(context),
      ),
    );
  }
}
