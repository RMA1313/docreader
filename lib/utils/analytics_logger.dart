import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

/// Analytics and logging service for tracking user behavior and app performance
class AnalyticsLogger {
  static final Logger _logger = Logger();
  static SharedPreferences? _prefs;

  /// Initialize the analytics logger
  static Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Log search events
  static void logSearch({
    required String query,
    required int resultCount,
    required Duration searchTime,
    required String searchType, // 'basic', 'fuzzy', 'regex', 'voice'
  }) {
    final event = {
      'type': 'search',
      'query': query,
      'resultCount': resultCount,
      'searchTimeMs': searchTime.inMilliseconds,
      'searchType': searchType,
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Search Event: $event');
    _saveEvent(event);
  }

  /// Log document operations
  static void logDocumentOperation({
    required String operation, // 'create', 'update', 'delete', 'view'
    required int? documentId,
    required String? documentTitle,
    Map<String, dynamic>? metadata,
  }) {
    final event = {
      'type': 'document_operation',
      'operation': operation,
      'documentId': documentId,
      'documentTitle': documentTitle,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Document Operation: $event');
    _saveEvent(event);
  }

  /// Log export operations
  static void logExport({
    required String exportType, // 'pdf', 'text', 'share'
    required int documentCount,
    required Duration exportTime,
    required bool success,
    String? errorMessage,
  }) {
    final event = {
      'type': 'export',
      'exportType': exportType,
      'documentCount': documentCount,
      'exportTimeMs': exportTime.inMilliseconds,
      'success': success,
      'errorMessage': errorMessage,
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Export Event: $event');
    _saveEvent(event);
  }

  /// Log voice search events
  static void logVoiceSearch({
    required bool success,
    required String? recognizedText,
    required Duration recognitionTime,
    String? errorMessage,
  }) {
    final event = {
      'type': 'voice_search',
      'success': success,
      'recognizedText': recognizedText,
      'recognitionTimeMs': recognitionTime.inMilliseconds,
      'errorMessage': errorMessage,
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Voice Search Event: $event');
    _saveEvent(event);
  }

  /// Log app performance metrics
  static void logPerformance({
    required String metric, // 'search_speed', 'export_speed', 'ui_render'
    required Duration duration,
    required Map<String, dynamic>? context,
  }) {
    final event = {
      'type': 'performance',
      'metric': metric,
      'durationMs': duration.inMilliseconds,
      'context': context ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Performance Event: $event');
    _saveEvent(event);
  }

  /// Log user errors
  static void logError({
    required String error,
    required String? stackTrace,
    required Map<String, dynamic>? context,
  }) {
    final event = {
      'type': 'error',
      'error': error,
      'stackTrace': stackTrace,
      'context': context ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.e('Error Event: $event');
    _saveEvent(event);
  }

  /// Log feature usage
  static void logFeatureUsage({
    required String feature, // 'voice_search', 'export', 'fuzzy_search'
    required Map<String, dynamic>? metadata,
  }) {
    final event = {
      'type': 'feature_usage',
      'feature': feature,
      'metadata': metadata ?? {},
      'timestamp': DateTime.now().toIso8601String(),
    };

    _logger.i('Feature Usage: $event');
    _saveEvent(event);
  }

  /// Save event to local storage
  static void _saveEvent(Map<String, dynamic> event) {
    if (_prefs == null) return;

    try {
      final events = _getStoredEvents();
      events.add(event);

      // Keep only last 1000 events to prevent storage bloat
      if (events.length > 1000) {
        events.removeRange(0, events.length - 1000);
      }

      _prefs!.setString('analytics_events', jsonEncode(events));
    } catch (e) {
      _logger.e('Failed to save analytics event: $e');
    }
  }

  /// Get stored events
  static List<Map<String, dynamic>> _getStoredEvents() {
    if (_prefs == null) return [];

    try {
      final eventsJson = _prefs!.getString('analytics_events');
      if (eventsJson == null) return [];

      final List<dynamic> eventsList = jsonDecode(eventsJson);
      return eventsList.cast<Map<String, dynamic>>();
    } catch (e) {
      _logger.e('Failed to get stored events: $e');
      return [];
    }
  }

  /// Get analytics summary
  static Map<String, dynamic> getAnalyticsSummary() {
    final events = _getStoredEvents();
    final now = DateTime.now();
    final last24Hours = now.subtract(const Duration(hours: 24));
    final last7Days = now.subtract(const Duration(days: 7));

    final recentEvents = events.where((event) {
      final timestamp = DateTime.tryParse(event['timestamp'] ?? '');
      return timestamp != null && timestamp.isAfter(last24Hours);
    }).toList();

    final weeklyEvents = events.where((event) {
      final timestamp = DateTime.tryParse(event['timestamp'] ?? '');
      return timestamp != null && timestamp.isAfter(last7Days);
    }).toList();

    // Count events by type
    final eventCounts = <String, int>{};
    for (final event in events) {
      final type = event['type'] as String? ?? 'unknown';
      eventCounts[type] = (eventCounts[type] ?? 0) + 1;
    }

    // Count search events
    final searchEvents = events.where((e) => e['type'] == 'search').toList();
    final totalSearches = searchEvents.length;
    final avgSearchTime = searchEvents.isNotEmpty
        ? searchEvents
                .map((e) => e['searchTimeMs'] as int? ?? 0)
                .reduce((a, b) => a + b) /
            searchEvents.length
        : 0.0;

    // Count document operations
    final docEvents =
        events.where((e) => e['type'] == 'document_operation').toList();
    final docOperationCounts = <String, int>{};
    for (final event in docEvents) {
      final operation = event['operation'] as String? ?? 'unknown';
      docOperationCounts[operation] = (docOperationCounts[operation] ?? 0) + 1;
    }

    return {
      'totalEvents': events.length,
      'recentEvents24h': recentEvents.length,
      'weeklyEvents': weeklyEvents.length,
      'eventCounts': eventCounts,
      'totalSearches': totalSearches,
      'avgSearchTimeMs': avgSearchTime,
      'documentOperations': docOperationCounts,
      'lastUpdated': now.toIso8601String(),
    };
  }

  /// Clear all analytics data
  static Future<void> clearAnalytics() async {
    if (_prefs == null) return;

    await _prefs!.remove('analytics_events');
    _logger.i('Analytics data cleared');
  }

  /// Export analytics data
  static Future<String> exportAnalytics() async {
    final events = _getStoredEvents();
    final summary = getAnalyticsSummary();

    final exportData = {
      'summary': summary,
      'events': events,
      'exportedAt': DateTime.now().toIso8601String(),
    };

    return jsonEncode(exportData);
  }
}
