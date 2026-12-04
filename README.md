# Office Reader

**Ad-free Flutter document reader for PDF, Word, Excel, CSV, and text files.**

Open a document from your device, read it in a focused viewer, and quickly return to recently opened files. The app includes dedicated reading screens for supported file types.

## Features

- Browse and open **PDF** documents.
- Read **DOCX** Word documents as extracted text.
- View **XLSX** spreadsheets and **CSV** files in a table-style viewer.
- Open **TXT** text files with reading controls.
- Keep a recent-files list for convenient access.
- Use built-in search/navigation controls in supported viewers.
- No advertising in the current app.

> Compatibility varies by file. Complex Word layouts, spreadsheet formulas/charts, protected files, and unusual encodings may not render exactly as they do in Microsoft Office. This app is a reader, not a full Office editor.

## Platforms

The Flutter project contains Android, iOS, Windows, macOS, Linux, and web targets. File access and supported viewer plugins can differ by platform; check the relevant target before distributing a release.

## Run from source

Requirements: Flutter SDK.

```sh
flutter pub get
flutter run
```

Build for a selected platform, for example:

```sh
flutter build apk
flutter build windows
flutter build macos
```

## Tech

Flutter · Dart · `flutter_pdfview` · `excel` · `docx_to_text` · `file_picker` · `shared_preferences`

## Contributing

Issues and pull requests are welcome. Include the file type, platform, and a minimal reproduction case. Remove personal or confidential content from sample documents before sharing them.

## License

No project license has been selected yet. Until a `LICENSE` file is added, all rights are reserved by default. Add the license you choose before describing the repository as open source.
"# office_reader" 
