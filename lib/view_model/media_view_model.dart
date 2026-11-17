import 'package:flutter/foundation.dart';

import '../repository/media_repository.dart';

// Snapshot of what the user selected/typed at the moment Ok was pressed.
class ArticleRequest {
  const ArticleRequest({
    required this.flag,
    required this.level,
    required this.paragraphs,
    required this.prompt,
  });
  final String flag;
  final String level;
  final int paragraphs;
  final String prompt;
}

class MediaViewModel extends ChangeNotifier {
  MediaViewModel(this._repo);
  final MediaRepository _repo;

  // Options for the three dropdowns.
  static const flags = ['🇬🇧', '🇪🇸', '🇫🇷', '🇩🇪', '🇮🇹', '🇵🇱'];
  static const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static final paragraphCounts = List.generate(10, (i) => i + 1);

  // Current selections (just so the dropdowns display what you pick).
  String flag = flags.first;
  String level = 'A1';
  int paragraphs = 4;

    /// Placeholder for a future dictionary lookup.
  List<String> meaningsFor(String word) =>
      const ['Meaning1', 'Meaning2', 'Meaning3'];

  // Mock article content.
  final String title = 'Title of some article';
    // Last submitted request (null until Ok is pressed).
  ArticleRequest? request;

  static final String _lorem = List.filled(
    6,
    'Lorem Ipsum is simply dummy text of the printing and typesetting '
    'industry. Lorem Ipsum has been the industry\'s standard dummy text '
    'ever since the 1500s, when an unknown printer took a galley of type '
    'and scrambled it to make a type specimen book. It has survived not '
    'only five centuries, but also the leap into electronic typesetting.',
  ).join('\n\n');

  String get body {
    final r = request;
    final header = r == null
        ? 'No request submitted yet.'
        : 'Flag: ${r.flag}\n'
            'Level: ${r.level}\n'
            'Paragraphs: ${r.paragraphs}\n'
            'Prompt: ${r.prompt.isEmpty ? '(none)' : r.prompt}';
    return '$header\n\n$_lorem';
  }

  void submit(String prompt) {
    request = ArticleRequest(
      flag: flag,
      level: level,
      paragraphs: paragraphs,
      prompt: prompt.trim(),
    );
    notifyListeners();
  }

  List<String> items = [];
  bool loading = false;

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

  Future<void> load() async {
    loading = true;
    notifyListeners();
    items = await _repo.fetchMedia();
    loading = false;
    notifyListeners();
  }
}