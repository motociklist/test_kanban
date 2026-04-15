class TaskItem {
  TaskItem({
    required this.indicatorToMoId,
    required this.parentId,
    required this.name,
    required this.order,
    this.isLocalOnly = false,
  });

  final int indicatorToMoId;
  int parentId;
  final String name;
  int order;
  final bool isLocalOnly;

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    return TaskItem(
      indicatorToMoId: _toInt(json['indicator_to_mo_id']),
      parentId: _toInt(json['parent_id']),
      name: (json['name'] ?? '').toString().trim().isEmpty
          ? 'Без названия'
          : json['name'].toString().trim(),
      order: _toInt(json['order']),
      isLocalOnly: false,
    );
  }

  TaskItem copy() {
    return TaskItem(
      indicatorToMoId: indicatorToMoId,
      parentId: parentId,
      name: name,
      order: order,
      isLocalOnly: isLocalOnly,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
