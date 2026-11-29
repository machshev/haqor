import 'package:flutter/foundation.dart';

import 'commentary.dart';

/// What can be done with a commentary note from its menu.
enum CommentaryAction { edit, linkNote, addToStudy, delete }

/// What the app can do with any element, wherever it is shown: open it,
/// bookmark it in the active study, write commentary on it or link it to a
/// note already written. The reader provides it ([elementHub]), so a page of
/// prophecies, finds, names, words, doctrine or reference cards offers the
/// same actions without each being handed them.
class ElementHub {
  ElementHub({
    required this.commentary,
    required this.changes,
    required this.useEnglishBookNames,
    required this.open,
    required this.isInStudy,
    required this.toggleStudy,
    required this.addCommentary,
    required this.linkCommentary,
    required this.onCommentaryAction,
    this.studyName,
  });

  final CommentaryStore commentary;

  /// Notifies when the commentary or the active study changes.
  final Listenable changes;
  final bool Function() useEnglishBookNames;

  /// Show the element: a passage in the reader, anything else on its page.
  final void Function(ElementRef element) open;

  /// Whether the element is bookmarked in the active study.
  final bool Function(ElementRef element) isInStudy;

  /// Bookmark the element in the active study (making one if need be), or
  /// remove it when it is there: true when it ends up bookmarked.
  final Future<bool> Function(ElementRef element) toggleStudy;

  /// The active study's name, if there is one.
  final String? Function()? studyName;

  /// Write a commentary note on the element: whether one was written.
  final Future<bool> Function(ElementRef element) addCommentary;

  /// Link the element to a note already written: whether it was linked.
  final Future<bool> Function(ElementRef element) linkCommentary;

  final void Function(CommentaryNote note, CommentaryAction action)
  onCommentaryAction;

  /// The notes on [element]; for a word, those on its root or on that form.
  List<CommentaryNote> notesOn(ElementRef element) {
    final word = element.knownKind == ElementKind.word ? element.word : null;
    if (word == null) return commentary.notesOnElement(element);
    return commentary.notesOnWord(
      root: word.root,
      surface: word.surface,
      language: word.language,
    );
  }
}

/// The hub of the reader showing, or null where there is none (in tests of
/// a single page, say), in which case pages leave the actions out.
final elementHub = ValueNotifier<ElementHub?>(null);
