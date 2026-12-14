import 'dart:convert';

import 'package:http/http.dart' as http;

/// Everything needed to render one text on screen.
class Transcript {
  const Transcript({
    required this.language,
    required this.level,
    required this.paragraphs,
    required this.prompt,
    required this.title,
    required this.body,
  });

  final String language;
  final String level;
  final int paragraphs;
  final String prompt;
  final String title;
  final String body;

  /// What's shown before anything has been generated.
  factory Transcript.placeholder() => Transcript(
        language: '',
        level: '',
        paragraphs: 6,
        prompt: '',
        title: 'Title of some article',
        body: _loremParagraphs(6),
      );

  Transcript copyWith({
    String? language,
    String? level,
    int? paragraphs,
    String? prompt,
    String? title,
    String? body,
  }) =>
      Transcript(
        language: language ?? this.language,
        level: level ?? this.level,
        paragraphs: paragraphs ?? this.paragraphs,
        prompt: prompt ?? this.prompt,
        title: title ?? this.title,
        body: body ?? this.body,
      );
}

const _loremParagraph =
    'Lorem Ipsum is simply dummy text of the printing and typesetting '
    'industry. Lorem Ipsum has been the industry\'s standard dummy text '
    'ever since the 1500s, when an unknown printer took a galley of type '
    'and scrambled it to make a type specimen book. It has survived not '
    'only five centuries, but also the leap into electronic typesetting.';

String _loremParagraphs(int n) => List.filled(n, _loremParagraph).join('\n\n');

class MediaRepository {
  // TODO: put your worker address here.
  static const _workerUrl = 'https://gemini-script.jan-dorczak.workers.dev';

  Future<List<String>> fetchMedia() async {
    await Future.delayed(const Duration(milliseconds: 500)); // fake latency
    return ['Movie A', 'Movie B', 'Podcast C', 'Album D'];
  }

  Future<Transcript> fetchTranscript({
    required String language,
    required String level,
    required int paragraphs,
    required String prompt,
  }) async {
    final fullPrompt =
        '$prompt\n'
        'Write the text in $language at CEFR level $level.\n'
        'It must have exactly $paragraphs paragraphs, each paragraph '
        'containing 4 to 6 sentences. Separate paragraphs with a blank line. '
        'Output only the text, with no title or commentary.';

    final res = await http
        .post(
          Uri.parse(_workerUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'prompt': fullPrompt}),
        )
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw Exception('Server returned ${res.statusCode}');
    }

    final text = _extractText(utf8.decode(res.bodyBytes));
    final parts = _splitParagraphs(text);
    if (parts.isEmpty) throw Exception('The response was empty');

    return Transcript(
      language: language,
      level: level,
      paragraphs: paragraphs,
      prompt: prompt,
      title: prompt.isEmpty ? 'Generated text' : prompt,
      body: parts.join('\n\n'),
    );
  }

  String _extractText(String raw) {
    try {
      return _findText(jsonDecode(raw)) ?? raw;
    } catch (_) {
      return raw; // not JSON: treat the whole body as the text
    }
  }

  String? _findText(dynamic v) {
    if (v is String) return v;
    if (v is List && v.isNotEmpty) return _findText(v.first);
    if (v is Map) {
      for (final k in [
        'response',
        'text',
        'result',
        'content',
        'output',
        'message'
      ]) {
        if (v.containsKey(k)) {
          final found = _findText(v[k]);
          if (found != null) return found;
        }
      }
    }
    return null;
  }

  List<String> _splitParagraphs(String text) {
    List<String> clean(List<String> l) =>
        l.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    var parts = clean(text.split(RegExp(r'\n\s*\n')));
    if (parts.length <= 1) parts = clean(text.split('\n'));
    return parts;
  }
}