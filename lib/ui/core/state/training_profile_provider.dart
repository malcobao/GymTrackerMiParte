import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../config/providers.dart';
import '../../../domain/models/training_profile.dart';

/// The user's training data (questionnaire of step 1), shared by every
/// screen that shows it: the reminder card on Routines, Settings, the
/// questionnaire and the coach.
///
/// It watches [databaseRevisionProvider], so it is read again after any
/// write to the database (e.g. saving the questionnaire or "Delete all
/// data"); while it reloads, `.value` keeps the previous profile.
final trainingProfileProvider = FutureProvider<TrainingProfile>((ref) async {
  ref.watch(databaseRevisionProvider);
  return (await ref
          .watch(trainingProfileRepositoryProvider)
          .getTrainingProfile())
      .unwrap();
});
