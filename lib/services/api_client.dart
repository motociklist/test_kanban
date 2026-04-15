import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/task_item.dart';

class ApiClient {
  static const String _token = '5c3964b8e3ee4755f2cc0febb851e2f8';
  static const String _baseUrl = 'https://api.dev.kpi-drive.ru/_api/indicators';
  static const String _periodStart = '2026-04-01';
  static const String _periodEnd = '2026-04-30';
  static const String _periodKey = 'month';
  static const String _legacySavePeriodStart = '2025-09-01';
  static const String _legacySavePeriodEnd = '2025-09-30';
  static const String _authUserId = '40';
  static const String _proxyPrefix = String.fromEnvironment(
    'API_PROXY_PREFIX',
    defaultValue: '',
  );

  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  Uri _buildUri(String endpoint) {
    final direct = '$_baseUrl/$endpoint';
    if (_proxyPrefix.isEmpty) {
      return Uri.parse(direct);
    }
    return Uri.parse('$_proxyPrefix${Uri.encodeComponent(direct)}');
  }

  Future<List<TaskItem>> fetchTasks() async {
    final request = http.MultipartRequest('POST', _buildUri('get_mo_indicators'))
      ..headers['Authorization'] = 'Bearer $_token'
      ..fields['period_start'] = _periodStart
      ..fields['period_end'] = _periodEnd
      ..fields['period_key'] = _periodKey
      ..fields['requested_mo_id'] = '42'
      ..fields['behaviour_key'] = 'task,kpi_task'
      ..fields['with_result'] = 'false'
      ..fields['response_fields'] = 'name,indicator_to_mo_id,parent_id,order'
      ..fields['auth_user_id'] = _authUserId;

    final response = await _client.send(request);
    final payload = await response.stream.bytesToString();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Сервер вернул код ${response.statusCode}');
    }

    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Некорректный формат ответа сервера');
    }

    final status = (decoded['STATUS'] ?? decoded['status'])
        ?.toString()
        .toUpperCase();
    if (status == 'ERROR') {
      final message =
          decoded['message'] ??
          decoded['error'] ??
          decoded['MESSAGES']?['error'] ??
          'Ошибка API при загрузке';
      throw Exception(message.toString());
    }

    final rows = decoded['DATA'] is Map<String, dynamic>
        ? (decoded['DATA'] as Map<String, dynamic>)['rows']
        : null;
    final fallbackData = decoded['data'];
    final listRaw = rows ?? fallbackData;

    if (listRaw is! List) {
      throw Exception('Ответ API не содержит список задач (rows)');
    }

    return listRaw
        .whereType<Map>()
        .map((raw) => TaskItem.fromJson(raw.cast<String, dynamic>()))
        .toList();
  }

  Future<void> saveTaskPlacement({
    required TaskItem movedTask,
    required int previousParentId,
    required int previousOrder,
  }) async {
    final parentChanged = movedTask.parentId != previousParentId;
    final orderChanged = movedTask.order != previousOrder;

    if (!parentChanged && !orderChanged) {
      return;
    }

    final fieldName = parentChanged ? 'parent_id' : 'order';
    final fieldValue = parentChanged
        ? movedTask.parentId.toString()
        : movedTask.order.toString();

    await _saveField(
      indicatorToMoId: movedTask.indicatorToMoId,
      fieldName: fieldName,
      fieldValue: fieldValue,
    );
  }

  Future<void> _saveField({
    required int indicatorToMoId,
    required String fieldName,
    required String fieldValue,
  }) async {
    final periodVariants = <(String, String)>[
      (_periodStart, _periodEnd),
      (_legacySavePeriodStart, _legacySavePeriodEnd),
    ];

    String lastError = 'Не удалось сохранить поле';
    for (final (periodStart, periodEnd) in periodVariants) {
      final request =
          http.MultipartRequest(
              'POST',
              _buildUri('save_indicator_instance_field'),
            )
            ..headers['Authorization'] = 'Bearer $_token'
            ..fields['period_start'] = periodStart
            ..fields['period_end'] = periodEnd
            ..fields['period_key'] = _periodKey
            ..fields['indicator_to_mo_id'] = indicatorToMoId.toString()
            ..fields['field_name'] = fieldName
            ..fields['field_value'] = fieldValue
            ..fields['auth_user_id'] = _authUserId;

      final response = await _client.send(request);
      final body = await response.stream.bytesToString();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        lastError =
            'Сохранение $fieldName=$fieldValue для #$indicatorToMoId не удалось '
            '(HTTP ${response.statusCode}, period: $periodStart..$periodEnd)';
        continue;
      }

      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final status = (decoded['STATUS'] ?? decoded['status'])
            ?.toString()
            .toUpperCase();
        if (status == 'ERROR') {
          final message =
              decoded['message'] ??
              decoded['error'] ??
              decoded['MESSAGES']?['error'] ??
              'Сервер отклонил сохранение';
          lastError = message.toString();
          continue;
        }
      }
      return;
    }
    throw Exception(lastError);
  }
}
