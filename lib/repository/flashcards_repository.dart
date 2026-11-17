import 'dart:io';

import 'package:path_provider/path_provider.dart';

class Flashcard {
  Flashcard({required this.id, required this.front, required this.back});
  final String id;
  String front;
  String back;
}

class Deck {
  Deck({required this.id, required this.title, List<Flashcard>? cards})
      : cards = cards ?? <Flashcard>[];
  final String id;
  String title;
  final List<Flashcard> cards;
}

String _csvEscape(String s) =>
    s.contains(RegExp(r'[",\n\r]')) ? '"${s.replaceAll('"', '""')}"' : s;

class FlashcardsRepository {
  /// Saves the deck as <deck title>.csv and returns the file path.
  Future<String> writeDeck(Deck deck) async {
    final buffer = StringBuffer();
    for (final c in deck.cards) {
      buffer.writeln('${_csvEscape(c.front)},${_csvEscape(c.back)}');
    }
    final dir = await getApplicationDocumentsDirectory();
    final safeName = deck.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    final file =
        File('${dir.path}/${safeName.isEmpty ? 'deck' : safeName}.csv');
    await file.writeAsString(buffer.toString());
    return file.path;
  }
}