import 'dart:convert';
import 'package:http/http.dart' as http;


enum LogLevel { debug, info, warn, error }


class BetterStackLogger {
  
  static const String _ingestionHost = 'https://s1727065.eu-fsn-3.betterstackdata.com';
  static const String _sourceToken = 'P3csLxy3HhD37ccH92b3W3gn';
  
  static Future<void> log(
    String message, {
    LogLevel level = LogLevel.debug, // default value
    Map<String, dynamic>? data,
  }) async {
    final payload = {
      // Better Stack accepts arbitrary JSON, but "dt" is recommended
      'dt': DateTime.now().toUtc().toIso8601String(),
      'message': message,
      'level': level.name,
      'data': data,
      'platform': 'flutter',
    };

    try {
      await http.post(
        Uri.parse(_ingestionHost),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_sourceToken',
        },
        body: jsonEncode(payload),
      );
    } catch (_) {
      // Never crash the app because logging failed
    }
  }


  // Helper functions
  static Future<void> debug(String message, {Map<String, dynamic>? data}) =>
      log(message, level: LogLevel.debug, data: data);

  static Future<void> info(String message, {Map<String, dynamic>? data}) =>
      log(message, level: LogLevel.info, data: data);

  static Future<void> warn(String message, {Map<String, dynamic>? data}) =>
      log(message, level: LogLevel.warn, data: data);

  static Future<void> error(String message, {Map<String, dynamic>? data}) =>
      log(message, level: LogLevel.error, data: data);
}
