part of 'games_page.dart';

/// A [ChoiceItem]: "who said it?", "who was whose?", "promise and
/// fulfilment", the youngest's places.
class _ChoiceItemCard extends StatelessWidget {
  const _ChoiceItemCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  String _label(ChoiceItem item, String choice) {
    final p = item.choicePassages[choice];
    return p == null
        ? choice
        : apologeticPassageLabel(p, useEnglish: useEnglishBookNames);
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
    final item = s.item!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(item.prompt, style: theme.textTheme.headlineSmall),
        if (item.quote.isNotEmpty || item.passage != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.quote.isNotEmpty)
                    Text(
                      '“${item.quote}”',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                      ),
                    ),
                  if (item.passage case final p?) ...[
                    Text(
                      apologeticPassageLabel(
                        p,
                        useEnglish: useEnglishBookNames,
                      ),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    PassageText(
                      passage: p,
                      cache: verses,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (item.choicePassages.isNotEmpty)
          Text('Where did it come true?', style: theme.textTheme.titleMedium),
        for (final c in item.choices)
          if (item.choicePassages[c] case final p?)
            _PassageChoice(
              label: _label(item, c),
              passage: p,
              verses: verses,
              onTap: s.done ? null : () => s.choose(c),
              right: s.done && c == item.answer,
              wrong: s.done && c == s.chosen && c != item.answer,
            )
          else
            _ChoiceButton(
              text: c,
              onTap: s.done ? null : () => s.choose(c),
              right: s.done && c == item.answer,
              wrong: s.done && c == s.chosen && c != item.answer,
            ),
        if (s.done)
          _Answer(
            title: s.right ? 'Right!' : 'Not quite',
            good: s.right,
            answer: _label(item, item.answer),
            note: item.note,
            passages: item.refs,
            verses: verses,
            useEnglishBookNames: useEnglishBookNames,
            action: _NextButton(session: s),
          ),
      ],
    );
  }
}

class _NextButton extends StatelessWidget {
  const _NextButton({required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: session.advance,
    child: Text(session.played >= session.total ? 'See the scores' : 'Next'),
  );
}

/// A passage to choose: its reference and the start of its English.
class _PassageChoice extends StatelessWidget {
  const _PassageChoice({
    required this.label,
    required this.passage,
    required this.verses,
    required this.onTap,
    required this.right,
    required this.wrong,
  });

