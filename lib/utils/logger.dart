import 'package:logger/logger.dart';

/// Global logger instance used across the app.
class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 8,
      lineLength: 100,
      colors: true,
      printEmojis: true,
      // printTime: true, // deprecated; using default dateTimeFormat
    ),
  );

  static Logger get instance => _logger;
} 