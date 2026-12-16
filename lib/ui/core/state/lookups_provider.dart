import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../widgets/filters.dart';

/// Routines and exercises for the filter menus of Statistics and Reports
/// (both screens share the same cached value).
final lookupsProvider = FutureProvider.autoDispose<Lookups>((ref) {
  ref.watch(databaseRevisionProvider);
  return Lookups.load(ref.watch(routineRepositoryProvider));
});
