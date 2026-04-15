import 'task_item.dart';

class BoardColumnData {
  const BoardColumnData({
    required this.folderId,
    required this.title,
    required this.subtitle,
    required this.colorValue,
    required this.tasks,
  });

  final int folderId;
  final String title;
  final String subtitle;
  final int colorValue;
  final List<TaskItem> tasks;
}
