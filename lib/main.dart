import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'presentation/app_router.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/bookmark_provider.dart';
import 'presentation/screens/onboarding_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'domain/models/document.dart';
import 'domain/models/document.g.dart';
import 'utils/analytics_logger.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(1)) {
    Hive.registerAdapter(DocumentAdapter());
  }
  if (!Hive.isAdapterRegistered(2)) {
    Hive.registerAdapter(BookmarkAdapter());
  }
  await Hive.openBox<Document>('documents');
  await Hive.openBox<Bookmark>('bookmarks');
  await Hive.openBox<Map<String, List<int>>>('search_index');

  // Initialize Analytics
  await AnalyticsLogger.initialize();

  runApp(const ProviderScope(child: NamaApp()));
}

class NamaApp extends ConsumerWidget {
  const NamaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme =
        ColorScheme.fromSeed(seedColor: const Color(0xFF29ADB2));
    final darkColorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF29ADB2),
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Nama',
      debugShowCheckedModeBanner: false,
      themeMode: ref.watch(themeModeProvider),
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkColorScheme,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      onGenerateRoute: AppRouter.onGenerateRoute,
      initialRoute: '/',
      builder: (context, child) {
        return OnboardingWrapper(child: child!);
      },
    );
  }
}
