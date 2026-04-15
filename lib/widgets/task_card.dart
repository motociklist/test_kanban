import 'package:flutter/material.dart';

import '../models/task_item.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.isSaving,
    required this.isDragging,
    required this.accent,
    required this.onTap,
  });

  final TaskItem task;
  final bool isSaving;
  final bool isDragging;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeTone = _badgeTone(task.indicatorToMoId);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          margin: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: const Color(0xFF2D3449),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x33424752), width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 16,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeTone.$1,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeTone.$3,
                    style: TextStyle(
                      color: badgeTone.$2,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        task.name,
                        style: const TextStyle(
                          color: Color(0xFFD7DEF7),
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (isSaving)
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Порядок: ${task.order}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF9CA4BE)),
                ),
                const SizedBox(height: 4),
                Text(
                  'ID: ${task.indicatorToMoId}',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF7C86A3)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  (Color, Color, String) _badgeTone(int taskId) {
    if (taskId.isEven) {
      return (
        const Color(0xFFFD591E),
        const Color(0xFF521300),
        'HIGH PRIORITY',
      );
    }
    return (
      const Color(0xFF006789),
      const Color(0xFFADE1FF),
      'RESEARCH',
    );
  }
}
