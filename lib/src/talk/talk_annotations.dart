part of 'talk_sync.dart';

// What the outline holds besides words, written into the file where the PDF
// does not show it, so that the file is the whole of the study:
//
//     ## Passover {verse="Lev 23:5"}       a section heading, and its verse
//     # Leviticus 23 {passage="Lev 23"}    a passage summary, and its range
//     <!-- haqor word {…} -->              a bookmark, before its words if any
//     <!-- haqor note -->                  the words after begin another note
//     <!-- haqor more -->                  they are more of the item above
//     <!-- haqor aside {…} -->           a heading left out of the talk, whole
//
// Words are merged without these; they are read off first, and what they say
// is then done to the study the words have made.

final _comment = RegExp(r'^<!-- haqor ([a-z]+)(?: (\{.*\}))? -->$');
final _anchored = RegExp(
  r'^(.*?)[ \t]*\{((?:verse|passage)="[^"]*"(?: reader="no")?)\}$',
);

String _commentOf(String kind, [Map<String, Object?>? data]) {
  // A comment may not hold two hyphens.
  final json = data == null
      ? ''
      : ' ${jsonEncode(data).replaceAll('--', r'-\u002d')}';
  return '<!-- haqor $kind$json -->';
}

/// A bookmark or the like read from a comment.
class _Data {
  _Data(this.kind, this.comment, this.json, this.item, this.heading);

  final String kind;
  final String comment;
  final Map<String, Object?> json;

  /// The item, for one that is known by its key.
  final Object? item;

  /// The place of the heading it is under among the file's; 0 above any.
  final int heading;

  /// The paragraph it stands before, if one follows under its heading.
  String? next;

  String? get key => switch (item) {
    null => null,
    StudyTimeline(:final id) => 'timeline-$id',
    final item => StudyItem.of(item).key,
  };
}

/// What a comment says of the paragraph after it.
class _Hint {
  _Hint({this.starts = false, this.more = false});

  final bool starts;
  final bool more;
}

String _hintKey(String title, String text) => '$title\n$text';

/// A file's text with its annotations read off.
class _Annotated {
  _Annotated._(this.document, this.titles, this.anchors, this.data, this.hints);

  factory _Annotated.read(String text) {
    final whole = TalkDocument.parse(text);
    final blocks = <String>[];
    final written = {...whole.written};
    final titles = [''];
    final anchors = <String?>[null];
    final data = <_Data>[];
    final hints = <String, _Hint>{};
    var waiting = <_Data>[];
    var starts = false, more = false;
    for (final block in whole.blocks) {
      if (_comment.firstMatch(block) case final match?) {
        final read = _read(match[1]!, block, match[2], titles.length - 1);
        if (read != null) {
          starts = read.kind == 'note';
          more = read.kind == 'more';
          if (read.kind != 'note' && read.kind != 'more') {
            data.add(read);
            waiting.add(read);
          }
          continue;
        }
      }
      if (headingLevel(block) case final level when level > 0) {
        var title = headingTitle(block);
        String? anchor;
        if (_anchored.firstMatch(title) case final match?
            when match[1]!.isNotEmpty && _anchorPassage(match[2]!) != null) {
          title = match[1]!;
          anchor = match[2];
        }
        titles.add(title);
        anchors.add(anchor);
        blocks.add(headingBlock(level, title));
        waiting = [];
      } else {
        for (final item in waiting) {
          item.next = block;
        }
        waiting = [];
        blocks.add(block);
        if (starts || more) {
          hints.putIfAbsent(
            _hintKey(titles.last, block),
            () => _Hint(starts: starts, more: more),
          );
        }
      }
      starts = more = false;
    }
    return _Annotated._(
      TalkDocument(front: whole.front, blocks: blocks, written: written),
      titles,
      anchors,
      data,
      hints,
    );
  }

  /// The words alone.
  final TalkDocument document;

  /// The file's headings, after an empty one for what comes above them.
  final List<String> titles;
  final List<String?> anchors;
  final List<_Data> data;
  final Map<String, _Hint> hints;

