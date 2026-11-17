import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../view_model/flashcards_view_model.dart';

// ---------------- Screen 1: the decks ----------------

class FlashcardsView extends StatelessWidget {
  const FlashcardsView(this.viewModel, {super.key});
  final FlashcardsViewModel viewModel;

  Future<void> _newDeck(BuildContext context) async {
    final v = await showFieldsDialog(context,
        title: 'New deck', labels: ['Deck name']);
    if (v != null) viewModel.addDeck(v[0]);
  }

  Future<void> _rename(BuildContext context, Deck deck) async {
    final v = await showFieldsDialog(context,
        title: 'Rename deck', labels: ['Deck name'], initial: [deck.title]);
    if (v != null) viewModel.renameDeck(deck.id, v[0]);
  }

  Future<void> _download(BuildContext context, Deck deck) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await viewModel.downloadDeck(deck.id);
      messenger.showSnackBar(SnackBar(content: Text('Saved to $path')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final decks = viewModel.decks;
        return Scaffold(
          appBar: AppBar(title: const Text('Flashcards')),
          body: decks.isEmpty
              ? const Center(child: Text('No decks yet. Tap + to create one.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 140,
                  ),
                  itemCount: decks.length,
                  itemBuilder: (context, i) {
                    final deck = decks[i];
                    return _ItemTile(
                      title: deck.title,
                      subtitle: '${deck.cards.length} cards',
                      onTap: () =>
                          context.push('/flashcards/deck/${deck.id}'),
                      actions: [
                        _MenuAction('Rename', () => _rename(context, deck)),
                        _MenuAction(
                            'Download', () => _download(context, deck)),
                        _MenuAction(
                          'Delete',
                          () => viewModel.deleteDeck(deck.id),
                          destructive: true,
                        ),
                      ],
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            heroTag: null,
            onPressed: () => _newDeck(context),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

// ---------------- Screen 2: the cards inside one deck ----------------

class DeckView extends StatelessWidget {
  const DeckView(this.viewModel, this.deckId, {super.key});
  final FlashcardsViewModel viewModel;
  final String deckId;

  Future<void> _addCard(BuildContext context) async {
    final v = await showFieldsDialog(context,
        title: 'New card', labels: ['Front', 'Back']);
    if (v != null) viewModel.addCard(deckId, v[0], v[1]);
  }

  Future<void> _edit(BuildContext context, Flashcard card) async {
    final v = await showFieldsDialog(
      context,
      title: 'Edit card',
      labels: ['Front', 'Back'],
      initial: [card.front, card.back],
    );
    if (v != null) viewModel.editCard(deckId, card.id, v[0], v[1]);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final deck = viewModel.deckById(deckId);
        if (deck == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Deck not found')),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(deck.title)),
          body: deck.cards.isEmpty
              ? const Center(child: Text('No cards yet. Tap + to add one.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: 130,
                  ),
                  itemCount: deck.cards.length,
                  itemBuilder: (context, i) {
                    final card = deck.cards[i];
                    return _ItemTile(
                      title: card.front,
                      subtitle: card.back,
                      compact: true,
                      actions: [
                        _MenuAction('Edit', () => _edit(context, card)),
                        _MenuAction(
                          'Delete',
                          () => viewModel.deleteCard(deckId, card.id),
                          destructive: true,
                        ),
                      ],
                    );
                  },
                ),
          floatingActionButton: FloatingActionButton(
            heroTag: null,
            onPressed: () => _addCard(context),
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }
}

// ---------------- Shared widgets ----------------

class _MenuAction {
  const _MenuAction(this.label, this.onSelected, {this.destructive = false});
  final String label;
  final VoidCallback onSelected;
  final bool destructive;
}

/// Rectangle used for both decks and cards: text on top, "..." menu at the bottom.
class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.title,
    required this.actions,
    this.subtitle,
    this.onTap,
    this.compact = false,
  });
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final List<_MenuAction> actions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: (compact ? text.bodyLarge : text.titleMedium)
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          subtitle!,
                          maxLines: compact ? 2 : 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: PopupMenuButton<_MenuAction>(
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (a) => a.onSelected(),
                  itemBuilder: (_) => [
                    for (final a in actions)
                      PopupMenuItem<_MenuAction>(
                        value: a,
                        child: Text(
                          a.label,
                          style: a.destructive
                              ? const TextStyle(color: Colors.red)
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- Dialogs ----------------

/// Dialog with one text field per label. Returns the trimmed values,
/// or null if cancelled. Save is ignored while any field is empty.
Future<List<String>?> showFieldsDialog(
  BuildContext context, {
  required String title,
  required List<String> labels,
  List<String>? initial,
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _FieldsDialog(
      title: title,
      labels: labels,
      initial: initial ?? List.filled(labels.length, ''),
    ),
  );
}

// A StatefulWidget so the controllers are disposed only after the dialog is gone.
class _FieldsDialog extends StatefulWidget {
  const _FieldsDialog({
    required this.title,
    required this.labels,
    required this.initial,
  });
  final String title;
  final List<String> labels;
  final List<String> initial;

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  late final _controllers = [
    for (final v in widget.initial) TextEditingController(text: v),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final values = [for (final c in _controllers) c.text.trim()];
    if (values.every((v) => v.isNotEmpty)) Navigator.pop(context, values);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _controllers.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                controller: _controllers[i],
                autofocus: i == 0,
                decoration: InputDecoration(
                  labelText: widget.labels[i],
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

/// Lets the user pick a deck (or create one). Returns the deck id, or null.
Future<String?> showDeckPicker(BuildContext context, FlashcardsViewModel vm) {
  return showDialog<String>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: const Text('Add to deck'),
      children: [
        for (final d in vm.decks)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, d.id),
            child: Text(d.title),
          ),
        SimpleDialogOption(
          onPressed: () async {
            final v = await showFieldsDialog(ctx,
                title: 'New deck', labels: ['Deck name']);
            if (v == null) return;
            final id = vm.addDeck(v[0]).id;
            if (ctx.mounted) Navigator.pop(ctx, id);
          },
          child: const Text('+ New deck'),
        ),
      ],
    ),
  );
}