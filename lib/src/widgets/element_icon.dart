import 'package:flutter/material.dart';

import '../element_ref.dart';

/// The icon an element shows beside its label.
IconData elementIcon(ElementRef element) => switch (element.knownKind) {
  ElementKind.passage => Icons.menu_book_outlined,
  ElementKind.word => Icons.translate,
  ElementKind.name => switch (element.data['nameKind']) {
    'place' => Icons.place_outlined,
    'person' => Icons.person_outline,
    // Not yet known (a link does not say): neither.
    _ => Icons.badge_outlined,
  },
  ElementKind.prophecy => Icons.auto_awesome_outlined,
  ElementKind.find => Icons.account_balance_outlined,
  ElementKind.doctrine => Icons.lightbulb_outline,
  ElementKind.cognate => Icons.compare_arrows,
  ElementKind.link => Icons.format_quote_outlined,
  ElementKind.reference => Icons.school_outlined,
  ElementKind.event => Icons.event_outlined,
  ElementKind.journey => Icons.route_outlined,
  ElementKind.sequence => Icons.account_tree_outlined,
  ElementKind.outline => Icons.list_alt,
  ElementKind.apologetics => Icons.balance_outlined,
  ElementKind.idiom => Icons.format_quote_outlined,
  ElementKind.walkthrough => Icons.view_in_ar_outlined,
  ElementKind.walkItem => Icons.threed_rotation,
  ElementKind.parallel => Icons.view_column_outlined,
  ElementKind.commentary => Icons.comment_outlined,
  ElementKind.study => Icons.folder_outlined,
  null => Icons.label_outline,
};
