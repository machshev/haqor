import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'element_ref.dart';
import 'widgets/element_actions.dart';
import 'widgets/markdown_note.dart';

/// How far the sources found bear out something said of a symbol.
enum ClaimGrade {
  shown('Shown', 'An early record or object shows it.'),
  likely(
    'Likely',
    'The best reading of the evidence, though no early record says it outright.',
  ),
  possible('Possible', 'Something points to it, but no record settles it.'),
  unproven('Unproven', 'Often said; no early source was found that shows it.'),
  against('Evidence against', 'The sources found tell against it.');

  const ClaimGrade(this.label, this.meaning);

  final String label;
  final String meaning;
}

typedef SymbolClaim = ({String claim, ClaimGrade grade, String text});
typedef SymbolSection = ({String title, String text});
typedef SymbolForm = ({SymbolShape shape, String name, String note});

/// The history of one symbol or teaching: its forms, what is said of it and
/// how well that stands, the account at length, the dated witnesses and the
/// sources. Texts are Markdown, with `haqor:` links for passages.
class SymbolHistory {
  const SymbolHistory({
    required this.page,
    required this.label,
    required this.title,
    required this.summary,
    required this.intro,
    required this.forms,
    required this.claims,
    required this.sections,
    required this.witnesses,
    required this.sources,
  });

  /// The id the page is linked by ([ElementRef.reference]).
  final String page;
  final String label;
  final String title;
  final String summary;
  final String intro;
  final List<SymbolForm> forms;
  final List<SymbolClaim> claims;
  final List<SymbolSection> sections;
  final List<(String date, String what)> witnesses;
  final String sources;
}

class SymbolHistoryPage extends StatelessWidget {
  const SymbolHistoryPage(this.history, {super.key});

  final SymbolHistory history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    const gap = SizedBox(height: 28);
    return Scaffold(
      appBar: AppBar(title: Text(history.label)),
      body: SelectionArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              children: [
                Text(
                  'REFERENCE · HISTORY',
                  style: text.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  history.title,
                  style: text.headlineMedium?.copyWith(fontFamily: 'Cardo'),
                ),
                ElementActions(
                  element: ElementRef.reference(
                    page: history.page,
                    label: history.label,
                    detail: 'Reference',
                  ),
                  padding: const EdgeInsets.only(top: 4),
                ),
                const SizedBox(height: 12),
                MarkdownNote(history.intro, style: text.bodyLarge),
                gap,
                const _Heading('The forms'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 16,
                  children: [for (final form in history.forms) _Form(form)],
                ),
                gap,
                const _Heading('What is said of it'),
                const SizedBox(height: 4),
                for (final claim in history.claims) _Claim(claim),
                for (final section in history.sections) ...[
                  gap,
                  _Heading(section.title),
                  const SizedBox(height: 8),
                  MarkdownNote(section.text, style: text.bodyLarge),
                ],
                gap,
                const _Heading('The witnesses in order'),
                const SizedBox(height: 8),
                for (final (date, what) in history.witnesses)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 96,
                          child: Text(
                            date,
                            style: text.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MarkdownNote(what, style: text.bodyMedium),
                        ),
                      ],
                    ),
                  ),
                gap,
                const _Heading('Sources'),
                const SizedBox(height: 8),
                MarkdownNote(history.sources, style: text.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(fontFamily: 'Cardo'),
    ),
  );
}

class _Claim extends StatelessWidget {
  const _Claim(this.claim);

