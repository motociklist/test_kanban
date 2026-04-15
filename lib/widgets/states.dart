import 'package:flutter/material.dart';

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onOpenDemo,
    required this.isApiBlockedByBrowser,
  });

  final String message;
  final Future<void> Function() onRetry;
  final VoidCallback onOpenDemo;
  final bool isApiBlockedByBrowser;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 680),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF171F33),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF2D3449)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Color(0xFFFFB4AB)),
            const SizedBox(height: 12),
            const Text(
              'Ошибка загрузки данных',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFFDAE2FD),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFC2C6D4)),
            ),
            if (isApiBlockedByBrowser) ...[
              const SizedBox(height: 12),
              const Text(
                'Похоже, браузер блокирует запрос к API (CORS). '
                'Для боевого запуска откройте приложение не в браузере '
                '(например, Windows/Android) или используйте свой backend proxy. '
                'Для web: --dart-define=API_PROXY_PREFIX=https://your-proxy.example/?',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8C919D)),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
            if (isApiBlockedByBrowser) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: onOpenDemo,
                icon: const Icon(Icons.view_kanban_outlined),
                label: const Text('Открыть демо-доску'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Задачи не найдены по текущему фильтру',
        style: TextStyle(
          color: Color(0xFFC2C6D4),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
