import 'package:flutter/foundation.dart';

import '../repository/flashcards_repository.dart';

// Re-exported so views get these types from here and never import the repository.
export '../repository/flashcards_repository.dart' show Deck, Flashcard;

class FlashcardsViewModel extends ChangeNotifier {
  FlashcardsViewModel(this._repo);
  final FlashcardsRepository _repo;

  int _nextId = 0;
  String _newId() => '${_nextId++}';

  // One seed deck so the screen isn't empty on first run.
  final List<Deck> _decks = [
    Deck(id: 'seed', title: 'Spanish basics', cards: [
      Flashcard(id: 'seed-1', front: 'hola', back: 'hello'),
      Flashcard(id: 'seed-2', front: 'a, b', back: 'says "hi"'),
    ]),
  ];

  List<Deck> get decks => List.unmodifiable(_decks);

  Deck? deckById(String id) {
    for (final d in _decks) {
      if (d.id == id) return d;
    }
    return null;
  }

  Flashcard? _card(String deckId, String cardId) {
    final deck = deckById(deckId);
    if (deck == null) return null;
    for (final c in deck.cards) {
      if (c.id == cardId) return c;
    }
    return null;
  }

  // ---- decks ----
  Deck addDeck(String title) {
    final deck = Deck(id: _newId(), title: title);
    _decks.add(deck);
    notifyListeners();
    return deck;
  }

  void renameDeck(String id, String title) {
    final deck = deckById(id);
    if (deck == null) return;
    deck.title = title;
    notifyListeners();
  }

  void deleteDeck(String id) {
    _decks.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  /// Saves the deck to a CSV file and returns its path.
  Future<String> downloadDeck(String id) {
    final deck = deckById(id);
    if (deck == null) throw StateError('No deck with id $id');
    return _repo.writeDeck(deck);
  }

  // ---- cards ----
  void addCard(String deckId, String front, String back) {
    final deck = deckById(deckId);
    if (deck == null) return;
    deck.cards.add(Flashcard(id: _newId(), front: front, back: back));
    notifyListeners();
  }

  void editCard(String deckId, String cardId, String front, String back) {
    final card = _card(deckId, cardId);
    if (card == null) return;
    card.front = front;
    card.back = back;
    notifyListeners();
  }

  void deleteCard(String deckId, String cardId) {
    deckById(deckId)?.cards.removeWhere((c) => c.id == cardId);
    notifyListeners();
  }
}