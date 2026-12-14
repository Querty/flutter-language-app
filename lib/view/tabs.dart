import 'package:flutter/material.dart';

import '../view_model/flashcards_view_model.dart';
import '../view_model/media_view_model.dart';
import 'package:flutter/gestures.dart';
import 'flashcards_view.dart';

class MediaView extends StatefulWidget {
  const MediaView(this.viewModel, this.flashcardsViewModel, {super.key});
  final MediaViewModel viewModel;
  final FlashcardsViewModel flashcardsViewModel;

  @override
  State<MediaView> createState() => _MediaViewState();
}

class _MediaViewState extends State<MediaView> {
  final _promptController = TextEditingController();

    void _onWordTap(String word, Offset pos) {
    final translation = widget.viewModel.translationFor(word);
    showWordPopup(
      context,
      word,
      pos,
      translation,
      onAddToFlashcards: (back) => _addToFlashcards(word, back),
    );
  }

  Future<void> _addToFlashcards(String word, String back) async {
    final fvm = widget.flashcardsViewModel;
    final deckId = await showDeckPicker(context, fvm);
    if (deckId == null) return;
    fvm.addCard(deckId, word, back);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Added "$word" to ${fvm.deckById(deckId)?.title}'),
    ));
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  void _onOk() {
    widget.viewModel.submit(_promptController.text);
    _promptController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _Dropdown<String>(
                        value: vm.flag,
                        items: vm.availableFlags,
                        onChanged: vm.setFlag,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Dropdown<String>(
                        value: vm.level,
                        items: MediaViewModel.levels,
                        onChanged: vm.setLevel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Dropdown<int>(
                        value: vm.paragraphs,
                        items: MediaViewModel.paragraphCounts,
                        onChanged: vm.setParagraphs,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                               if (vm.generating)
                  SizedBox(
                    height: Theme.of(context).textTheme.headlineSmall!.fontSize! * 1.3,
                  )
                else
                  TappableText(
                    vm.title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                    onWordTap: _onWordTap,
                  ),
                const SizedBox(height: 16),
                                Expanded(
                  child: vm.generating
                      ? const Center(child: CircularProgressIndicator())
                      : vm.error != null
                          ? Center(
                              child: Text(
                                vm.error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.red),
                              ),
                            )
                          : Scrollbar(
                              child: SingleChildScrollView(
                                child: SizedBox(
                                  width: double.infinity,
                                  child: TappableText(
                                    vm.body,
                                    onWordTap: _onWordTap,
                                  ),
                                ),
                              ),
                            ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _promptController,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Prompt here',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: vm.generating ? null : _onOk,
                      child: const Text('Ok'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
/// Small bordered dropdown used by the top row.
class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final T value;
  final List<T> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          items: [
            for (final i in items)
              DropdownMenuItem(value: i, child: Text('$i')),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

/// Text where every word is tappable. Reports the word and the tap position.
class TappableText extends StatefulWidget {
  const TappableText(
    this.text, {
    super.key,
    required this.onWordTap,
    this.style,
    this.textAlign,
  });
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final void Function(String word, Offset globalPosition) onWordTap;

  @override
  State<TappableText> createState() => _TappableTextState();
}

class _TappableTextState extends State<TappableText> {
  final _recognizers = <TapGestureRecognizer>[];
  // Letters (any language), combining marks, apostrophes, hyphens.
  static final _wordPattern = RegExp(r"[\p{L}\p{M}'’-]+", unicode: true);

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  List<InlineSpan> _buildSpans() {
    _disposeRecognizers();
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _wordPattern.allMatches(widget.text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: widget.text.substring(last, m.start)));
      }
      final word = m.group(0)!;
      final recognizer = TapGestureRecognizer()
        ..onTapUp = (d) => widget.onWordTap(word, d.globalPosition);
      _recognizers.add(recognizer);
      spans.add(TextSpan(text: word, recognizer: recognizer));
      last = m.end;
    }
    if (last < widget.text.length) {
      spans.add(TextSpan(text: widget.text.substring(last)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(style: widget.style, children: _buildSpans()),
      textAlign: widget.textAlign,
    );
  }
}

/// Floating dictionary-style popup near the tapped word.
/// The transparent barrier closes it on any outside tap, and that tap
/// does not reach the widgets underneath.
void showWordPopup(
  BuildContext context,
  String word,
  Offset tap,
  Future<String?> translation, {
  required void Function(String back) onAddToFlashcards,
}) {
  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (ctx, _, __) {
      final size = MediaQuery.of(ctx).size;
      final width = size.width < 296 ? size.width - 16 : 280.0;
      final left = (tap.dx - width / 2).clamp(8.0, size.width - width - 8);
      final showBelow = tap.dy < size.height * 0.6;

      return Stack(
        children: [
          Positioned(
            left: left,
            top: showBelow ? tap.dy + 16 : null,
            bottom: showBelow ? null : size.height - tap.dy + 16,
            width: width,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              color: Theme.of(ctx).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Row 1: the clicked word
                    Text(
                      word,
                      style: Theme.of(ctx)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Divider(height: 16),
                    // Row 2: the translation from the dictionary
                    FutureBuilder<String?>(
                      future: translation,
                      builder: (_, snap) {
                        final done =
                            snap.connectionState == ConnectionState.done;
                        final result = snap.data;
                        final text = !done
                            ? 'Looking up…'
                            : snap.hasError
                                ? 'Lookup failed: ${snap.error}'
                                : result ?? 'No translation found';
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(text,
                                style: Theme.of(ctx).textTheme.bodyMedium),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                icon: const Icon(Icons.add),
                                label: const Text('Add to flashcards'),
                                onPressed: result == null
                                    ? null
                                    : () {
                                        Navigator.of(ctx).pop();
                                        onAddToFlashcards(result);
                                      },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ], // end of Column children
                ), // end of Column
              ), // end of Padding
            ), // end of Material
          ), // end of Positioned
        ],
      );
    },
  );
}