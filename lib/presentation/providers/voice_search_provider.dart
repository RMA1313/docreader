import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:permission_handler/permission_handler.dart';

/// Voice search state
class VoiceSearchState {
  final bool isListening;
  final bool isAvailable;
  final String recognizedText;
  final String error;
  final bool hasPermission;

  const VoiceSearchState({
    this.isListening = false,
    this.isAvailable = false,
    this.recognizedText = '',
    this.error = '',
    this.hasPermission = false,
  });

  VoiceSearchState copyWith({
    bool? isListening,
    bool? isAvailable,
    String? recognizedText,
    String? error,
    bool? hasPermission,
  }) {
    return VoiceSearchState(
      isListening: isListening ?? this.isListening,
      isAvailable: isAvailable ?? this.isAvailable,
      recognizedText: recognizedText ?? this.recognizedText,
      error: error ?? this.error,
      hasPermission: hasPermission ?? this.hasPermission,
    );
  }
}

/// Voice search provider
final voiceSearchProvider =
    StateNotifierProvider<VoiceSearchNotifier, VoiceSearchState>((ref) {
  return VoiceSearchNotifier();
});

class VoiceSearchNotifier extends StateNotifier<VoiceSearchState> {
  final SpeechToText _speech = SpeechToText();

  VoiceSearchNotifier() : super(const VoiceSearchState()) {
    _initializeSpeech();
  }

  /// Initialize speech recognition
  Future<void> _initializeSpeech() async {
    try {
      // Check microphone permission
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        state = state.copyWith(
          error: 'مجوز دسترسی به میکروفون داده نشده است',
          hasPermission: false,
        );
        return;
      }

      // Initialize speech recognition
      final available = await _speech.initialize(
        onError: (error) {
          state = state.copyWith(
            error: 'خطا در تشخیص گفتار: ${error.errorMsg}',
            isListening: false,
          );
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            state = state.copyWith(isListening: false);
          }
        },
      );

      state = state.copyWith(
        isAvailable: available,
        hasPermission: true,
        error: available ? '' : 'تشخیص گفتار در دسترس نیست',
      );
    } catch (e) {
      state = state.copyWith(
        error: 'خطا در راه‌اندازی تشخیص گفتار: $e',
        hasPermission: false,
      );
    }
  }

  /// Start listening
  Future<void> startListening() async {
    if (!state.isAvailable || state.isListening) return;

    try {
      await _speech.listen(
        onResult: (result) {
          state = state.copyWith(
            recognizedText: result.recognizedWords,
            error: '',
          );
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        localeId: 'fa_IR', // Persian locale
        onSoundLevelChange: (level) {
          // Optional: Handle sound level changes
        },
      );

      state = state.copyWith(
        isListening: true,
        error: '',
      );
    } catch (e) {
      state = state.copyWith(
        error: 'خطا در شروع گوش دادن: $e',
        isListening: false,
      );
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    if (!state.isListening) return;

    try {
      await _speech.stop();
      state = state.copyWith(isListening: false);
    } catch (e) {
      state = state.copyWith(
        error: 'خطا در توقف گوش دادن: $e',
        isListening: false,
      );
    }
  }

  /// Cancel listening
  Future<void> cancelListening() async {
    if (!state.isListening) return;

    try {
      await _speech.cancel();
      state = state.copyWith(
        isListening: false,
        recognizedText: '',
      );
    } catch (e) {
      state = state.copyWith(
        error: 'خطا در لغو گوش دادن: $e',
        isListening: false,
      );
    }
  }

  /// Clear recognized text
  void clearText() {
    state = state.copyWith(recognizedText: '');
  }

  /// Clear error
  void clearError() {
    state = state.copyWith(error: '');
  }

  /// Request permission again
  Future<void> requestPermission() async {
    final permission = await Permission.microphone.request();
    if (permission.isGranted) {
      await _initializeSpeech();
    } else {
      state = state.copyWith(
        error: 'مجوز دسترسی به میکروفون داده نشده است',
        hasPermission: false,
      );
    }
  }

  /// Get available locales
  Future<List<LocaleName>> getAvailableLocales() async {
    try {
      final locales = await _speech.locales();
      return locales
          .map((locale) => LocaleName(
                localeId: locale.localeId,
                name: locale.name,
              ))
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Check if Persian locale is available
  Future<bool> isPersianLocaleAvailable() async {
    final locales = await getAvailableLocales();
    return locales.any((locale) => locale.localeId.startsWith('fa'));
  }
}

/// Locale name model
class LocaleName {
  final String localeId;
  final String name;

  const LocaleName({
    required this.localeId,
    required this.name,
  });

  @override
  String toString() {
    return 'LocaleName(localeId: $localeId, name: $name)';
  }
}
