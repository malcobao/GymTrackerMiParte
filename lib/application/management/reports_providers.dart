import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../container.dart';
import '../models/workout_set.dart';
import '../services/reports.dart';
import '../services/statistics.dart';
import '../presentation/widgets/filters.dart';

/// The report's filters (period, routine, exercise, muscle group).
final reportsFilterProvider =
    NotifierProvider<ReportsFilterNotifier, FilterSelection>(
      ReportsFilterNotifier.new,
    );

class ReportsFilterNotifier extends Notifier<FilterSelection> {
  @override
  FilterSelection build() =>
      const FilterSelection(preset: PeriodPreset.last30Days);

  void set(FilterSelection value) => state = value;
}

/// The set records for the filters: re-read when a filter changes or the
/// database changes.
final reportRecordsProvider = FutureProvider<List<SetRecord>>((ref) async {
  ref.watch(databaseRevisionProvider);
  final filter = ref
      .watch(reportsFilterProvider)
      .toFilter(ref.watch(clockProvider)());
  return (await ref.watch(workoutRepositoryProvider).records(filter)).unwrap();
});

/// Report type, grouping and sort order.
final reportConfigProvider =
    NotifierProvider<ReportConfigNotifier, ReportConfig>(
      ReportConfigNotifier.new,
    );

class ReportConfigNotifier extends Notifier<ReportConfig> {
  @override
  ReportConfig build() => const ReportConfig();

  void setType(ReportType type) {
    // Each report type starts in its own natural order.
    state = state.copyWith(type: type, sortColumn: () => null);
  }

  void setGrouping(Grouping grouping) =>
      state = state.copyWith(grouping: grouping);

  /// Sorts by [column]. Without [ascending], tapping the current column
  /// flips the direction; a new column starts in its natural direction.
  void sortBy(ReportColumn column, {bool? ascending}) {
    final current = ref.read(reportTableProvider);
    state = state.copyWith(
      sortColumn: () => column,
      ascending:
          ascending ??
          (current.sortColumn == column
              ? !current.ascending
              : !column.isNumeric),
    );
  }
}

/// The finished report: recalculated (in memory) whenever the records or the
/// configuration change. Pure Dart in `application/services/reports.dart`.
final reportTableProvider = Provider<ReportTable>((ref) {
  final filter = ref
      .watch(reportsFilterProvider)
      .toFilter(ref.watch(clockProvider)());
  return Reports.build(
    ref.watch(reportRecordsProvider).value ?? const <SetRecord>[],
    ref.watch(reportConfigProvider).copyWith(filter: filter),
  );
});
