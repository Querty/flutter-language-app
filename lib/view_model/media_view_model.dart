import 'package:flutter/foundation.dart';

import '../repository/media_repository.dart';
import 'settings_view_model.dart';
import '../repository/dictionary_repository.dart';

// Re-exported so views can use Transcript without importing the repository.
export '../repository/media_repository.dart' show Transcript;

class MediaViewModel extends ChangeNotifier {
  MediaViewModel(this._repo, this._settings) {
    _settings.addListener(notifyListeners); // a finished download updates the dropdown
  }
  final MediaRepository _repo;
  final SettingsViewModel _settings;
  final _dictionary = DictionaryRepository();

  // Options for the three dropdowns.
  static const flags = ['🇬🇧', '🇪🇸', '🇫🇷', '🇩🇪', '🇮🇹', '🇵🇱'];
  static const languageNames = {
    '🇬🇧': 'English',
    '🇪🇸': 'Spanish',
    '🇫🇷': 'French',
    '🇩🇪': 'German',
    '🇮🇹': 'Italian',
    '🇵🇱': 'Polish',
  };
  static const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static final paragraphCounts = List.generate(10, (i) => i + 1);

  // Current dropdown selections.
  String flag = flags.first;
  String level = 'A1';
  int paragraphs = 4;

  // Request state.
  bool generating = false;
  String? error;

  // The single source of truth for what's rendered.
  Transcript _transcript = Transcript.placeholder();
  Transcript get transcript => _transcript;

  List<String> get availableFlags => [
      for (final f in flags)
        if (_settings.downloadedLanguages.contains(languageNames[f])) f
    ];

  void setTranscript(Transcript t) {
    _transcript = t;
    notifyListeners();
  }

  String get title => _transcript.title;

  String get body {
    final t = _transcript;
    final header = t.language.isEmpty
        ? 'No request submitted yet.'
        : 'Language: ${t.language}\n'
            'Level: ${t.level}\n'
            'Paragraphs: ${t.paragraphs}\n'
            'Prompt: ${t.prompt.isEmpty ? '(none)' : t.prompt}';
    return '$header\n\n${t.body}';
  }

    /// Selects the dropdown flag for a language name like 'French'.
  void selectLanguageByName(String name) {
    for (final e in languageNames.entries) {
      if (e.value == name) {
        flag = e.key;
        return;
      }
    }
  }

  void setFlag(String v) {
    flag = v;
    notifyListeners();
  }

  void setLevel(String v) {
    level = v;
    notifyListeners();
  }

  void setParagraphs(int v) {
    paragraphs = v;
    notifyListeners();
  }

  Future<void> submit(String prompt) async {
    if (generating) return;
    generating = true;
    error = null;
    notifyListeners();
    try {
      final t = await _repo.fetchTranscript(
        language: languageNames[flag] ?? flag,
        level: level,
        paragraphs: paragraphs,
        prompt: prompt.trim(),
      );
      setTranscript(t);
    } catch (e) {
      error = 'Could not generate text: $e';
    } finally {
      generating = false;
      notifyListeners();
    }
  }

  // ---- media list ----
  List<String> items = [];
  bool loading = false;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    items = await _repo.fetchMedia();
    loading = false;
    notifyListeners();
  }

  /// Placeholder for a future dictionary lookup.
    /// Looks the word up in the downloaded pack for the text's language.
  /// Returns "tr1, tr2, tr3", or null if there's no pack or no match.
  Future<String?> translationFor(String word) async {
    final lang = _transcript.language.isNotEmpty
        ? _transcript.language
        : (languageNames[flag] ?? flag);
    final packs = _settings.languages
        .where((l) => l.name == lang && l.downloaded && !l.builtIn);
    if (packs.isEmpty) return null;
    final path = packs.first.dbPath;

    var result = await _dictionary.translate(path, word);
    // French/Italian elisions: "l'école" -> try "école".
    if (result == null) {
      final i = word.lastIndexOf(RegExp(r"['’]"));
      if (i != -1 && i < word.length - 1) {
        result = await _dictionary.translate(path, word.substring(i + 1));
      }
    }
    return result;
  }
}