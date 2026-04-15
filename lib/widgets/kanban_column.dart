import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/task_item.dart';
import 'task_card.dart';

class KanbanColumn extends StatefulWidget {
  const KanbanColumn({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tasks,
    required this.columnColor,
    required this.isSaving,
    required this.savingTaskId,
    required this.onTaskTap,
    required this.onDropOnCard,
  });

  final String title;
  final String subtitle;
  final List<TaskItem> tasks;
  final Color columnColor;
  final bool isSaving;
  final String? savingTaskId;
  final void Function(TaskItem task) onTaskTap;
  final void Function(TaskItem draggedTask, int insertIndex) onDropOnCard;

  @override
  State<KanbanColumn> createState() => _KanbanColumnState();
}

class _KanbanColumnState extends State<KanbanColumn> {
  final ScrollController _columnScrollController = ScrollController();
  int? _activeInsertIndex;

  @override
  void dispose() {
    _columnScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.columnColor;
    return Container(
      width: 320,
      decoration: BoxDecoration(
        color: widget.columnColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x223A4461)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: Color(0xFF0B1326),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5FF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.tasks.length.toString(),
                        style: const TextStyle(
                          color: Color(0xFF0B1326),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.more_horiz, color: Color(0xFFEAF1FF), size: 18),
              ],
            ),
          ),
          Expanded(
            child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: _activeInsertIndex != null
                        ? const Color(0x2217233F)
                        : Colors.transparent,
                    border: _activeInsertIndex != null
                        ? Border.all(color: const Color(0x664A86F7))
                        : null,
                  ),
                  child: widget.tasks.isEmpty
                      ? DragTarget<TaskItem>(
                      onWillAcceptWithDetails: (details) => !widget.isSaving,
                      onAcceptWithDetails: (details) {
                        widget.onDropOnCard(details.data, 0);
                      },
                      builder: (context, candidate, rejected) {
                        final active = candidate.isNotEmpty;
                        return Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: active
                                ? const Color(0xFF17233F)
                                : Colors.transparent,
                            border: active
                                ? Border.all(
                                    color: const Color(0xFF4A86F7),
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: const Center(
                            child: Text(
                              'Перетащите задачу сюда',
                              style: TextStyle(
                                color: Color(0xFF7F8AAA),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : ScrollbarTheme(
                      data: ScrollbarThemeData(
                        thumbColor: WidgetStateProperty.all(
                          const Color(0xFFADC6FF),
                        ),
                        trackColor: WidgetStateProperty.all(
                          const Color(0xFF1E2A47),
                        ),
                        trackBorderColor: WidgetStateProperty.all(
                          const Color(0x00000000),
                        ),
                        radius: const Radius.circular(999),
                        thickness: WidgetStateProperty.all(10),
                      ),
                      child: Scrollbar(
                        controller: _columnScrollController,
                        thumbVisibility: true,
                        trackVisibility: true,
                        child: ListView.builder(
                          controller: _columnScrollController,
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
                          // Even indexes are drop-slots, odd indexes are cards.
                          itemCount: widget.tasks.length * 2 + 1,
                          itemBuilder: (context, index) {
                            if (index.isEven) {
                              return _buildInsertSlot(
                                insertIndex: index ~/ 2,
                              );
                            }
                            final cardIndex = (index - 1) ~/ 2;
                            final task = widget.tasks[cardIndex];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: _buildCardDropZone(
                                task: task,
                                cardIndex: cardIndex,
                                accent: accent,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsertSlot({required int insertIndex}) {
    return DragTarget<TaskItem>(
      onWillAcceptWithDetails: (details) {
        if (widget.isSaving) {
          return false;
        }
        if (_activeInsertIndex != insertIndex) {
          setState(() {
            _activeInsertIndex = insertIndex;
          });
        }
        return true;
      },
      onLeave: (_) {
        if (_activeInsertIndex == insertIndex) {
          setState(() {
            _activeInsertIndex = null;
          });
        }
      },
      onAcceptWithDetails: (details) {
        if (_activeInsertIndex != null) {
          setState(() {
            _activeInsertIndex = null;
          });
        }
        widget.onDropOnCard(details.data, insertIndex);
      },
      builder: (context, candidate, rejected) {
        final isActive =
            candidate.isNotEmpty || _activeInsertIndex == insertIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: isActive ? 20 : 12,
          margin: const EdgeInsets.symmetric(vertical: 2),
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0x664A86F7)
                : const Color(0x33243252),
            borderRadius: BorderRadius.circular(999),
            border: isActive
                ? Border.all(color: const Color(0xFF4A86F7), width: 1.5)
                : null,
          ),
        );
      },
    );
  }

  Widget _buildDraggableCard(TaskItem task, Color accent) {
    if (kIsWeb) {
      return Draggable<TaskItem>(
        data: task,
        maxSimultaneousDrags: widget.isSaving ? 0 : 1,
        feedback: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: TaskCard(
              task: task,
              isSaving: false,
              isDragging: true,
              accent: accent,
              onTap: () => widget.onTaskTap(task),
            ),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.35,
          child: TaskCard(
            task: task,
            isSaving: widget.savingTaskId == task.indicatorToMoId.toString(),
            isDragging: false,
            accent: accent,
            onTap: () => widget.onTaskTap(task),
          ),
        ),
        child: TaskCard(
          task: task,
          isSaving: widget.savingTaskId == task.indicatorToMoId.toString(),
          isDragging: false,
          accent: accent,
          onTap: () => widget.onTaskTap(task),
        ),
      );
    }

    return LongPressDraggable<TaskItem>(
      data: task,
      maxSimultaneousDrags: widget.isSaving ? 0 : 1,
      feedback: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: TaskCard(
            task: task,
            isSaving: false,
            isDragging: true,
            accent: accent,
            onTap: () => widget.onTaskTap(task),
          ),
        ),
      ),
      childWhenDragging: Opacity(
        opacity: 0.35,
        child: TaskCard(
          task: task,
          isSaving: widget.savingTaskId == task.indicatorToMoId.toString(),
          isDragging: false,
          accent: accent,
          onTap: () => widget.onTaskTap(task),
        ),
      ),
      child: TaskCard(
        task: task,
        isSaving: widget.savingTaskId == task.indicatorToMoId.toString(),
        isDragging: false,
        accent: accent,
        onTap: () => widget.onTaskTap(task),
      ),
    );
  }

  Widget _buildCardDropZone({
    required TaskItem task,
    required int cardIndex,
    required Color accent,
  }) {
    return DragTarget<TaskItem>(
      onWillAcceptWithDetails: (details) {
        if (widget.isSaving) {
          return false;
        }
        final insertIndex = _insertIndexForCardByPointer(
          context: context,
          cardIndex: cardIndex,
          globalOffset: details.offset,
        );
        if (_activeInsertIndex != insertIndex) {
          setState(() {
            _activeInsertIndex = insertIndex;
          });
        }
        return true;
      },
      onMove: (details) {
        final insertIndex = _insertIndexForCardByPointer(
          context: context,
          cardIndex: cardIndex,
          globalOffset: details.offset,
        );
        if (_activeInsertIndex != insertIndex) {
          setState(() {
            _activeInsertIndex = insertIndex;
          });
        }
      },
      onLeave: (_) {
        if (_activeInsertIndex != null) {
          setState(() {
            _activeInsertIndex = null;
          });
        }
      },
      onAcceptWithDetails: (details) {
        final insertIndex = _insertIndexForCardByPointer(
          context: context,
          cardIndex: cardIndex,
          globalOffset: details.offset,
        );
        setState(() {
          _activeInsertIndex = null;
        });
        widget.onDropOnCard(details.data, insertIndex);
      },
      builder: (context, candidate, rejected) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: candidate.isNotEmpty
                ? Border.all(color: const Color(0x884A86F7), width: 1.2)
                : null,
          ),
          child: _buildDraggableCard(task, accent),
        );
      },
    );
  }

  int _insertIndexForCardByPointer({
    required BuildContext context,
    required int cardIndex,
    required Offset globalOffset,
  }) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) {
      return cardIndex;
    }
    final local = renderObject.globalToLocal(globalOffset);
    final lowerHalf = local.dy > (renderObject.size.height / 2);
    return lowerHalf ? cardIndex + 1 : cardIndex;
  }
}
