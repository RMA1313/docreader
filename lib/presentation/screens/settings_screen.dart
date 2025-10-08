import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/theme_provider.dart';
import '../providers/voice_search_provider.dart';
import '../providers/bookmark_provider.dart';
import 'bookmarks_screen.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final voiceSearchState = ref.watch(voiceSearchProvider);
    final bookmarks = ref.watch(bookmarksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنظیمات'),
        centerTitle: true,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Theme Section
            _buildSectionHeader('ظاهر'),
            _buildThemeSection(themeMode),

            const SizedBox(height: 24),

            // Voice Search Section
            _buildSectionHeader('جستجوی صوتی'),
            _buildVoiceSearchSection(voiceSearchState),

            const SizedBox(height: 24),

            // Bookmarks Section
            _buildSectionHeader('نشانک‌ها'),
            _buildBookmarksSection(bookmarks),

            const SizedBox(height: 24),

            // App Info Section
            _buildSectionHeader('اطلاعات برنامه'),
            _buildAppInfoSection(),

            const SizedBox(height: 24),

            // Onboarding Section
            _buildSectionHeader('راهنمای استفاده'),
            _buildOnboardingSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontFamily: 'Vazirmatn',
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _buildThemeSection(ThemeMode themeMode) {
    final themeNotifier = ref.read(themeModeProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              leading: Icon(themeNotifier.getThemeModeIcon(themeMode)),
              title: const Text(
                'حالت نمایش',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: Text(
                themeNotifier.getThemeModeName(themeMode),
                style: const TextStyle(fontFamily: 'Vazirmatn'),
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => _showThemeDialog(themeNotifier),
            ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text(
                'حالت تیره',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: const Text(
                'استفاده از رنگ‌های تیره',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              value: themeMode == ThemeMode.dark,
              onChanged: (value) {
                themeNotifier
                    .setThemeMode(value ? ThemeMode.dark : ThemeMode.light);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceSearchSection(VoiceSearchState voiceState) {
    final voiceNotifier = ref.read(voiceSearchProvider.notifier);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              leading: Icon(
                voiceState.isListening ? Icons.mic : Icons.mic_none,
                color: voiceState.isListening ? Colors.red : null,
              ),
              title: const Text(
                'جستجوی صوتی',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: Text(
                voiceState.isAvailable ? 'در دسترس' : 'در دسترس نیست',
                style: const TextStyle(fontFamily: 'Vazirmatn'),
              ),
              trailing: voiceState.isAvailable
                  ? IconButton(
                      icon: Icon(voiceState.isListening
                          ? Icons.stop
                          : Icons.play_arrow),
                      onPressed: voiceState.isListening
                          ? voiceNotifier.stopListening
                          : voiceNotifier.startListening,
                    )
                  : IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: voiceNotifier.requestPermission,
                    ),
            ),
            if (voiceState.error.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  voiceState.error,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
            if (voiceState.recognizedText.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'متن تشخیص داده شده: ${voiceState.recognizedText}',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarksSection(AsyncValue<List<Bookmark>> bookmarks) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.bookmark),
              title: const Text(
                'نشانک‌ها',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: bookmarks.when(
                data: (bookmarkList) => Text(
                  '${bookmarkList.length} نشانک',
                  style: const TextStyle(fontFamily: 'Vazirmatn'),
                ),
                loading: () => const Text(
                  'در حال بارگذاری...',
                  style: TextStyle(fontFamily: 'Vazirmatn'),
                ),
                error: (_, __) => const Text(
                  'خطا در بارگذاری',
                  style: TextStyle(fontFamily: 'Vazirmatn'),
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BookmarksScreen()),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.bookmark_add),
              title: const Text(
                'مدیریت نشانک‌ها',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: const Text(
                'مشاهده و مدیریت نشانک‌های ذخیره شده',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BookmarksScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppInfoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.info),
              title: const Text(
                'نسخه برنامه',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: const Text(
                '1.0.0',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.description),
              title: const Text(
                'درباره برنامه',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: const Text(
                'مدیر اسناد فارسی با قابلیت جستجوی پیشرفته',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListTile(
          leading: const Icon(Icons.help),
          title: const Text(
            'راهنمای استفاده',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
          subtitle: const Text(
            'آموزش استفاده از برنامه',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
          trailing: const Icon(Icons.arrow_forward_ios),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const OnboardingScreen()),
          ),
        ),
      ),
    );
  }

  void _showThemeDialog(ThemeModeNotifier themeNotifier) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'انتخاب حالت نمایش',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            return RadioListTile<ThemeMode>(
              title: Text(
                themeNotifier.getThemeModeName(mode),
                style: const TextStyle(fontFamily: 'Vazirmatn'),
              ),
              subtitle: Text(
                _getThemeModeDescription(mode),
                style: const TextStyle(fontFamily: 'Vazirmatn'),
              ),
              value: mode,
              groupValue: ref.read(themeModeProvider),
              onChanged: (value) {
                if (value != null) {
                  themeNotifier.setThemeMode(value);
                  Navigator.of(context).pop();
                }
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'بستن',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        ],
      ),
    );
  }

  String _getThemeModeDescription(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'استفاده از رنگ‌های روشن';
      case ThemeMode.dark:
        return 'استفاده از رنگ‌های تیره';
      case ThemeMode.system:
        return 'پیروی از تنظیمات سیستم';
    }
  }
}
