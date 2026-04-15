import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/board_column_data.dart';
import '../models/task_item.dart';
import '../services/api_client.dart';
import '../widgets/kanban_column.dart';
import '../widgets/layout_widgets.dart';
import '../widgets/states.dart';
import 'task_details_page.dart';

class KanbanPage extends StatefulWidget {
  const KanbanPage({super.key});

  @override
  State<KanbanPage> createState() => _KanbanPageState();
}

class _KanbanPageState extends State<KanbanPage> {
  final ApiClient _apiClient = ApiClient();
  final ScrollController _boardScrollController = ScrollController();
  final Set<int> _customFolderIds = <int>{};
  final Map<int, Color> _folderColors = <int, Color>{};
  final Map<int, String> _folderNames = <int, String>{};
  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  bool _apiBlockedByBrowser = false;
  List<TaskItem> _tasks = [];
  String? _savingTaskId;
  int _localTaskSeed = 500000;
  List<int> _folderOrder = <int>[];

  static const String _prefsFolderIds = 'kanban.custom_folder_ids';
  static const String _prefsFolderColors = 'kanban.folder_colors';
  static const String _prefsFolderNames = 'kanban.folder_names';
  static const String _prefsFolderOrder = 'kanban.folder_order';
  static const String _prefsLocalTasks = 'kanban.local_tasks';

  static const List<Color> _availableColumnColors = <Color>[
    Color(0xFF355070),
    Color(0xFF6D597A),
    Color(0xFF283618),
    Color(0xFF8A5A44),
    Color(0xFF3A5A40),
    Color(0xFF4A4E69),
    Color(0xFF7F5539),
  ];

  static const List<String> _defaultStatusNames = <String>[
    'В работе',
    'На подтверждении',
    'В обработке',
    'Принято',
    'Выполнено',
    'Отклонено',
    'Новая задача',
    'Отложено',
  ];

  @override
  void initState() {
    super.initState();
    _initializeBoard();
  }