  /// A comment that cannot be read is left as words, so as not to lose it.
  static _Data? _read(String kind, String comment, String? text, int heading) {
    Object? json;
    try {
      json = text == null ? const <String, Object?>{} : jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final Object? item;
    switch (kind) {
      case 'note' || 'more' || 'quoted':
        item = null;
      case 'timeline':
        item = _partIn(json)?.timelines.firstOrNull;
        if (item == null) return null;
      case 'aside':
        if (_partIn(json) == null) return null;
        item = null;
      default:
        item = switch (kind) {
          'word' => StudyWord.fromJson(json),
          'commentary' when json['commentary'] is String => StudyNote.fromJson(
            json,
          ),
          'passage' => StudyPassage.fromJson(json),
          'link' => StudyLink.fromJson(json),
          'name' => StudyName.fromJson(json),
          'element' => StudyElement.fromJson(json),
          _ => null,
        };
        if (item == null) return null;
    }
    return _Data(kind, comment, json, item, heading);
  }

  /// The container each of [titles] was of when [workspace] was last synced
  /// with this very text; null if that cannot be told.
  List<String?>? containersOf(StudyWorkspace workspace) {
    final headings = workspace.talk?.headings ?? const [];
    return headings.length == titles.length - 1
        ? [null, for (final heading in headings) heading.id]
        : null;
  }

  /// The container each of [titles] is of in [made], whose talk has been made
  /// with this one: null for what is above them all. One that cannot be told
  /// is taken with the heading before it. What a heading was of in [base]
  /// it still is, whatever either side now calls it.
  List<String?> containersIn(
    StudyWorkspace made, [
    _Annotated? base,
    List<String?>? basePlaces,
  ]) {
    final found = <int, String?>{0: null};
    if (base != null && basePlaces != null) {
      for (final (i, j) in commonPlaces(
        titles.sublist(1),
        base.titles.sublist(1),
      )) {
        final id = basePlaces[j + 1];
        if (id != null && made.hasContainer(id)) found[i + 1] = id;
      }
    }
    final rest = [
      for (var i = 1; i < titles.length; i++)
        if (!found.containsKey(i)) i,
    ];
    final ids = [
      for (final heading in made.talk!.headings)
        if (!found.containsValue(heading.id)) heading.id,
    ];
    final names = [for (final id in ids) _titleOf(made, id)];
    final kept = commonPlaces([for (final i in rest) titles[i]], names);
    final edges = [(-1, -1), ...kept, (rest.length, ids.length)];
    for (var e = 0; e + 1 < edges.length; e++) {
      final (a, b) = edges[e];
      final (c, d) = edges[e + 1];
      if (a >= 0) found[rest[a]] = ids[b];
      if (c - a == d - b) {
        for (var n = 1; n < c - a; n++) {
          found[rest[a + n]] = ids[b + n];
        }
      }
    }
    final result = <String?>[];
    for (var i = 0; i < titles.length; i++) {
      result.add(found.containsKey(i) ? found[i] : result.last);
    }
    return result;
  }
}

/// A container's name as a heading reads back.
String _titleOf(StudyWorkspace workspace, String id) {
  final title = headingTitle(
    '# ${workspace.containerName(id)!.replaceAll(RegExp(r'\s*\n\s*'), ' ')}',
  );
  return title.isEmpty ? 'Untitled' : title;
}

// --- writing -----------------------------------------------------------------

String _anchorOf(StudySection section, StudyWorkspace workspace) {
  final reader = section.showInReader ? '' : ' reader="no"';
  if (section.range case final range?) {
    return 'passage="${range.englishReference}"$reader';
  }
  final book = workspace.summaryOf(section)!.bookIndex!;
  return 'verse="${StudyPassage(bookIndex: book, chapter: section.chapter, verse: section.verse).englishReference}"$reader';
}

/// The passage an anchor names: for `verse`, one verse.
StudyPassage? _anchorPassage(String anchor) {
  final match = RegExp(r'^(verse|passage)="([^"]*)"').firstMatch(anchor)!;
  final passage = _passageLed('**${match[2]}**');
  if (passage == null || match[1] == 'passage') return passage;
  return passage.wholeChapter || passage.endVerse != null ? null : passage;
}

Map<String, Object?> _without(Map<String, Object?> json, Set<String> keys) => {
  for (final MapEntry(:key, :value) in json.entries)
    if (!keys.contains(key)) key: value,
};

const _placeKeys = {'group', 'order', 'note'};

/// The comment that says of [item] what its words do not, if anything.
String? _dataOf(StudyWorkspace workspace, Object item) {
  switch (item) {
    case StudyPassage(isQuoted: true):
      final data = {
        if (item.highlightEnabled) 'highlight': true,
        if (item.colorValue != defaultStudyPassageColorValue)
          'color': item.colorValue,
      };
      return data.isEmpty ? null : _commentOf('quoted', data);
    case StudyPassage():
      final plain =
          !(workspace.talk?.omitted ??
                  _readingIn(workspace, _newFront(workspace)))
              .contains(StudyItem.of(item).key) &&
          item.highlightEnabled &&
          item.colorValue == defaultStudyPassageColorValue &&
          !item.isPhrase &&
          item.extra.isEmpty &&
          // Its words tell it only by its reference.
          workspace.passages
                  .where(
                    (p) =>
                        !p.isQuoted &&
                        p.englishReference == item.englishReference,
                  )
                  .length ==
              1;
      return plain
          ? null
          : _commentOf('passage', _without(item.toJson(), _placeKeys));
    case StudyWord():
      return _commentOf('word', _without(item.toJson(), _placeKeys));
    case StudyLink():
      return _commentOf('link', _without(item.toJson(), _placeKeys));
    case StudyName():
      // Its number is this device's database's own.
      return _commentOf(
        'name',
        _without(item.toJson(), const {..._placeKeys, 'id'}),
      );
    case StudyElement():
      return _commentOf('element', _without(item.toJson(), _placeKeys));
    case StudyNote(commentaryId: _?):
      return _commentOf('commentary', _without(item.toJson(), _placeKeys));
    case StudyTimeline():
      return _commentOf('timeline', _timelineJson(workspace, item));
    default:
      return null;
  }
}

/// The ids of the container [root] and every one within it, but those of
/// [except] and what is in them.
Set<String> _idsWithin(
  StudyWorkspace workspace,
  String root, [
  Set<String> except = const {},
]) {
  final ids = {root};
  for (var size = 0; size != ids.length;) {
    size = ids.length;
    ids.addAll([
      for (final g in workspace.groups)
        if (ids.contains(g.parentId) && !except.contains(g.id)) g.id,
      for (final s in workspace.sections)
        if (ids.contains(s.parentId) && !except.contains(s.id)) s.id,
      for (final t in workspace.timelines)
        if (ids.contains(t.parentId) && !except.contains(t.id)) t.id,
    ]);
  }
  return ids;
}

/// [workspace] with only what the container [root] is and holds, or only the
/// rest.
StudyWorkspace _partOf(
  StudyWorkspace workspace,
  String root, {
  required bool within,
  Set<String> except = const {},
}) {
  final ids = _idsWithin(workspace, root, except);
  bool held(String? parent) => ids.contains(parent) == within;
  bool is_(String id) => ids.contains(id) == within;
  final part = workspace.copyWith(
    groups: [
      for (final g in workspace.groups)
        if (is_(g.id))
          if (within && g.id == root)
            g.copyWith(parentId: () => null, order: 0)
          else
            g,
    ],
    sections: [
      for (final s in workspace.sections)
        if (is_(s.id))
          if (within && s.id == root)
            s.copyWith(parentId: () => null, order: 0)
          else
            s,
    ],

    timelines: [
      for (final t in workspace.timelines)
        if (is_(t.id))
          if (within && t.id == root)
            t.copyWith(parentId: () => null, order: 0)
          else
            t,
    ],
    timelineEntries: workspace.timelineEntries
        .where((e) => held(e.timelineId))
        .toList(),
    passages: workspace.passages.where((p) => held(p.groupId)).toList(),
    words: workspace.words.where((w) => held(w.groupId)).toList(),
    notes: workspace.notes.where((n) => held(n.groupId)).toList(),
    links: workspace.links.where((l) => held(l.groupId)).toList(),
    names: workspace.names.where((n) => held(n.groupId)).toList(),
    elements: workspace.elements.where((e) => held(e.groupId)).toList(),
  );
  if (!within) return part;
  // Numbered anew, so that it reads the same whatever was taken out before.
  return ids.fold(part, (part, id) => part.arrangeItems(id, part.itemsIn(id)));
}

Map<String, Object?> _partJson(StudyWorkspace part) => {
  for (final MapEntry(:key, :value) in part.toJson().entries)
    if (value is List && value.isNotEmpty) key: value,
};

Map<String, Object?> _timelineJson(
  StudyWorkspace workspace,
  StudyTimeline timeline,
) {
  final part = _partOf(workspace, timeline.id, within: true);
  // The timeline itself first, by which the comment is known.
  return {
    'root': timeline.id,
    ..._partJson(
      part.copyWith(
        timelines: [
          ...part.timelines.where((t) => t.id == timeline.id),
          ...part.timelines.where((t) => t.id != timeline.id),
        ],
      ),
    ),
  };
}

/// What a timeline's comment holds, or an aside's: nothing not within its
/// root, and null if the root itself is not there.
StudyWorkspace? _partIn(Map<String, Object?> json) {
  final root = json['root'];
  // Only for its events, which it settles in their timelines.
  final whole = StudyWorkspace.fromJson({...json, 'id': 't', 'name': 't'});
  if (root is! String || whole == null) return null;
  List<T> all<T extends Object>(String key, T? Function(Object?) read) =>
      json[key] is List
      ? (json[key] as List).map(read).whereType<T>().toList()
      : [];
  // Read singly: a heading's summary may be elsewhere in the file.
  final part = StudyWorkspace(
    id: 't',
    name: 't',
    groups: all('groups', StudyGroup.fromJson),
    sections: all('sections', StudySection.fromJson),
    timelines: all('timelines', StudyTimeline.fromJson),
    timelineEntries: whole.timelineEntries,
    passages: all('passages', StudyPassage.fromJson),
    words: all('words', StudyWord.fromJson),
    notes: all('notes', StudyNote.fromJson),
    links: all('links', StudyLink.fromJson),
    names: all('names', StudyName.fromJson),
    elements: all('elements', StudyElement.fromJson),
  );
  return part.hasContainer(root) ? _partOf(part, root, within: true) : null;
}

/// The whole text of the file for [workspace].
String _annotatedText(StudyWorkspace workspace) {
  final app = _render(workspace);
  final inTalk = {for (final heading in app.headings) ?heading.id};
  final leads = {
    for (final item in _itemsByKey(workspace).values) ?_lead(item),
  };
  // Whether a note's paragraph might be read as a bookmark's.
  bool ambiguous(String block) =>
      _passageLed(block) != null ||
      leads.any((lead) => block == lead || block.startsWith('$lead '));
  final chunks = <String>[if (app.front.isNotEmpty) app.front];
  // Comments keep to lines of their own, one under another.
  var commenting = false;
  void comment(String text) {
    if (commenting) {
      chunks.last += '\n$text';
    } else {
      chunks.add(text);
    }
    commenting = true;
  }

  void words(String block) {
    chunks.add(app.written[block] ?? fileForm(block));
    commenting = false;
  }

  void container(String? id) {
    final own = [
      for (final block in app.owned[id]!)
        if (block.owner == _ownNote) block.text,
    ];
    for (final block in own) {
      if (ambiguous(block)) comment(_commentOf('more'));
      words(block);
    }
    // Whether words here would be read as more of the note before them.
    var open = workspace.sectionById(id) != null;
    var place = 0;
    final asides = <String>[];
    for (final item in workspace.itemsIn(id)) {
      if (_isContainer(item)) {
        final here = _TalkSync._containerId(item)!;
        if (app.headings.every((heading) => heading.id != here)) {
          asides.add(
            _commentOf('aside', {
              'root': here,
              'at': place,
              ..._partJson(
                _partOf(workspace, here, within: true, except: inTalk),
              ),
            }),
          );
        }
        place++;
        continue;
      }

      final value = item.value;
      final blocks = [
        for (final block in app.owned[id]!)
          if (block.owner == item.key) block.text,
      ];
      if (_dataOf(workspace, value) case final data?) comment(data);
      if (blocks.isEmpty) continue;
      if (value is StudyNote && value.commentaryId == null) {
        for (final (n, block) in blocks.indexed) {
          if (n == 0 && (open || ambiguous(block))) {
            comment(_commentOf('note'));
          } else if (n > 0 && ambiguous(block)) {
            comment(_commentOf('more'));
          }
          words(block);
        }

        open = true;
      } else {
        for (final (n, block) in blocks.indexed) {
          if (n > 0 && value is! StudyNote) comment(_commentOf('more'));
          words(block);
        }
        open = false;
      }
    }
    asides.forEach(comment);
  }

  container(null);
  for (final heading in app.headings) {
    // One still inside a note has no container until the talk is taken in.
    final id = heading.id;
    if (id == null) continue;
    final section = workspace.sectionById(id);
    final anchor = section == null ? '' : ' {${_anchorOf(section, workspace)}}';
    chunks.add(
      '${headingBlock(heading.level, _titleOf(workspace, id))}$anchor',
    );
    commenting = false;
    container(id);
  }
  return '${chunks.join('\n\n')}\n';
}

// --- reading -----------------------------------------------------------------

Map<String, Object> _itemsByKey(StudyWorkspace workspace) => {
  for (final item in [
    ...workspace.passages,
    ...workspace.words,
    ...workspace.notes,
    ...workspace.links,
    ...workspace.names,
    ...workspace.elements,
  ])
    StudyItem.of(item).key: item,
  for (final timeline in workspace.timelines)
    'timeline-${timeline.id}': timeline,
};

String? _containerOf(Object item) => switch (item) {
  StudyTimeline(:final parentId) => parentId,
  _ => StudyItem.of(item).groupId,
};

/// [item], read from a comment, in the place and with the note of [like].
Object _inPlaceOf(Object item, Object like) => switch ((item, like)) {
  (final StudyPassage a, final StudyPassage b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
    note: b.note,
  ),
  (final StudyWord a, final StudyWord b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
    note: b.note,
  ),
  (final StudyLink a, final StudyLink b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
    note: b.note,
  ),
  (final StudyName a, final StudyName b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
    note: b.note,
  ),
  (final StudyNote a, final StudyNote b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
  ),
  (final StudyElement a, final StudyElement b) => a.copyWith(
    groupId: () => b.groupId,
    order: b.order,
    note: b.note,
  ),
  _ => like,
};

StudyWorkspace _removed(StudyWorkspace workspace, Object item) =>
    switch (item) {
      StudyPassage() => workspace.removePassage(item),
      StudyWord() => workspace.removeWord(item),
      StudyLink() => workspace.removeLink(item),
      StudyName() => workspace.removeName(item),
      StudyNote() => workspace.removeNote(item),
      StudyElement() => workspace.removeElement(item.ref),
      StudyTimeline() => _partOf(workspace, item.id, within: false),
      _ => workspace,
    };

/// The bookmarks [file] has that [workspace] has not, and did not take out
/// since [base]: for words led by them to be known as theirs.
Map<String, Object> _looseIn(
  StudyWorkspace workspace,
  _Annotated file,
  _Annotated? base,
) {
  final had = _itemsByKey(workspace);
  final before = {for (final data in base?.data ?? const <_Data>[]) data.key};
  return {
    for (final data in file.data)
      if (data.item case final item? when item is! StudyTimeline)
        if (!had.containsKey(data.key) && !before.contains(data.key))
          data.key!: item,
  };
}

/// [made], the study the words of [file] have made of [was], with what its
/// annotations say done to it as well.
StudyWorkspace _annotate(
  StudyWorkspace was,
  StudyWorkspace made,
  _Annotated file,
  _Annotated? base,
) {
  final basePlaces = base?.containersOf(was) ?? base?.containersIn(made);
  final containers = file.containersIn(made, base, basePlaces);
  var updated = made;
  final asides = {
    for (final data in base?.data ?? const <_Data>[])
      if (data.kind == 'aside') data.json['root'],
  };
  final omitted = {...updated.talk!.omitted};
  for (final data in file.data) {
    final root = data.json['root'];
    if (data.kind != 'aside' || asides.contains(root)) continue;
    final part = _partIn(data.json)!;
    final more = _added(
      updated,
      part,
      root as String,
      containers[data.heading],
    );
    if (more == null) continue;
    omitted.addAll(_idsWithin(part, root));
    updated = _amongContainers(
      more,
      root,
      containers[data.heading],
      data.json['at'],
    );
  }
  updated = _headed(_anchor(was, updated, file, containers, base, basePlaces));

  // Comments all gone were taken out by something that did not know them.
  final cleared = file.data.isEmpty && (base?.data.isNotEmpty ?? false);
  if (!cleared) {
    final had = _itemsByKey(was);
    String? ofApp(String key) =>
        had[key] == null ? null : _dataOf(was, had[key]!);
    final before = {
      for (final data in base?.data ?? const <_Data>[]) ?data.key: data,
    };
    final baseComments = {
      for (final data in base?.data ?? const []) data.comment,
    };
    for (final data in file.data) {
      if (data.kind == 'aside') continue;
      final container = containers[data.heading];
      final key = data.key;
      if (key == null) {
        // How a quotation is shown.
        if (base != null && baseComments.contains(data.comment)) continue;
        final quoted = updated
            .itemsIn(container)
            .map((item) => item.value)
            .whereType<StudyPassage>()
            .where((p) => p.isQuoted && _itemBlocks(p).first == data.next)
            .firstOrNull;
        if (quoted == null) continue;
        updated = updated.putPassage(
          quoted.copyWith(
            highlightEnabled: data.json['highlight'] == true,
            colorValue: data.json['color'] is int
                ? data.json['color'] as int
                : null,
          ),
        );
        continue;
      }
      final old = before[key];
      final now = _itemsByKey(updated)[key];
      if (now == null) {
        // Taken out of the app since.
        if (old != null) continue;
        updated = _insert(updated, data, container);
        if (data.item is StudyPassage) omitted.add(key);
        continue;
      }
      if (old == null) continue;
      if (old.comment != data.comment && ofApp(key) == old.comment) {
        updated = now is StudyTimeline
            ? _insert(
                _removed(updated, now),
                data,
                updated.hasContainer(now.parentId ?? '') ? now.parentId : null,
              )
            : _TalkSync._put(updated, _inPlaceOf(data.item!, now));
      }
      final from = basePlaces![old.heading];
      if (from != container &&
          _containerOf(now) == from &&
          now is! StudyTimeline &&
          _bare(updated, omitted, now)) {
        updated = _placed(updated, StudyItem.of(now), container, data.next);
      }
    }
    final after = {for (final data in file.data) data.key};
    final inTalk = {null, for (final h in updated.talk!.headings) h.id};
    for (final MapEntry(:key, value: old) in before.entries) {
      final now = _itemsByKey(updated)[key];
      if (after.contains(key) || now == null || ofApp(key) != old.comment) {
        continue;
      }
      // What a heading left out of the talk holds stays with it.
      if (!inTalk.contains(_containerOf(had[key]!))) continue;
      if (_bare(updated, omitted, now)) updated = _removed(updated, now);
    }
    omitted.removeWhere(
      (key) =>
          key.startsWith('passage-') && !_itemsByKey(updated).containsKey(key),
    );
  }
  updated = updated.copyWith(
    talk: StudyTalk(
      text: updated.talk!.text,
      headings: updated.talk!.headings,
      omitted: omitted,
    ),
  );
  return _resettled(updated);
}

/// Whether [item] has no words in the talk, only its comment.
bool _bare(StudyWorkspace workspace, Set<String> omitted, Object item) =>
    item is StudyTimeline ||
    _itemBlocks(item).isEmpty ||
    (omitted.contains(StudyItem.of(item).key) && _noteOf(item).trim().isEmpty);

StudyWorkspace _insert(
  StudyWorkspace workspace,
  _Data data,
  String? container,
) {
  final item = data.item!;
  if (item is! StudyTimeline) {
    return _placed(
      _TalkSync._put(workspace, item),
      StudyItem.of(item),
      container,
      data.next,
    );
  }
  final part = _partIn(data.json)!;
  final added = _added(workspace, part, item.id, container);
  if (added == null) return workspace;
  final placed = added
      .itemsIn(container)
      .firstWhere((i) => i.key == 'timeline-${item.id}');
  return _placed(added, placed, container, data.next);
}

/// [workspace] with [part] in it, its [root] put in [container]; null if any
/// container of it is there already.
StudyWorkspace? _added(
  StudyWorkspace workspace,
  StudyWorkspace part,
  String root,
  String? container,
) {
  if (_idsWithin(part, root).any(workspace.hasContainer)) return null;
  final had = _itemsByKey(workspace);
  bool fresh(Object value) => !had.containsKey(StudyItem.of(value).key);
  return workspace.copyWith(
    groups: [
      ...workspace.groups,
      for (final g in part.groups)
        g.id == root ? g.copyWith(parentId: () => container) : g,
    ],
    sections: [
      ...workspace.sections,
      for (final s in part.sections)
        s.id == root ? s.copyWith(parentId: () => container) : s,
    ],
    timelines: [
      ...workspace.timelines,
      for (final t in part.timelines)
        t.id == root ? t.copyWith(parentId: () => container) : t,
    ],
    timelineEntries: [...workspace.timelineEntries, ...part.timelineEntries],
    passages: [...workspace.passages, ...part.passages.where(fresh)],
    words: [...workspace.words, ...part.words.where(fresh)],
    notes: [...workspace.notes, ...part.notes.where(fresh)],
    links: [...workspace.links, ...part.links.where(fresh)],
    names: [...workspace.names, ...part.names.where(fresh)],
    elements: [...workspace.elements, ...part.elements.where(fresh)],
  );
}

/// [workspace] with the group or section [id] the [at]th of those in
/// [container].
StudyWorkspace _amongContainers(
  StudyWorkspace workspace,
  String id,
  String? container,
  Object? at,
) {
  final items = workspace.itemsIn(container);
  final item = items.firstWhere((i) => _TalkSync._containerId(i) == id);
  final others = [...items]..remove(item);
  final holding = [
    for (final (n, other) in others.indexed)
      if (_isContainer(other)) n,
  ];
  final place = at is int && at >= 0 && at < holding.length
      ? holding[at]
      : others.length;
  return workspace.arrangeItems(container, others..insert(place, item));
}

/// [workspace] with any section heading that has no summary over it a group:
/// its place in the file did not come with it.
StudyWorkspace _headed(StudyWorkspace workspace) {
  final loose = [
    for (final section in workspace.sections)
      if (workspace.summaryOf(section) == null) section,
  ];
  if (loose.isEmpty) return workspace;
  return workspace.copyWith(
    sections: [
      for (final section in workspace.sections)
        if (!loose.contains(section)) section,
    ],
    groups: [
      ...workspace.groups,
      for (final section in loose)
        StudyGroup(
          id: section.id,
          name: section.title,
          parentId: section.parentId,
          order: section.order,
        ),
    ],
    notes: [
      ...workspace.notes,
      for (final section in loose)
        if (section.note.trim().isNotEmpty)
          StudyNote(
            id: '${section.id}-note',
            text: section.note,
            groupId: section.id,
            order: -1,
          ),
    ],
  );
}

/// [item] put in [container] before the item whose words [next] is, or after
/// all but the groups and headings there.
StudyWorkspace _placed(
  StudyWorkspace workspace,
  StudyItem item,
  String? container,
  String? next,
) {
  // As it now stands: put in the study, it was given a place of its own.
  item = switch (_itemsByKey(workspace)[item.key]) {
    null || StudyTimeline() => item,
    final now => StudyItem.of(now),
  };
  final others = [
    for (final other in workspace.itemsIn(container))
      if (other.key != item.key) other,
  ];
  var at = next == null
      ? -1
      : others.indexWhere(
          (other) =>
              !_isContainer(other) && _itemBlocks(other.value).contains(next),
        );
  if (at < 0) at = others.indexWhere(_isContainer);
  if (at < 0) at = others.length;
  return workspace.arrangeItems(container, [...others]..insert(at, item));
}

/// Makes sections of the headings [file] gives a verse or passage, and moves
/// those it has given another.
StudyWorkspace _anchor(
  StudyWorkspace was,
  StudyWorkspace made,
  _Annotated file,
  List<String?> containers,
  _Annotated? base,
  List<String?>? basePlaces,
) {
  var updated = made;
  final before = <String, String?>{
    for (final (i, id) in (basePlaces ?? const <String?>[]).indexed)
      ?id: base!.anchors[i],
  };
  for (final summaries in [true, false]) {
    for (final (i, anchor) in file.anchors.indexed) {
      final id = containers[i];
      if (anchor == null || id == null) continue;
      final passage = _anchorPassage(anchor)!;
      if (anchor.startsWith('passage') != summaries) continue;
      StudySection like(StudySection section) => StudySection(
        id: section.id,
        title: section.title,
        bookIndex: summaries ? passage.bookIndex : null,
        chapter: passage.chapter,
        verse: passage.verse,
        wholeChapter: passage.wholeChapter,
        endChapter: passage.endChapter,
        endVerse: passage.endVerse,
        note: section.note,
        parentId: section.parentId,
        showInReader: !anchor.endsWith('reader="no"'),
        order: section.order,
        extra: section.extra,
      );
      if (updated.sectionById(id) case final section?) {
        final old = before[id];
        if (old == null ||
            old == anchor ||
            section.isSummary != summaries ||
            _anchorOf(section, updated) != old) {
          continue;
        }
        final moved = like(section);
        if (!summaries &&
            updated.summaryOf(section)!.bookIndex != passage.bookIndex) {
          continue;
        }
        if (updated.sectionProblem(moved) == null) {
          updated = updated.putSection(moved);
        }
        continue;
      }
      final group = updated.groupById(id);
      // A group the app has had is made a heading only if the file now says so.
      if (group == null ||
          (was.groupById(id) != null && (base == null || before[id] != null))) {
        continue;
      }
      final above = <String>[
        for (
          String? at = group.parentId;
          at != null;
          at = updated.containerParent(at)
        )
          at,
      ];
      final String? parent;
      if (summaries) {
        parent = above.where((id) => updated.groupById(id) != null).firstOrNull;
      } else {
        final start = (chapter: passage.chapter, verse: passage.verse);
        final beneath = _idsWithin(updated, id);
        bool fits(String id) {
          final section = updated.sectionById(id);
          return section != null &&
              !beneath.contains(id) &&
              updated.summaryOf(section)?.bookIndex == passage.bookIndex &&
              updated.canPlaceHeading(id, start);
        }

        // Under the heading above it, or any summary of its passage.
        parent =
            above.where(fits).firstOrNull ??
            updated.sections
                .where((s) => s.isSummary)
                .map((s) => s.id)
                .where(fits)
                .firstOrNull;
        if (parent == null) continue;
      }
      // The first words under a section are its own.
      final first = updated
          .itemsIn(id)
          .where((item) => !_isContainer(item))
          .map((item) => item.value)
          .where((value) => _itemBlocks(value).isNotEmpty)
          .firstOrNull;
      final own =
          first is StudyNote &&
              first.commentaryId == null &&
              !(file
                      .hints[_hintKey(file.titles[i], _itemBlocks(first).first)]
                      ?.starts ??
                  false)
          ? first
          : null;
      final section = like(
        StudySection(
          id: id,
          title: group.name,
          chapter: 1,
          verse: 1,
          note: own?.text ?? '',
          parentId: parent,
          order: group.order,
          extra: group.extra,
        ),
      );
      if (!section.isValid) continue;
      updated = updated.copyWith(
        groups: updated.groups.where((g) => g.id != id).toList(),
        sections: [...updated.sections, section],
        notes: own == null
            ? null
            : updated.notes.where((n) => n.id != own.id).toList(),
      );
    }
  }
  return updated;
}

/// [workspace] with its talk's headings as they now stand in the outline.
StudyWorkspace _resettled(StudyWorkspace workspace) {
  final talk = workspace.talk!;
  workspace = _arranged(workspace, [for (final h in talk.headings) h.id]);
  final places = <String?, List<String>>{};
  return workspace.copyWith(
    talk: StudyTalk(
      text: talk.text,
      headings: [
        for (final heading in talk.headings)
          if (workspace.containerParent(heading.id) case final parent)
            StudyTalkHeading(
              id: heading.id,
              level: heading.level,
              parentId: parent,
              index: (places[parent] ??= _containersIn(
                workspace,
                parent,
              )).indexOf(heading.id),
            ),
      ],
      omitted: talk.omitted,
    ),
  );
}
