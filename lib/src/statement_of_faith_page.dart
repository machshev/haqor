import 'package:flutter/material.dart';

import 'basis_references.dart';
import 'commentary_links.dart';
import 'statement_of_faith.dart';
import 'study_workspace.dart';
import 'widgets/element_actions.dart';
import 'widgets/markdown_note.dart';

/// The passages [references] names, in the numbering Haqor opens them by
/// ([hebrewNumbering]).
List<BasisReference> faithReferences(String references) => [
  for (final ref in basisReferences(references))
    (start: ref.start, end: ref.end, passage: _hebrewNumbered(ref.passage)),
];

StudyPassage _hebrewNumbered(StudyPassage p) {
  final hebrew = hebrewNumbering[(p.bookIndex, p.chapter, p.verse)];
  if (hebrew == null) return p;
  final (chapter, verse) = hebrew;
  final end = p.endVerse;
  return StudyPassage(
    bookIndex: p.bookIndex,
    chapter: chapter,
    verse: verse,
    endVerse: end == null ? null : end + verse - p.verse,
  );
}

/// [references] ("Isaiah 40:13–25; 43:10–12") as Markdown, each passage a
/// link.
String linkedFaithReferences(String references) {
  var linked = references;
  for (final ref in faithReferences(references).reversed) {
    linked = linked.replaceRange(
      ref.start,
      ref.end,
      elementLinkMarkdown(
        ElementRef.passage(ref.passage),
        reference: references.substring(ref.start, ref.end),
      ),
    );
  }
  return linked;
}

/// The Christadelphian statement of faith, its proof texts linked.
class StatementOfFaithPage extends StatelessWidget {
  const StatementOfFaithPage({super.key});

  /// The id the page is linked by ([ElementRef.reference]).
  static const page = 'statement-of-faith';
  static const label = 'Christadelphian statement of faith';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    const gap = SizedBox(height: 28);
    Widget heading(String title) => Semantics(
      header: true,
      child: Text(
        title,
        style: text.headlineSmall?.copyWith(fontFamily: 'Cardo'),
      ),
    );
    Widget references(String refs) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: MarkdownNote(linkedFaithReferences(refs), style: text.bodyMedium),
    );
    Widget clause(FaithClause clause) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            clause.number,
            style: text.labelLarge?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 2),
          Text(clause.text, style: text.bodyLarge),
          if (clause.references.isNotEmpty) references(clause.references),
        ],
      ),
    );
    Widget numbered(int number, String line, [String refs = '']) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            child: Text(
              '$number',
              style: text.bodyLarge?.copyWith(color: theme.colorScheme.primary),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line, style: text.bodyLarge),
                if (refs.isNotEmpty) references(refs),
              ],
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Statement of faith')),
      body: SelectionArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              children: [
                Text(
                  'REFERENCE · FAITH',
                  style: text.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The Birmingham Amended Statement of Faith',
                  style: text.headlineMedium?.copyWith(fontFamily: 'Cardo'),
                ),
                ElementActions(
                  element: ElementRef.reference(
                    page: page,
                    label: label,
                    detail: 'Reference',
                  ),
                  padding: const EdgeInsets.only(top: 4),
                ),
                const SizedBox(height: 12),
                MarkdownNote(statementOfFaithIntro, style: text.bodyLarge),
                gap,
                heading('Truth to be received'),
                for (final c in faithClauses) clause(c),
                gap,
                heading('Doctrines to be rejected'),
                const SizedBox(height: 8),
                for (final (i, doctrine) in rejectedDoctrines.indexed)
                  numbered(i + 1, doctrine),
                gap,
                heading('The commandments of Christ'),
                const SizedBox(height: 8),
                for (final (i, c) in commandmentsOfChrist.indexed)
                  numbered(i + 1, c.text, c.references),
                gap,
                heading('Sources'),
                const SizedBox(height: 8),
                MarkdownNote(statementOfFaithSources, style: text.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
