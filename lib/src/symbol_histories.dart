import 'cross_history.dart';
import 'mary_history.dart';
import 'remphan_star_history.dart';
import 'sun_history.dart';
import 'symbol_history_page.dart';
import 'trinity_history.dart';

/// Every history on the reference shelf that [SymbolHistoryPage] shows.
const symbolHistories = [
  crossHistory,
  remphanStarHistory,
  trinityHistory,
  maryHistory,
  sunHistory,
];

/// The history linked by the reference id [page], if it is one.
SymbolHistory? symbolHistoryFor(Object? page) =>
    symbolHistories.where((h) => h.page == page).firstOrNull;