  final SymbolClaim claim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: Text(claim.claim),
      subtitle: Text(
        claim.grade.label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: switch (claim.grade) {
            ClaimGrade.shown || ClaimGrade.likely => colors.primary,
            ClaimGrade.possible => colors.tertiary,
            ClaimGrade.unproven => colors.onSurfaceVariant,
            ClaimGrade.against => colors.error,
          },
        ),
      ),
      children: [
        Text(
          claim.grade.meaning,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        MarkdownNote(claim.text, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _Form extends StatelessWidget {
  const _Form(this.form);

  final SymbolForm form;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 148,
      child: Column(
        children: [
          ExcludeSemantics(
            child: CustomPaint(
              size: const Size.square(64),
              painter: _ShapePainter(form.shape, theme.colorScheme.primary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            form.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            form.note,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

enum SymbolShape {
  stake,
  tau,
  latinCross,
  equalCross,
  ankh,
  chiRho,
  tauRho,
  pentagram,
  hexagram,
  eightPointed,
  triangle,
  threeCircles,
  hornedDisc,
  crescent,
  sunDisc,
  nimbus,
  crossNimbus,
  obelisk,
  monstrance,
}

/// The outline of [shape] in a square of side 1.
Path symbolPath(SymbolShape shape) {
  final path = Path();
  void line(double x1, double y1, double x2, double y2) => path
    ..moveTo(x1, y1)
    ..lineTo(x2, y2);
  // The loop of a rho, from the top of an upright at x = 0.5.
  void rho() {
    line(0.5, 0.05, 0.5, 0.95);
    path
      ..moveTo(0.5, 0.05)
      ..cubicTo(0.82, 0.05, 0.82, 0.4, 0.5, 0.4);
  }

  // A star polygon {points/step}, one point upward.
  void star(int points, int step) {
    Offset at(int i) {
      final angle = -math.pi / 2 + 2 * math.pi * i / points;
      return Offset(0.5 + 0.45 * math.cos(angle), 0.5 + 0.45 * math.sin(angle));
    }

    for (var i = 0; i < points; i++) {
      final from = at(i), to = at(i + step);
      line(from.dx, from.dy, to.dx, to.dy);
    }
  }

  void circle(double x, double y, double r) =>
      path.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

  // Rays about (0.5, y), from radius [from] to radius [to].
  void rays(double y, double from, double to, int count) {
    for (var i = 0; i < count; i++) {
      final angle = 2 * math.pi * i / count;
      final dx = math.cos(angle), dy = math.sin(angle);
      line(0.5 + from * dx, y + from * dy, 0.5 + to * dx, y + to * dy);
    }
  }

  switch (shape) {
    case SymbolShape.stake:
      line(0.5, 0.05, 0.5, 0.95);
    case SymbolShape.tau:
      line(0.5, 0.1, 0.5, 0.95);
      line(0.18, 0.1, 0.82, 0.1);
    case SymbolShape.latinCross:
      line(0.5, 0.05, 0.5, 0.95);
      line(0.2, 0.33, 0.8, 0.33);
    case SymbolShape.equalCross:
      line(0.5, 0.1, 0.5, 0.9);
      line(0.1, 0.5, 0.9, 0.5);
    case SymbolShape.ankh:
      line(0.5, 0.48, 0.5, 0.95);
      line(0.2, 0.48, 0.8, 0.48);
      path
        ..moveTo(0.5, 0.48)
        ..cubicTo(0.2, 0.2, 0.32, 0.05, 0.5, 0.05)
        ..cubicTo(0.68, 0.05, 0.8, 0.2, 0.5, 0.48);
    case SymbolShape.chiRho:
      rho();
      line(0.2, 0.35, 0.8, 0.85);
      line(0.8, 0.35, 0.2, 0.85);
    case SymbolShape.tauRho:
      rho();
      line(0.2, 0.55, 0.8, 0.55);
    case SymbolShape.pentagram:
      star(5, 2);
    case SymbolShape.hexagram:
      star(6, 2);
    case SymbolShape.eightPointed:
      star(8, 3);
    case SymbolShape.triangle:
      path.addPolygon(const [
        Offset(0.5, 0.1),
        Offset(0.95, 0.88),
        Offset(0.05, 0.88),
      ], true);
    case SymbolShape.threeCircles:
      circle(0.5, 0.32, 0.25);
      circle(0.34, 0.6, 0.25);
      circle(0.66, 0.6, 0.25);
    case SymbolShape.hornedDisc:
      circle(0.5, 0.38, 0.2);
      path
        ..moveTo(0.22, 0.08)
        ..cubicTo(0.02, 0.5, 0.28, 0.75, 0.5, 0.75)
        ..cubicTo(0.72, 0.75, 0.98, 0.5, 0.78, 0.08);
      line(0.5, 0.75, 0.5, 0.95);
    case SymbolShape.crescent:
      path
        ..moveTo(0.1, 0.35)
        ..cubicTo(0.15, 1, 0.85, 1, 0.9, 0.35)
        ..cubicTo(0.75, 0.75, 0.25, 0.75, 0.1, 0.35);
    case SymbolShape.sunDisc:
      circle(0.5, 0.5, 0.2);
      rays(0.5, 0.3, 0.46, 12);
    case SymbolShape.nimbus:
      circle(0.5, 0.5, 0.42);
      circle(0.5, 0.55, 0.2);
    case SymbolShape.crossNimbus:
      circle(0.5, 0.5, 0.42);
      circle(0.5, 0.55, 0.2);
      line(0.5, 0.08, 0.5, 0.35);
      line(0.08, 0.55, 0.3, 0.55);
      line(0.7, 0.55, 0.92, 0.55);
    case SymbolShape.obelisk:
      path.addPolygon(const [
        Offset(0.5, 0.04),
        Offset(0.6, 0.16),
        Offset(0.66, 0.84),
        Offset(0.34, 0.84),
        Offset(0.4, 0.16),
      ], true);
      line(0.4, 0.16, 0.6, 0.16);
      line(0.22, 0.94, 0.78, 0.94);
    case SymbolShape.monstrance:
      circle(0.5, 0.36, 0.13);
      rays(0.36, 0.2, 0.33, 12);
      line(0.5, 0.69, 0.5, 0.94);
      line(0.3, 0.94, 0.7, 0.94);
  }
  return path;
}

class _ShapePainter extends CustomPainter {
  const _ShapePainter(this.shape, this.color);

  final SymbolShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    symbolPath(
      shape,
    ).transform(Matrix4.diagonal3Values(size.width, size.height, 1).storage),
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.shape != shape || old.color != color;
}
