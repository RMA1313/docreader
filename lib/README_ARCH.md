# Nama Architecture Overview

Layers:
- Domain: entities and use cases
- Data: SQLite + FTS5 implementations
- Presentation: Riverpod providers and UI (Material 3)

Search:
- SQLite FTS5 virtual table with triggers
- Query normalized (digits + half-spaces) 