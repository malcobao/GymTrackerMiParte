// Prints the INSERT statements of the exercise catalog for a migration.
// Run: dart run tool/catalog_sql.dart (used once for migration 3; a released
// migration is never regenerated).
// ignore_for_file: avoid_print
import 'package:gym_tracker/application/services/exercise_catalog.dart';

String snake(String camel) => camel.replaceAllMapped(
  RegExp('[A-Z]'),
  (m) => '_${m[0]!.toLowerCase()}',
);

void main() {
  final rows = [
    for (final e in CatalogExercise.values)
      "('${e.dbValue}', '${snake(e.slot.name)}', '${e.muscleGroup.dbValue}', "
          "'${e.equipment.name}', '${e.kind.name}', ${e.incrementKg})",
  ];
  print('INSERT INTO exercise_catalog '
      '(code, slot, muscle_group, equipment, kind, increment_kg) VALUES\n  '
      '${rows.join(',\n  ')}');
  final refs = [
    for (final e in CatalogExercise.values)
      for (final (i, r) in e.loadReferences.indexed)
        "('${e.dbValue}', '${r.movement.dbValue}', ${i + 1}, ${r.ratio})",
  ];
  print('INSERT INTO exercise_load_references '
      '(exercise_code, movement_code, priority, ratio) VALUES\n  '
      '${refs.join(',\n  ')}');
  final contra = [
    for (final e in CatalogExercise.values)
      for (final a in e.contraindications) "('${e.dbValue}', '${a.dbValue}')",
  ];
  print('INSERT INTO exercise_contraindications '
      '(exercise_code, body_area) VALUES\n  ${contra.join(',\n  ')}');
}
