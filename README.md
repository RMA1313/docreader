# Nama

Modern, minimalist Persian document manager with fast full‑text search (FTS5), built with Flutter + Riverpod using Clean Architecture.

# Nama

Nama is a minimalist, cross-platform document manager built with Flutter. It focuses on managing, organizing, and searching large Persian documents (PDF/Word/TXT imports with long texts, tables, numbers and formatting). Nama aims to be fast, lightweight, and developer-friendly while providing production-ready features like local persistence, full-text search, theming, and localization.

Key highlights:

- Native Flutter app (mobile, desktop, web).
- Local persistence with Hive for fast reads and small footprint.
- Riverpod for predictable state management.
- Persian-first search with normalization for improved recall (e.g. handling ZWNJ, Persian/Arabic digits).
- Simple, clean UI using Material 3 and RTL support.

---

Table of contents

- Features
- Quick start
- Detailed setup (platform notes)
- Architecture & code structure
- Data model & search normalization
- Theming, localization & accessibility
- Testing & CI
- Development tips
- Troubleshooting
- Contributing & license

---

## Features

- CRUD: create, read, update, delete documents.
- Full-text search: fast text search across titles and bodies using normalized indexing.
- Import/Export: import from common formats (PDF/Word/TXT) and export for backup or sharing (platform-specific drivers).
- Tags & folders: organize documents using tags and folder-like grouping.
- Analytics (optional): lightweight analytics logger for usage metrics.
- Cross-platform: targets Android, iOS, Web, Windows, macOS, and Linux.

User-oriented highlights:

- RTL support and Persian-first normalization make searches like "سلام" reliable.
- Dark & light Material 3 themes with a seed color palette.

---

## Quick start

Prerequisites

- Flutter (stable channel) installed and on PATH.
- A connected device or emulator (or a browser for web).

Install dependencies and run the app:

```powershell
# fetch dependencies
flutter pub get

# run on the default device
flutter run

# run tests
flutter test
```

If you prefer a specific device use `flutter devices` to list devices and `-d <id>` to pick one.

---

## Detailed setup & platform notes

Recommended Flutter / Dart versions

- Flutter 3.10+ and Dart 2.18+ are known to work; the project uses null-safety and recent APIs. If your SDK is older, upgrade to the latest stable Flutter.

Platform specifics

- Android / iOS: local file import/export may require storage and file permissions.
- Web: file import/export relies on browser file pickers and in-memory blobs; large files may be limited by browser memory.
- Desktop (Windows/macOS/Linux): use native file dialogs; exporting creates real filesystem files.

Notes for Windows PowerShell users

Use PowerShell to run Flutter commands (examples above). If you need to chain commands, separate with `;`.

---

## Architecture overview

Nama follows a small clean architecture inspired structure: separation between data, domain, and presentation.

ASCII diagram (layers):

```
	┌─────────────────────────────┐
	│ Presentation (UI / Providers)│
	│ - screens/, widgets/,       │
	│   presentation/providers    │
	└────────────┬────────────────┘
							 │ uses
	┌────────────▼────────────────┐
	│ Domain (Use cases / Models) │
	│ - domain/models             │
	│ - domain/usecases           │
	└────────────┬────────────────┘
							 │ persisted by
	┌────────────▼────────────────┐
	│ Data (Repository / Storage) │
	│ - data/hive_document_repo   │
	└─────────────────────────────┘
```

Key folders (under `lib/`)

| Path | Purpose |
| --- | --- |
| `lib/main.dart` | App entry, Hive init, analytics init, MaterialApp config |
| `lib/data/` | Repository implementations and data layer (Hive) |
| `lib/domain/models/` | Domain models (Document, Tag, Occurrence, Folder) |
| `lib/domain/usecases/` | Business logic (add, edit, delete, search) |
| `lib/presentation/` | AppRouter, screens, widgets, Riverpod providers |
| `lib/services/` | Utilities like export handlers |
| `lib/utils/` | Normalizers, logger, constants, analytics wrapper |

---

## Core code snippets

App initialization (simplified, from `lib/main.dart`):

```dart
void main() async {
	WidgetsFlutterBinding.ensureInitialized();

	await Hive.initFlutter();
	if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(DocumentAdapter());
	await Hive.openBox<Document>('documents');

	await AnalyticsLogger.initialize();

	runApp(const ProviderScope(child: NamaApp()));
}
```

MaterialApp setup shows locale, theme, and router wiring:

```dart
MaterialApp(
	title: 'Nama',
	locale: const Locale('fa'),
	supportedLocales: const [Locale('fa'), Locale('en')],
	onGenerateRoute: AppRouter.onGenerateRoute,
	initialRoute: '/',
)
```

---

## Data model & search normalization

Document model (high level):

- id: unique identifier
- title: short title
- body: full document text (plain text extracted from imports)
- tags: list of tags
- createdAt / updatedAt

Persistence

- Hive is used for local persistence with a typed `DocumentAdapter` (`document.g.dart`). Hive is fast, zero-config, and suitable for storing objects on-device.

Search & normalization

Persian text has specific challenges: different Arabic/Persian digits, zero-width non-joiner (ZWNJ), diacritics, and multiple Unicode code points for visually identical characters. Nama normalizes both indexed text and queries to improve recall.

Typical normalizations applied:

- Remove or normalize zero-width joiners / non-joiners.
- Convert Persian/Arabic digits to ASCII digits.
- Normalize Arabic letters that have Persian variants.
- Trim whitespace and collapse repeated whitespace.

Example (Persian search):

Search for the simple greeting:

```
سلام
```

Even if the stored document contains mixed digit styles or ZWNJ, the normalizer will make the query and indexed text comparable so `سلام` finds occurrences reliably.

Code sketch (normalizer usage):

```dart
final query = TextNormalizer.normalize('سلام');
final results = searchUseCase.search(query);
```

---

## Theming, localization & accessibility

The app uses Material 3 and a seed color to derive a consistent light & dark color scheme. Theme mode is controlled by a Riverpod provider (`theme_provider`).

Localization

- Default locale is Persian (`fa`) and English (`en`) is also supported for UI strings.
- UI widgets and text are configured for RTL layout where appropriate.

Accessibility

- The UI uses standard Flutter widgets which support system font scaling and screen readers. Ensure exported text and imported document extracts contain semantic markup where possible.

---

## Testing & quality gates

Available tests

- Unit tests: `test/text_normalizer_test.dart`, `test/document_repository_test.dart`.
- Widget tests: `test/widget_test.dart`.

Recommended local checks before PRs

```powershell
flutter analyze
flutter test
flutter format --set-exit-if-changed .
```

Suggested CI (GitHub Actions)

- Run `flutter analyze`
- Run `flutter test --no-pub` (after `flutter pub get`)
- Run `flutter format --set-exit-if-changed .` as a check

---

## Development tips

- Keep the Hive typeId unique when adding new adapters.
- Normalize text at the ingestion point (when importing or editing documents) to avoid reprocessing during every search.
- For very large documents, consider storing only an extracted plain-text representation for search and keeping the original file separately.

Search optimizations

- If search performance becomes a bottleneck, consider:
	- Building an inverted index in a separate data structure.
	- Using FTS-enabled SQLite for very large datasets (trade-off: more complex wiring).

Comparison table: Hive vs FTS/SQLite

| Concern | Hive (current) | SQLite + FTS5 |
|---|---:|---|
| Write speed | Fast | Fast
| Read speed | Fast for objects | Fast for full-text queries (with FTS index)
| Full-text features | Basic (custom index) | Rich (tokenizers, ranking)
| Complexity | Simple | More complex migration and packaging

Choose SQLite+FTS5 if you need ranked search with tokenizers out-of-the-box; keep Hive for simple object persistence and fast lookups.

---

## Troubleshooting

- Hive adapter registration error: ensure adapters are registered once; `Hive.isAdapterRegistered(typeId)` guard is present in `main.dart`.
- Import issues on mobile: verify permission settings and that platform integration code for reading files is implemented.
- Web limits: large imports may fail due to browser memory constraints — recommend smaller file sizes or server-side processing.

---

## Contributing

Contributions are welcome. Recommended workflow:

1. Fork and create a branch: `feature/<short-desc>`
2. Run and add tests for new behavior.
3. Open a pull request with a clear description and changelog entry.

Coding guidelines

- Prefer pure functions in `lib/domain` and keep UI logic in `lib/presentation`.
- Add unit tests for normalization and repository changes.

---

## License & contact

This project is provided under the MIT license. See `LICENSE` for details.

If you need help or want to discuss features, open an issue or contact the maintainers through the repository.

---

Thank you for checking out Nama — a Persian-first document manager built with Flutter. If you'd like, I can also generate: a GitHub Actions CI workflow, add a CONTRIBUTING.md, or run the test suite locally and report results.