  final String label;
  final PassageSpan passage;
  final VerseTextCache verses;
  final VoidCallback? onTap;
  final bool right;
  final bool wrong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = right
        ? Colors.green
        : wrong
        ? theme.colorScheme.error
        : null;
    final first = PassageSpan(
      book: passage.book,
      chapter: passage.chapter,
      verse: passage.verse,
      lastChapter: passage.chapter,
      lastVerse: passage.verse,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(12),
          backgroundColor: color?.withValues(alpha: 0.15),
          side: color == null ? null : BorderSide(color: color, width: 2),
        ),
        onPressed: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            PassageText(
              passage: first,
              cache: verses,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Put it in order": the events as the player has them, moved up and down,
/// then checked against the order they happened in: ticked, the most that
/// are in order among themselves.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.session, required this.useEnglishBookNames});

  final GameSession session;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final theme = Theme.of(context);
    final events = s.arrangement;
    final right = s.eventsInOrder;
    String refs(GameEventEntry e) => [
      for (final p in e.refs)
        apologeticPassageLabel(p, useEnglish: useEnglishBookNames),
    ].join('; ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Put them in order', style: theme.textTheme.headlineSmall),
        Text(
          'What happened first at the top.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        for (final (i, e) in events.indexed)
          Card(
            color: !s.done
                ? null
                : (s.inOrder.contains(e.key)
                      ? Colors.green.withValues(alpha: 0.18)
                      : theme.colorScheme.error.withValues(alpha: 0.12)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              child: Row(
                children: [
                  Text('${i + 1}', style: theme.textTheme.titleMedium),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(e.text, style: theme.textTheme.bodyLarge),
                  ),
                  if (!s.done) ...[
                    IconButton(
                      key: Key('up-${e.key}'),
                      tooltip: 'Earlier',
                      icon: const Icon(Icons.arrow_upward),
                      onPressed: i == 0 ? null : () => s.moveEvent(i, i - 1),
                    ),
                    IconButton(
                      key: Key('down-${e.key}'),
                      tooltip: 'Later',
                      icon: const Icon(Icons.arrow_downward),
                      onPressed: i == events.length - 1
                          ? null
                          : () => s.moveEvent(i, i + 2),
                    ),
                  ] else
                    Icon(
                      s.inOrder.contains(e.key) ? Icons.check : Icons.close,
                      color: s.inOrder.contains(e.key)
                          ? Colors.green
                          : theme.colorScheme.error,
                    ),
                ],
              ),
            ),
          ),
        if (!s.done)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: FilledButton(
              onPressed: s.checkOrder,
              child: const Text('Check the order'),
            ),
          )
        else
          Card(
            margin: const EdgeInsets.only(top: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.inOrder.length == events.length
                        ? 'All in order! ${_points(s.earned)}'
                        : '${s.inOrder.length} of ${events.length} in order · '
                              '${_points(s.earned)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: s.earned > 0
                          ? Colors.green.shade700
                          : theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('The order', style: theme.textTheme.labelLarge),
                  for (final (i, e) in right.indexed)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: '${i + 1}. ${e.text}  '),
                            TextSpan(
                              text: refs(e),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _NextButton(session: s),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// "Where in the land?": tap the map, then see how near it was.
class _MapCard extends StatelessWidget {
  const _MapCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final place = s.place!;
    final theme = Theme.of(context);
    final pin = s.pin;
    // The map fills what the question and the controls leave; the answer,
    // once shown, takes at most half and scrolls.
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(place.question, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: PlaceMap(
                fitPins: false,
                minSpan: 3,
                focus: s.done && pin != null
                    ? [pin.$2, pin.$1, place.longitude, place.latitude]
                    : s.placeBounds,
                onMapTap: s.done ? null : s.placePin,
                pins: [
                  if (pin != null)
                    MapPin(
                      latitude: pin.$1,
                      longitude: pin.$2,
                      label: 'Your guess',
                      primary: !s.done,
                    ),
                  if (s.done)
                    MapPin(
                      latitude: place.latitude,
                      longitude: place.longitude,
                      label: place.answer,
                      kind: place.kind,
                      area: place.area,
                      line: place.line,
                      highlighted: true,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!s.done) ...[
            Text(
              pin == null
                  ? 'Tap the map where it was. Pinch or use the buttons to zoom.'
                  : 'Tap again to move your guess.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: pin == null ? null : () => _confirm(s, pin),
              child: const Text("That's my answer"),
            ),
          ] else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
              child: SingleChildScrollView(
                child: _Answer(
                  title: s.distance! <= 0
                      ? 'Spot on! ${_points(s.earned)}'
                      : '${_distance(s.distance!)} off · ${_points(s.earned)}',
                  good: s.earned > 0,
                  answer: place.answer,
                  note: place.note,
                  passages: place.refs,
                  verses: verses,
                  useEnglishBookNames: useEnglishBookNames,
                  action: _NextButton(session: s),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _distance(double km) => km < 1 ? 'Under a km' : '${km.round()} km';

/// Settle the pin; for a sea without an outline, first see whether it fell
/// on water, by the map's coastlines.
Future<void> _confirm(GameSession s, (double, double) pin) async {
  final place = s.place;
  var onWater = false;
  if (place != null && place.kind == 'body of water' && place.area.isEmpty) {
    try {
      final map = await Basemap.load();
      onWater = !map.land.any((ring) => insideRings([ring], pin.$2, pin.$1));
    } catch (_) {}
  }
  s.confirmPin(onWater: onWater);
}

/// "Finish the verse": the start of a verse, and its ending among three
/// others', once their English is in.
class _FinishCard extends StatelessWidget {
  const _FinishCard({
    required this.session,
    required this.verses,
    required this.useEnglishBookNames,
  });

  final GameSession session;
  final VerseTextCache verses;
  final bool useEnglishBookNames;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final theme = Theme.of(context);
    final texts = [
      for (final p in s.finish)
        verses.textFor(
          book: p.book,
          chapter: p.chapter,
          verse: p.verse,
          englishOnly: true,
          greek: p.book >= 40,
        ),
    ];
    return ListenableBuilder(
      listenable: Listenable.merge(texts),
      builder: (context, _) {
        if (texts.any((t) => t.value == null)) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final split = [
          for (final t in texts) splitVerse(verseEnglish(t.value)),
        ];
        final own = split.first;
        final p = s.finish.first;
        final label = apologeticPassageLabel(
          p,
          useEnglish: useEnglishBookNames,
        );
        if (own == null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                verseEnglish(texts.first.value),
                style: theme.textTheme.titleLarge,
              ),
              Text('$label: too short to finish.'),
              Align(
                alignment: Alignment.centerRight,
                child: _NextButton(session: s),
              ),
            ],
          );
        }
        final endings = <String>{
          own.$2,
          for (final o in split.skip(1))
            if (o != null) o.$2,
        }.toList()..shuffle(math.Random(s.played * 31 + p.chapter));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Finish the verse', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${own.$1} …',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final e in endings)
              _ChoiceButton(
                text: '… $e',
                onTap: s.done ? null : () => s.settle(e, e == own.$2),
                right: s.done && e == own.$2,
                wrong: s.done && e == s.chosen && e != own.$2,
              ),
            if (s.done)
              _Answer(
                title: s.right ? 'Right!' : 'Not quite',
                good: s.right,
                answer: label,
                note: '',
                passages: [p],
                verses: verses,
                useEnglishBookNames: useEnglishBookNames,
                action: _NextButton(session: s),
              ),
          ],
        );
      },
    );
  }
}
