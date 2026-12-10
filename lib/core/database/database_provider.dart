import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// Tracks database epoch so restoring a SQLite backup cleanly re-opens the DB
/// and refreshes every downstream repository and stream provider.
final databaseEpochProvider = StateProvider<int>((ref) => 0);

/// Provides the active [AppDatabase] instance and disposes it cleanly on reload.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  ref.watch(databaseEpochProvider);
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});
