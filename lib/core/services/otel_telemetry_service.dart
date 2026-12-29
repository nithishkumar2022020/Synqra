import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';

class OtelSpanRecord {
  final String traceId;
  final String spanId;
  final String traceparent;
  final String operation;
  final String method;
  final String path;
  final int statusCode;
  final int durationMs;
  final String? providerUsed;
  final String? modelUsed;
  final bool isByok;
  final String? error;
  final DateTime timestamp;

  const OtelSpanRecord({
    required this.traceId,
    required this.spanId,
    required this.traceparent,
    required this.operation,
    required this.method,
    required this.path,
    required this.statusCode,
    required this.durationMs,
    this.providerUsed,
    this.modelUsed,
    this.isByok = false,
    this.error,
    required this.timestamp,
  });

  bool get isOk => statusCode >= 200 && statusCode < 400 && error == null;

  Map<String, dynamic> toOtlpJson() => {
    'traceId': traceId,
    'spanId': spanId,
    'traceparent': traceparent,
    'name': operation,
    'kind': 'SPAN_KIND_CLIENT',
    'startTimeUnixNano':
        ((timestamp.millisecondsSinceEpoch - durationMs) * 1000000).toString(),
    'endTimeUnixNano': (timestamp.millisecondsSinceEpoch * 1000000).toString(),
    'attributes': {
      'http.method': method,
      'http.target': path,
      'http.status_code': statusCode,
      'duration_ms': durationMs,
      if (providerUsed != null) 'gen_ai.system': providerUsed,
      if (modelUsed != null) 'gen_ai.request.model': modelUsed,
      'synqra.byok': isByok,
      if (error != null) 'error.message': error,
    },
  };
}

/// Forever-$0 OpenTelemetry client tracer (W3C Trace Context + local OTLP ring buffer).
/// Consumes zero cloud credits while providing end-to-end distributed trace correlation.
class OtelTelemetryService extends ChangeNotifier {
  static const int maxBufferSize = 80;
  final Random _rng = Random();
  final List<OtelSpanRecord> _spans = [];

  List<OtelSpanRecord> get spans => List.unmodifiable(_spans);

  OtelSpanRecord? get latestSpan => _spans.isEmpty ? null : _spans.first;

  int get averageLatencyMs {
    if (_spans.isEmpty) return 0;
    final total = _spans.fold<int>(0, (acc, item) => acc + item.durationMs);
    return (total / _spans.length).round();
  }

  double get successRate {
    if (_spans.isEmpty) return 1.0;
    final ok = _spans.where((s) => s.isOk).length;
    return ok / _spans.length;
  }

  String _randomHex(int byteCount) {
    final sb = StringBuffer();
    for (var i = 0; i < byteCount; i++) {
      sb.write(_rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    final hex = sb.toString();
    // Ensure non-zero per W3C Trace Context spec
    if (RegExp(r'^0+$').hasMatch(hex)) {
      return '${hex.substring(0, hex.length - 1)}1';
    }
    return hex;
  }

  /// Generates a fresh W3C `traceparent` header (`00-<traceId>-<spanId>-01`).
  ({String traceId, String spanId, String traceparent}) startTrace() {
    final traceId = _randomHex(16); // 32 hex chars
    final spanId = _randomHex(8); // 16 hex chars
    return (
      traceId: traceId,
      spanId: spanId,
      traceparent: '00-$traceId-$spanId-01',
    );
  }

  void recordSpan({
    required String traceId,
    required String spanId,
    required String traceparent,
    required String operation,
    required String method,
    required String path,
    required int statusCode,
    required int durationMs,
    String? providerUsed,
    String? modelUsed,
    bool isByok = false,
    String? error,
  }) {
    final record = OtelSpanRecord(
      traceId: traceId,
      spanId: spanId,
      traceparent: traceparent,
      operation: operation,
      method: method,
      path: path,
      statusCode: statusCode,
      durationMs: durationMs,
      providerUsed: providerUsed,
      modelUsed: modelUsed,
      isByok: isByok,
      error: error,
      timestamp: DateTime.now(),
    );
    _spans.insert(0, record);
    if (_spans.length > maxBufferSize) {
      _spans.removeRange(maxBufferSize, _spans.length);
    }
    notifyListeners();
  }

  void clear() {
    _spans.clear();
    notifyListeners();
  }

  String exportOtlpJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'resourceSpans': [
        {
          'resource': {
            'attributes': {
              'service.name': 'synqra-scholar-ui',
              'telemetry.sdk.name': 'synqra-otel-zero-cost',
              'cloud.cost_usd': 0.0,
            },
          },
          'scopeSpans': [
            {
              'scope': {'name': 'synqra.http.client'},
              'spans': _spans.map((s) => s.toOtlpJson()).toList(),
            },
          ],
        },
      ],
    });
  }
}
