# ناما (Nama) - Persian Document Manager

A modern, minimalist Persian document manager with advanced full-text search capabilities, built with Flutter.

## ✨ Features

### 🔍 Advanced Persian Search
- **Fuzzy Matching**: Find documents even with typos using Levenshtein distance and multiple similarity algorithms
- **Complex Queries**: Support for AND/OR logic (`سلام AND دوستان`, `سلام OR خداحافظ`)
- **Regex Search**: Pattern-based searching with regular expressions
- **Persian Text Normalization**: Handles different Persian character forms (ی/ي, ک/ك, ه/ة)
- **Inverted Index**: Fast search performance with built-in indexing
- **Relevance Ranking**: Results sorted by relevance score and match quality

### 🎯 Smart Search Features
- **Per-Occurrence Results**: Each match shows snippet, position, and repetition count
- **RTL-Safe Highlighting**: Proper Persian text highlighting without misalignment
- **Pagination**: Efficient handling of large result sets
- **Search Suggestions**: Auto-complete based on existing content

### 🎤 Voice Search
- **Speech Recognition**: Search using your voice in Persian
- **Real-time Processing**: Live transcription and search updates
- **Permission Handling**: Proper microphone permission management

### 📚 Document Management
- **CRUD Operations**: Create, read, update, delete documents
- **Import Support**: Import Word/DOCX files with structure preservation
- **Rich Text Display**: Beautiful, justified Persian text with proper spacing
- **Document Structure**: Preserve paragraphs, pages, and formatting

### 🔖 Bookmarking System
- **Save Search Results**: Bookmark important findings
- **Quick Access**: Navigate directly to bookmarked positions
- **Search Bookmarks**: Find bookmarks by query or content
- **Persistent Storage**: Bookmarks saved across app sessions

### 🎨 Theme & UI
- **Dark/Light Modes**: System-aware theme switching
- **Material 3 Design**: Modern, beautiful interface
- **RTL Support**: Full right-to-left text support
- **Persian Typography**: Vazirmatn font for optimal Persian text rendering
- **Smooth Animations**: Fade-in, shimmer, and transition effects

### 📤 Export & Sharing
- **PDF Export**: Export documents and search results to PDF
- **Text Export**: Plain text export for compatibility
- **Share Integration**: Share documents via system share sheet
- **RTL PDF Support**: Proper Persian text rendering in PDFs

### 🚀 Performance
- **Efficient Indexing**: Fast search even with large document collections
- **Chunked Processing**: Handle 200+ page documents efficiently
- **Memory Optimization**: Smart caching and resource management
- **Cross-Platform**: Works on Web, Windows, iOS, and Android

## 🛠️ Technical Implementation

### Search Architecture
```
Query Input → Text Normalization → Query Parsing → Index Lookup → Fuzzy Matching → Ranking → Results
```

### Key Components
- **TextNormalizer**: Persian text processing and normalization
- **HiveDocumentRepository**: Document storage and search operations
- **Search Providers**: Riverpod state management for search
- **Voice Search**: Speech-to-text integration
- **Theme System**: Dynamic theme switching with persistence

### Dependencies
- `hive` & `hive_flutter`: Local document storage
- `flutter_riverpod`: State management
- `speech_to_text`: Voice search functionality
- `pdf`: PDF generation and export
- `share_plus`: Document sharing
- `fuzzywuzzy`: Advanced fuzzy matching
- `string_similarity`: Text similarity algorithms

## 📱 Usage

### Basic Search
1. **Simple Search**: Type your query in the search bar
2. **Multi-word Search**: Use spaces for AND logic (`سلام دوستان`)
3. **Complex Queries**: Use `AND`/`OR` operators (`سلام AND دوستان`)
4. **Regex Search**: Use patterns like `\d+` for numbers

### Voice Search
1. Tap the microphone icon in the search bar
2. Speak your search query in Persian
3. Results appear automatically as you speak

### Bookmarking
1. Search for content
2. Tap the bookmark icon on any result
3. Access bookmarks from the settings menu

### Export & Share
1. Open any document
2. Tap the share or export button
3. Choose PDF or text format
4. Share via system share sheet

### Theme Switching
1. Go to Settings
2. Choose Light, Dark, or System theme
3. Changes apply immediately

## 🔧 Development

### Running the App
```bash
# Install dependencies
flutter pub get

# Run on device
flutter run

# Run with verbose logging
flutter run --verbose

# Run tests
flutter test --verbose
```

### Testing
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/text_normalizer_enhanced_test.dart

# Run with coverage
flutter test --coverage
```

### Building
```bash
# Build APK
flutter build apk --release

# Build for Web
flutter build web --release

# Build for Windows
flutter build windows --release
```

## 🧪 Testing Strategy

### Unit Tests
- **TextNormalizer**: Persian text processing and normalization
- **Search Algorithms**: Fuzzy matching and similarity calculations
- **Query Parsing**: AND/OR logic and complex query handling
- **Index Operations**: Search index building and lookup

### Integration Tests
- **Document Repository**: CRUD operations and search functionality
- **Voice Search**: Speech recognition and text processing
- **Export Service**: PDF generation and file sharing
- **Theme System**: Theme switching and persistence

### Widget Tests
- **Search UI**: Search bar and result display
- **RTL Highlighting**: Persian text highlighting accuracy
- **Bookmark Management**: Bookmark creation and navigation
- **Settings Screen**: Theme and preference management

## 🚀 Performance Optimizations

### Search Performance
- **Inverted Index**: O(1) lookup for indexed terms
- **Fuzzy Threshold**: Configurable similarity thresholds
- **Pagination**: Limit result sets for better performance
- **Caching**: Smart caching of search results

### Memory Management
- **Lazy Loading**: Load documents on demand
- **Index Persistence**: Save search index to disk
- **Resource Cleanup**: Proper disposal of resources
- **Chunked Processing**: Handle large documents in chunks

### Cross-Platform Efficiency
- **Web**: In-memory search for web platform
- **Mobile**: File-based storage for iOS/Android
- **Desktop**: Optimized for Windows with large document support

## 🔮 Future Enhancements

### Planned Features
- **Multi-language Support**: English and Arabic text support
- **Cloud Sync**: Synchronize documents across devices
- **Advanced Analytics**: Search analytics and usage statistics
- **Plugin System**: Extensible architecture for custom features
- **OCR Integration**: Extract text from images
- **Collaborative Features**: Share documents with others

### Performance Improvements
- **Isar Migration**: Consider migrating from Hive to Isar for better FTS
- **Background Indexing**: Index documents in background
- **Smart Caching**: More intelligent caching strategies
- **Compression**: Compress stored documents for space efficiency

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📞 Support

For support and questions:
- Create an issue on GitHub
- Check the documentation
- Review the test files for usage examples

---

**ناما** - Your intelligent Persian document companion 🚀
