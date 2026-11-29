import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'boot_failure.dart' show appMessengerKey;
import 'element_link.dart';
import 'study_workspace.dart';
import 'verse_counts.dart';
import 'widgets/verse_text_cache.dart';

/// How many verses a shared passage carries as text. A longer one (a whole
/// long chapter, a range across chapters) is shared as its reference and
/// link, with the opening verses.
const kShareMaxVerses = 60;

/// One verse of a shared passage: its source text and its English.
typedef SharedVerse = ({int chapter, int verse, String source, String english});

/// The verses of [passage], as [kShareMaxVerses] allows, in Bible order:
/// (chapter, verse) pairs.
List<(int, int)> passageVerses(StudyPassage passage) {
  final verses = <(int, int)>[];
  for (var c = passage.chapter; c <= passage.lastChapter; c++) {
    final count = verseCount(passage.bookIndex, c) ?? 0;
    final first = passage.wholeChapter || c != passage.chapter
        ? 1
        : passage.verse;
    final last = passage.wholeChapter || c != passage.lastChapter
        ? count
        : passage.lastVerse.clamp(0, count);
    for (var v = first; v <= last; v++) {
      if (verses.length == kShareMaxVerses) return verses;
      verses.add((c, v));
    }
  }
  return verses;
}

/// The text to share for [element]: for a passage, its reference, its verses
/// in the source language and in English ([verses], from
/// [fetchSharedVerses]), and [link]; for anything else its label, detail and
/// [link]. Without [link] (copying the verses), just the reference and text.
String shareText(
  ElementRef element, {
  List<SharedVerse> verses = const [],
  Uri? link,
  bool truncated = false,
}) {
  final lines = <String>[element.label];
  if (verses.isEmpty && element.detail.isNotEmpty) lines.add(element.detail);
  if (verses.isNotEmpty) {
    final numbered = verses.length > 1;
    final chapters = verses.map((v) => v.chapter).toSet().length > 1;
    String number(SharedVerse v) => !numbered
        ? ''
        : chapters
        ? '${v.chapter}:${v.verse} '
        : '${v.verse} ';
    String block(String Function(SharedVerse) text) => [
      for (final v in verses)
        if (text(v).trim().isNotEmpty) '${number(v)}${text(v).trim()}',
    ].join('\n');
    final source = block((v) => v.source);
    final english = block((v) => v.english);
    if (source.isNotEmpty) lines.addAll(['', source]);
    if (english.isNotEmpty) lines.addAll(['', english]);
    if (truncated) lines.addAll(['', '…']);
  }
  if (link != null) lines.addAll(['', link.toString()]);
  return lines.join('\n');
}

/// The source text and English of [verses] of the book at [bookIndex], from
/// the core. Verses the core does not answer within [timeout] come back
/// empty.
Future<List<SharedVerse>> fetchSharedVerses(
  int bookIndex,
  List<(int, int)> verses, {
  VerseTextCache? cache,
  Duration timeout = const Duration(seconds: 8),
}) async {
  final texts = cache ?? VerseTextCache();
  try {
    Future<String> textOf(int c, int v, {required bool englishOnly}) async {
      final listenable = texts.textFor(
        book: bookIndex + 1,
        chapter: c,
        verse: v,
        englishOnly: englishOnly,
      );
      final data = await _settled(
        listenable,
      ).timeout(timeout, onTimeout: () => VerseTextData.missing);
      if (!englishOnly) return data.text;
      return data.translation.isNotEmpty
          ? data.translation.map((s) => s.text).join()
          : data.text;
    }

    return await Future.wait([
      for (final (c, v) in verses)
        Future.wait([
          textOf(c, v, englishOnly: false),
          textOf(c, v, englishOnly: true),
        ]).then((t) => (chapter: c, verse: v, source: t[0], english: t[1])),
    ]);
  } finally {
    if (cache == null) texts.dispose();
  }
}

Future<VerseTextData> _settled(ValueListenable<VerseTextData?> listenable) {
  final now = listenable.value;
  if (now != null) return Future.value(now);
  final done = Completer<VerseTextData>();
  void check() {
    final value = listenable.value;
    if (value != null && !done.isCompleted) done.complete(value);
  }

  listenable.addListener(check);
  return done.future.whenComplete(() => listenable.removeListener(check));
}

/// The text [shareElement] or [copyElement] gives for [element]: a
/// passage's verses fetched from the core.
Future<String> elementShareText(ElementRef element, {Uri? link}) async {
  final passage = element.knownKind == ElementKind.passage
      ? element.passage
      : null;
  if (passage == null) return shareText(element, link: link);
  final verses = passageVerses(passage);
  final count = _passageLength(passage);
  final texts = await fetchSharedVerses(passage.bookIndex, verses);
  return shareText(
    element,
    verses: texts,
    link: link,
    truncated: count > verses.length,
  );
}

int _passageLength(StudyPassage passage) {
  var total = 0;
  for (var c = passage.chapter; c <= passage.lastChapter; c++) {
    final count = verseCount(passage.bookIndex, c) ?? 0;
    final first = passage.wholeChapter || c != passage.chapter
        ? 1
        : passage.verse;
    final last = passage.wholeChapter || c != passage.lastChapter
        ? count
        : passage.lastVerse.clamp(0, count);
    if (last >= first) total += last - first + 1;
  }
  return total;
}

/// Share [element] through the platform's share sheet (WhatsApp, mail, …):
/// its text and a link that opens it in the app, or in the web app where
/// the app is not installed. [context] places the sheet's popover on iPad
/// and desktop.
Future<void> shareElement(BuildContext context, ElementRef element) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box != null && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  final link = elementLink(element);
  final text = await elementShareText(element, link: link);
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: element.label,
        sharePositionOrigin: origin,
      ),
    );
  } catch (error) {
    // No share sheet here (a desktop without one): copy instead.
    debugPrint('share failed: $error');
    await Clipboard.setData(ClipboardData(text: text));
    _tell('Copied ${element.label} and its link');
  }
}

/// Copy [element] to the clipboard: a passage's reference and verses, or
/// anything else's label and link.
Future<void> copyElement(ElementRef element) async {
  final isPassage = element.knownKind == ElementKind.passage;
  final text = await elementShareText(
    element,
    link: isPassage ? null : elementLink(element),
  );
  await Clipboard.setData(ClipboardData(text: text));
  _tell('Copied ${element.label}');
}

void _tell(String message) => appMessengerKey.currentState?.showSnackBar(
  SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
);