  @override
  void dispose() {
    _boardScrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeBoard() async {
    await _restoreLocalSettings();
    await _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _apiBlockedByBrowser = false;
    });
    try {
      final tasks = await _apiClient.fetchTasks();
      final localTasks = _restoreLocalTasksFromMemory();
      tasks.addAll(localTasks);
      tasks.sort((a, b) {
        if (a.parentId != b.parentId) {
          return a.parentId.compareTo(b.parentId);
        }
        return a.order.compareTo(b.order);
      });
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = tasks;
        _ensureFolderMeta();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      final rawError = e.toString();
      setState(() {
        _error = rawError;
        _apiBlockedByBrowser = rawError.contains('Failed to fetch');
        _isLoading = false;
      });
    }
  }

  void _openDemoBoard() {
    final demoTasks = <TaskItem>[
      TaskItem(indicatorToMoId: 1001, parentId: 10, name: 'Согласовать KPI на месяц', order: 1),
      TaskItem(indicatorToMoId: 1002, parentId: 10, name: 'Собрать данные отдела продаж', order: 2),
      TaskItem(indicatorToMoId: 1003, parentId: 20, name: 'Проверить корректность формул', order: 1),
      TaskItem(indicatorToMoId: 1004, parentId: 30, name: 'Подготовить отчет руководителю', order: 1),
    ];
    setState(() {
      _tasks = demoTasks;
      _ensureFolderMeta();
      _error = null;
      _apiBlockedByBrowser = false;
      _isLoading = false;
    });
  }

  String _columnKeyForTask(TaskItem task) => 'parent:${task.parentId}';

  List<BoardColumnData> _buildBoardColumns() {
    final map = <int, List<TaskItem>>{};
    for (final task in _tasks) {
      map.putIfAbsent(task.parentId, () => []).add(task);
    }
    for (final folderId in _customFolderIds) {
      map.putIfAbsent(folderId, () => <TaskItem>[]);
    }

    final columns = <BoardColumnData>[];
    for (final entry in map.entries) {
      final tasks = entry.value..sort((a, b) => a.order.compareTo(b.order));
      final folderId = entry.key;
      columns.add(
        BoardColumnData(
          folderId: folderId,
          title: _folderNames[folderId] ?? 'Папка $folderId',
          subtitle: 'Статус',
          colorValue: _colorForFolder(folderId).toARGB32(),
          tasks: tasks,
        ),
      );
    }

    columns.sort(_compareColumnsByConfiguredOrder);
    return columns;
  }

  Future<void> _moveTask({
    required TaskItem draggedTask,
    required BoardColumnData targetColumn,
    required int targetIndex,
  }) async {
    if (_isSaving) {
      return;
    }
    final currentIndex = _tasks.indexWhere(
      (item) => item.indicatorToMoId == draggedTask.indicatorToMoId,
    );
    if (currentIndex < 0) {
      return;
    }

    final snapshot = _tasks.map((task) => task.copy()).toList();
    final sourceColumnKey = _columnKeyForTask(draggedTask);
    final targetParentId = targetColumn.folderId;
    final targetColumnKey = 'parent:$targetParentId';

    final columnsMap = <String, List<TaskItem>>{};
    for (final task in _tasks.map((task) => task.copy())) {
      final key = _columnKeyForTask(task);
      columnsMap.putIfAbsent(key, () => []).add(task);
    }
    for (final list in columnsMap.values) {
      list.sort((a, b) => a.order.compareTo(b.order));
    }

    final sourceList = columnsMap[sourceColumnKey];
    if (sourceList == null) {
      return;
    }
    final sourceIndex = sourceList.indexWhere(
      (task) => task.indicatorToMoId == draggedTask.indicatorToMoId,
    );
    if (sourceIndex < 0) {
      return;
    }

    final moving = sourceList.removeAt(sourceIndex);
    moving.parentId = targetParentId;
    final targetList = columnsMap.putIfAbsent(targetColumnKey, () => <TaskItem>[]);

    var insertIndex = targetIndex;
    if (sourceColumnKey == targetColumnKey && sourceIndex < insertIndex) {
      insertIndex -= 1;
    }
    insertIndex = insertIndex.clamp(0, targetList.length);
    targetList.insert(insertIndex, moving);

    _recalculateOrderForList(sourceList);
    if (!identical(sourceList, targetList)) {
      _recalculateOrderForList(targetList);
    }

    final sortedColumnKeys = columnsMap.keys.toList()
      ..sort((a, b) {
        final aId = int.tryParse(a.substring('parent:'.length)) ?? 0;
        final bId = int.tryParse(b.substring('parent:'.length)) ?? 0;
        return aId.compareTo(bId);
      });
    final updated = <TaskItem>[];
    for (final key in sortedColumnKeys) {
      updated.addAll(columnsMap[key]!);
    }
    _ensureFolderMetaForTasks(updated);
    _persistLocalSettings();

    setState(() {
      _tasks = updated;
      _isSaving = true;
      _savingTaskId = moving.indicatorToMoId.toString();
    });

    try {
      if (!moving.isLocalOnly) {
        await _apiClient.saveTaskPlacement(
          movedTask: moving,
          previousParentId: draggedTask.parentId,
          previousOrder: draggedTask.order,
        );
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _isSaving = false;
        _savingTaskId = null;
      });
      _persistLocalSettings();
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _tasks = snapshot;
        _isSaving = false;
        _savingTaskId = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить изменения: $e')),
      );
    }
  }

  void _recalculateOrderForList(List<TaskItem> tasks) {
    for (var i = 0; i < tasks.length; i++) {
      tasks[i].order = i + 1;
    }
  }

  void _ensureFolderMeta() {
    _ensureFolderMetaForTasks(_tasks);
  }

  void _ensureFolderMetaForTasks(List<TaskItem> updatedTasks) {
    final ids = _allFolderIds(tasks: updatedTasks);
    for (final id in ids) {
      _folderColors[id] ??= _availableColumnColors[id % _availableColumnColors.length];
    }
    final order = _folderOrder.where(ids.contains).toList();
    final missing = ids.where((id) => !order.contains(id)).toList()..sort();
    _folderOrder = [...order, ...missing];

    for (final id in ids) {
      final current = _folderNames[id];
      if (current == null || current.trim().isEmpty || current.startsWith('Папка ')) {
        _folderNames[id] = _statusNameForFolder(id);
      }
    }
  }

  Set<int> _allFolderIds({required List<TaskItem> tasks}) {
    return {
      ..._customFolderIds,
      ...tasks.map((task) => task.parentId),
    };
  }

  List<int> _orderedFolderIds({required List<TaskItem> tasks}) {
    final all = _allFolderIds(tasks: tasks);
    final ordered = _folderOrder.where(all.contains).toList();
    final missing = all.where((id) => !ordered.contains(id)).toList()..sort();
    return [...ordered, ...missing];
  }

  Color _colorForFolder(int folderId) {
    return _folderColors[folderId] ??
        _availableColumnColors[folderId % _availableColumnColors.length];
  }

  String _statusNameForFolder(int folderId) {
    final index = _folderOrder.indexOf(folderId);
    final safeIndex = index < 0 ? 0 : index;
    if (safeIndex < _defaultStatusNames.length) {
      return _defaultStatusNames[safeIndex];
    }
    return 'Статус ${safeIndex + 1}';
  }

  Future<void> _openFolderSettings() async {
    _ensureFolderMeta();
    final newFolderNameController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final folderIds = _orderedFolderIds(tasks: _tasks);
            return AlertDialog(
              backgroundColor: const Color(0xFF171F33),
              title: const Text(
                'Настройки колонок',
                style: TextStyle(color: Color(0xFFDAE2FD)),
              ),
              content: SizedBox(
                width: 480,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: newFolderNameController,
                        style: const TextStyle(color: Color(0xFFDAE2FD)),
                        decoration: const InputDecoration(
                          labelText: 'Название новой папки',
                          labelStyle: TextStyle(color: Color(0xFF8C919D)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: () {
                          final next = (folderIds.isEmpty ? 1 : folderIds.last + 1);
                          final customName = newFolderNameController.text.trim();
                          setState(() {
                            _customFolderIds.add(next);
                            _folderColors[next] = _availableColumnColors[
                                next % _availableColumnColors.length];
                            _folderOrder.add(next);
                            _folderNames[next] = customName.isEmpty
                                ? _statusNameForFolder(next)
                                : customName;
                          });
                          _persistLocalSettings();
                          newFolderNameController.clear();
                          setModalState(() {});
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Добавить новую папку'),
                      ),
                      const SizedBox(height: 14),
                      for (final id in folderIds)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFF2D3449)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _folderNames[id] ?? 'Папка $id',
                                  style: const TextStyle(color: Color(0xFFDAE2FD)),
                                ),
                              ),
                              Wrap(
                                spacing: 6,
                                children: _availableColumnColors.map((color) {
                                  final active = _colorForFolder(id).toARGB32() ==
                                      color.toARGB32();
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _folderColors[id] = color;
                                      });
                                      _persistLocalSettings();
                                      setModalState(() {});
                                    },
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: color,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(
                                          color: active
                                              ? Colors.white
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Закрыть'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openAddTaskDialog() async {
    _ensureFolderMeta();
    final titleController = TextEditingController();
    final folderIds = _orderedFolderIds(tasks: _tasks);
    int selectedFolderId = folderIds.isNotEmpty ? folderIds.first : 1;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF171F33),
              title: const Text(
                'Добавить задачу',
                style: TextStyle(color: Color(0xFFDAE2FD)),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    style: const TextStyle(color: Color(0xFFDAE2FD)),
                    decoration: const InputDecoration(
                      labelText: 'Название задачи',
                      labelStyle: TextStyle(color: Color(0xFF8C919D)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      alignment: Alignment.centerLeft,
                      foregroundColor: const Color(0xFFDAE2FD),
                      side: const BorderSide(color: Color(0xFF2D3449)),
                    ),
                    onPressed: () async {
                      final chosen = await showDialog<int>(
                        context: context,
                        builder: (context) {
                          return AlertDialog(
                            backgroundColor: const Color(0xFF171F33),
                            title: const Text(
                              'Выберите папку',
                              style: TextStyle(color: Color(0xFFDAE2FD)),
                            ),
                            content: SizedBox(
                              width: 420,
                              height: 360,
                              child: Scrollbar(
                                thumbVisibility: true,
                                trackVisibility: true,
                                child: ListView.separated(
                                  itemCount: folderIds.length,
                                  separatorBuilder: (_, __) =>
                                      const Divider(height: 1, color: Color(0x332D3449)),
                                  itemBuilder: (context, index) {
                                    final id = folderIds[index];
                                    return ListTile(
                                      title: Text(
                                        _folderNames[id] ?? 'Папка $id',
                                        style: const TextStyle(color: Color(0xFFDAE2FD)),
                                      ),
                                      subtitle: Text(
                                        'PID: $id',
                                        style: const TextStyle(color: Color(0xFF8C919D)),
                                      ),
                                      trailing: selectedFolderId == id
                                          ? const Icon(
                                              Icons.check_circle,
                                              color: Color(0xFF75D1FF),
                                            )
                                          : null,
                                      onTap: () => Navigator.of(context).pop(id),
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
                        },
                      );
                      if (chosen == null) {
                        return;
                      }
                      setModalState(() {
                        selectedFolderId = chosen;
                      });
                    },
                    icon: const Icon(Icons.folder_open_rounded),
                    label: Text(_folderNames[selectedFolderId] ?? 'Папка $selectedFolderId'),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Отмена'),
                ),
                FilledButton(
                  onPressed: () {
                    final title = titleController.text.trim();
                    if (title.isEmpty) {
                      return;
                    }
                    final order = _tasks
                            .where((task) => task.parentId == selectedFolderId)
                            .fold<int>(0, (max, task) => task.order > max ? task.order : max) +
                        1;
                    setState(() {
                      _tasks.add(
                        TaskItem(
                          indicatorToMoId: ++_localTaskSeed,
                          parentId: selectedFolderId,
                          name: title,
                          order: order,
                          isLocalOnly: true,
                        ),
                      );
                      _ensureFolderMeta();
                    });
                    _persistLocalSettings();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Добавить'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openTaskDetails(TaskItem task) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailsPage(task: task),
      ),
    );
  }

  int _compareColumnsByConfiguredOrder(BoardColumnData a, BoardColumnData b) {
    final aIndex = _folderOrder.indexOf(a.folderId);
    final bIndex = _folderOrder.indexOf(b.folderId);
    if (aIndex >= 0 && bIndex >= 0) {
      return aIndex.compareTo(bIndex);
    }
    if (aIndex >= 0) {
      return -1;
    }
    if (bIndex >= 0) {
      return 1;
    }
    return a.folderId.compareTo(b.folderId);
  }

  Future<void> _restoreLocalSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final customIds = prefs.getStringList(_prefsFolderIds) ?? <String>[];
    _customFolderIds
      ..clear()
      ..addAll(customIds.map((e) => int.tryParse(e)).whereType<int>());

    final colorsRaw = prefs.getString(_prefsFolderColors);
    if (colorsRaw != null && colorsRaw.isNotEmpty) {
      final decoded = jsonDecode(colorsRaw);
      if (decoded is Map<String, dynamic>) {
        _folderColors.clear();
        decoded.forEach((key, value) {
          final id = int.tryParse(key);
          final colorValue = int.tryParse(value.toString());
          if (id != null && colorValue != null) {
            _folderColors[id] = Color(colorValue);
          }
        });
      }
    }

    final namesRaw = prefs.getString(_prefsFolderNames);
    if (namesRaw != null && namesRaw.isNotEmpty) {
      final decoded = jsonDecode(namesRaw);
      if (decoded is Map<String, dynamic>) {
        _folderNames.clear();
        decoded.forEach((key, value) {
          final id = int.tryParse(key);
          if (id != null) {
            _folderNames[id] = value.toString();
          }
        });
      }
    }

    final orderRaw = prefs.getStringList(_prefsFolderOrder) ?? <String>[];
    _folderOrder = orderRaw
        .map((e) => int.tryParse(e))
        .whereType<int>()
        .toList();

    final localTasksRaw = prefs.getString(_prefsLocalTasks);
    if (localTasksRaw != null && localTasksRaw.isNotEmpty) {
      final decoded = jsonDecode(localTasksRaw);
      if (decoded is List) {
        _restoredLocalTasks = decoded
            .whereType<Map>()
            .map(
              (raw) => TaskItem(
                indicatorToMoId: int.tryParse(
                      raw['indicator_to_mo_id']?.toString() ?? '',
                    ) ??
                    0,
                parentId:
                    int.tryParse(raw['parent_id']?.toString() ?? '') ?? 0,
                name: (raw['name'] ?? '').toString(),
                order: int.tryParse(raw['order']?.toString() ?? '') ?? 0,
                isLocalOnly: true,
              ),
            )
            .toList();
      }
    }
    if (_restoredLocalTasks.isNotEmpty) {
      _localTaskSeed = _restoredLocalTasks
          .map((e) => e.indicatorToMoId)
          .fold<int>(_localTaskSeed, (max, id) => id > max ? id : max);
    }
  }

  List<TaskItem> _restoreLocalTasksFromMemory() {
    return _restoredLocalTasks;
  }

  List<TaskItem> _restoredLocalTasks = <TaskItem>[];

  Future<void> _persistLocalSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefsFolderIds,
      _customFolderIds.map((e) => e.toString()).toList(),
    );
    await prefs.setString(
      _prefsFolderColors,
      jsonEncode({
        for (final entry in _folderColors.entries) entry.key.toString(): entry.value.toARGB32(),
      }),
    );
    await prefs.setString(
      _prefsFolderNames,
      jsonEncode({
        for (final entry in _folderNames.entries) entry.key.toString(): entry.value,
      }),
    );
    await prefs.setStringList(
      _prefsFolderOrder,
      _folderOrder.map((e) => e.toString()).toList(),
    );
    final localTasks = _tasks.where((task) => task.isLocalOnly).toList();
    _restoredLocalTasks = localTasks.map((e) => e.copy()).toList();
    await prefs.setString(
      _prefsLocalTasks,
      jsonEncode(
        localTasks
            .map(
              (task) => {
                'indicator_to_mo_id': task.indicatorToMoId,
                'parent_id': task.parentId,
                'name': task.name,
                'order': task.order,
              },
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final columns = _buildBoardColumns();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1326), Color(0xFF101A35)],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showSidebar = constraints.maxWidth > 920;
            return Row(
              children: [
                if (showSidebar)
                  SidebarShell(
                    onOpenSettings: _openFolderSettings,
                    onAddTask: _openAddTaskDialog,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      TopShell(onRefresh: _isLoading ? null : _loadTasks),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
                          child: _isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFADC6FF),
                                  ),
                                )
                              : _error != null
                              ? ErrorStateView(
                                  message: _error!,
                                  onRetry: _loadTasks,
                                  onOpenDemo: _openDemoBoard,
                                  isApiBlockedByBrowser:
                                      _apiBlockedByBrowser && kIsWeb,
                                )
                              : columns.isEmpty
                              ? const EmptyStateView()
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const BoardHeader(),
                                    const SizedBox(height: 14),
                                    if (_isSaving)
                                      Container(
                                        width: double.infinity,
                                        margin: const EdgeInsets.only(bottom: 12),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF171F33),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(
                                            color: const Color(0xFF2D3449),
                                          ),
                                        ),
                                        child: const Row(
                                          children: [
                                            SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF75D1FF),
                                              ),
                                            ),
                                            SizedBox(width: 10),
                                            Text(
                                              'Сохраняем изменения...',
                                              style: TextStyle(
                                                color: Color(0xFFDAE2FD),
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    Expanded(
                                      child: ScrollbarTheme(
                                        data: ScrollbarThemeData(
                                          thumbColor: WidgetStateProperty.all(
                                            const Color(0xFF75D1FF),
                                          ),
                                          trackColor: WidgetStateProperty.all(
                                            const Color(0xFF243252),
                                          ),
                                          trackBorderColor:
                                              WidgetStateProperty.all(
                                            const Color(0x00000000),
                                          ),
                                          radius: const Radius.circular(999),
                                          thickness: WidgetStateProperty.all(12),
                                        ),
                                        child: Scrollbar(
                                          controller: _boardScrollController,
                                          thumbVisibility: true,
                                          trackVisibility: true,
                                          child: ListView.separated(
                                            controller: _boardScrollController,
                                            scrollDirection: Axis.horizontal,
                                            itemCount: columns.length,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: 14),
                                            itemBuilder: (context, index) {
                                              final column = columns[index];
                                              final tasks = column.tasks;
                                              return KanbanColumn(
                                                title: column.title,
                                                subtitle: column.subtitle,
                                                tasks: tasks,
                                                columnColor:
                                                    Color(column.colorValue),
                                                isSaving: _isSaving,
                                                savingTaskId: _savingTaskId,
                                                onTaskTap: _openTaskDetails,
                                                onDropOnCard:
                                                    (task, insertIndex) =>
                                                        _moveTask(
                                                  draggedTask: task,
                                                  targetColumn: column,
                                                  targetIndex: insertIndex,
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
