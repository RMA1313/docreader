import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Onboarding state provider
final onboardingProvider =
    StateNotifierProvider<OnboardingNotifier, bool>((ref) {
  return OnboardingNotifier();
});

class OnboardingNotifier extends StateNotifier<bool> {
  static const String _onboardingKey = 'onboarding_completed';

  OnboardingNotifier() : super(false) {
    _loadOnboardingState();
  }

  Future<void> _loadOnboardingState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getBool(_onboardingKey) ?? false;
    } catch (e) {
      state = false;
    }
  }

  Future<void> completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
      state = true;
    } catch (e) {
      // Ignore save errors
    }
  }

  Future<void> resetOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, false);
      state = false;
    } catch (e) {
      // Ignore save errors
    }
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'به نما خوش آمدید',
      description: 'مدیر اسناد فارسی با قابلیت جستجوی پیشرفته',
      icon: Icons.description,
      color: Colors.blue,
    ),
    OnboardingPage(
      title: 'جستجوی هوشمند',
      description: 'جستجوی دقیق در اسناد فارسی با پشتیبانی از عبارات پیچیده',
      icon: Icons.search,
      color: Colors.green,
    ),
    OnboardingPage(
      title: 'جستجوی صوتی',
      description: 'جستجو با استفاده از صدای شما',
      icon: Icons.mic,
      color: Colors.orange,
    ),
    OnboardingPage(
      title: 'نشانک‌گذاری',
      description: 'ذخیره نتایج مهم جستجو برای دسترسی سریع',
      icon: Icons.bookmark,
      color: Colors.purple,
    ),
    OnboardingPage(
      title: 'صادرات و اشتراک',
      description: 'صادر کردن اسناد به PDF و اشتراک‌گذاری آسان',
      icon: Icons.share,
      color: Colors.red,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            children: [
              // Progress indicator
              _buildProgressIndicator(),

              // Page view
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return _buildPage(_pages[index]);
                  },
                ),
              ),

              // Navigation buttons
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: LinearProgressIndicator(
              value: (_currentPage + 1) / _pages.length,
              backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '${_currentPage + 1} از ${_pages.length}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: page.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              page.icon,
              size: 60,
              color: page.color,
            ),
          ),

          const SizedBox(height: 48),

          // Title
          Text(
            page.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 24),

          // Description
          Text(
            page.description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontFamily: 'Vazirmatn',
                  height: 1.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          // Skip button
          if (_currentPage < _pages.length - 1)
            TextButton(
              onPressed: () {
                ref.read(onboardingProvider.notifier).completeOnboarding();
                Navigator.of(context).pop();
              },
              child: const Text(
                'رد کردن',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
            ),

          const Spacer(),

          // Next/Finish button
          ElevatedButton(
            onPressed: () {
              if (_currentPage < _pages.length - 1) {
                _pageController.nextPage(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              } else {
                ref.read(onboardingProvider.notifier).completeOnboarding();
                Navigator.of(context).pop();
              }
            },
            child: Text(
              _currentPage < _pages.length - 1 ? 'بعدی' : 'شروع',
              style: const TextStyle(fontFamily: 'Vazirmatn'),
            ),
          ),
        ],
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const OnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

/// Onboarding wrapper widget
class OnboardingWrapper extends ConsumerWidget {
  final Widget child;

  const OnboardingWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingCompleted = ref.watch(onboardingProvider);

    if (!onboardingCompleted) {
      return const OnboardingScreen();
    }

    return child;
  }
}
