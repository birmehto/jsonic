<p align="center">
  <img src="screenshots/banner.png" alt="Jsonic" width="720" />
</p>

<p align="center">
  <strong>Cross-Platform JSON Viewer</strong>
  <br />
  Scandinavian-minimal design. Built with Flutter + Rust. Runs everywhere.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-iOS%20|%20Android%20|%20Web%20|%20macOS%20|%20Windows%20|%20Linux-8db596" alt="Platforms" />
  <img src="https://img.shields.io/badge/dart-%5E3.12.1-0175C2" alt="Dart" />
  <img src="https://img.shields.io/badge/flutter-3.44%2B-54C5F8" alt="Flutter" />
  <img src="https://img.shields.io/badge/license-MIT-8db596" alt="License" />
</p>

## Screenshots

| Home | Tree View | Raw JSON | Compare |
|------|-----------|----------|---------|
| ![Home](screenshots/home.png) | ![Tree](screenshots/tree.png) | ![Raw](screenshots/raw.png) | ![Compare](screenshots/compare.png) |

## Features

### Data Loading
- **Open File** — Pick any JSON file from the filesystem
- **Clipboard** — Paste JSON from clipboard
- **URL Fetch** — Fetch JSON from any URL (GET/POST/PUT/DELETE/PATCH)
- **Manual Entry** — Type or paste JSON directly
- **Auto-Refresh** — Periodic polling of API endpoints
- **Multi-Tab** — Open multiple JSON documents in tabs

### Viewing
- **Tree View** — Expandable/collapsible JSON tree with syntax highlighting
- **Raw View** — Formatted or minified JSON with syntax highlighting
- **Table View** — Render JSON arrays of objects as a sortable data table
- **Search** — Full-text search across keys and values with match navigation
- **JSONPath** — Query JSON using `$.store.book[0].title` syntax
- **Validation** — JSON Schema validation with error reporting

### Editing
- **Inline Editing** — Edit string, number, boolean, and null values directly
- **Add/Delete** — Add or remove keys from objects and items from arrays
- **Undo/Redo** — 50-level undo/redo stack

### Comparison
- **Side-by-Side Diff** — Compare two JSON documents with color-coded changes
- **Nested Diff** — Deep comparison of nested objects and arrays

### Tools
- **Export CSV** — Convert JSON arrays to CSV
- **Dart Model Gen** — Generate Dart model classes from JSON
- **JWT Decode** — Decode JWT token payloads
- **Base64** — Encode/decode Base64 strings
- **Statistics** — Key count, array items, max depth, size breakdown

### History
- **Auto-Save** — Last 50 documents automatically saved
- **Favorites** — Bookmark important documents
- **Search & Filter** — Find past documents by title or content
- **Swipe to Delete** — Remove history entries

### Customization
- **Theme** — Dark, Light, or System-following
- **Syntax Themes** — 6 themes (Scandi, VS Code, Monokai, Solarized, GitHub, One Dark)
- **Font Size** — Adjustable (8–32px)
- **Indent Size** — Adjustable (2–8 spaces)
- **Word Wrap** — Toggle in raw view

### Keyboard Shortcuts (Desktop)

| Shortcut | Action |
|----------|--------|
| `Ctrl+F` | Toggle search bar |
| `Ctrl+E` | Expand all nodes |
| `Escape` | Close search / dialogs |

## Architecture

Jsonic uses a hybrid parsing approach for maximum performance:

```
JSON Input
    │
    ├── Native Rust Parser (libjsonic_native.so / .dylib / .dll)
    │     • Zero-dependency hand-written tokenizer in Rust
    │     • Single-pass byte-level scanning via C FFI
    │     • Falls back seamlessly to Dart parser on failure
    │
    └── Dart Fallback Parser
          • Uses dart:convert jsonDecode + recursive tree builder
          • Runs in a background isolate via compute()
```

The native Rust parser is loaded at runtime — the app works without it, just falls back
to the pure-Dart parser transparently.

## Requirements

| Dependency | Version |
|------------|---------|
| Dart | ^3.12.1 |
| Flutter | 3.44+ |
| Rust *(optional, for native parser)* | latest stable |

## Quick Start

### 1. Install dependencies

```bash
flutter pub get
```

### 2. Build the native Rust parser (optional, but recommended)

```bash
cd native
./build.sh host      # Builds libjsonic_native.so for the host platform
```

This step is optional — the app falls back to the Dart parser if the
native library is not found.

### 3. Run

```bash
flutter run
```

### Platform-specific builds

```bash
flutter build apk          # Android
flutter build ios          # iOS (requires Xcode)
flutter build web          # Web
flutter build macos        # macOS
flutter build windows      # Windows
flutter build linux        # Linux
```

### Building native library for Android

```bash
cd native
./build.sh android
```

Cross-compiles for `arm64-v8a`, `armeabi-v7a`, and `x86_64`.
Requires Android NDK. Copy the output from `build/android/` to
`android/app/src/main/jniLibs/` for bundling in the APK.

## Tests

```bash
flutter test
```
