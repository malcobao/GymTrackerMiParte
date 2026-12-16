/// Tells the app that the database changed, after every successful write
/// (observer pattern). The repositories call [changed]; in the app the
/// callback bumps `databaseRevisionProvider` (Riverpod), and every provider
/// that reads data watches that revision, so screens kept alive in the
/// background (statistics, reports, coach) never show stale numbers.
///
/// Plain Dart on purpose: the data layer knows nothing about Flutter or
/// Riverpod, so the repositories can be tested on their own.
class DatabaseChanges {
  DatabaseChanges([this._onChanged]);

  final void Function()? _onChanged;

  void changed() => _onChanged?.call();
}
