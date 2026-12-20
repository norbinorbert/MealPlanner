import 'package:meal_planner/core/storage/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Opens an empty in-memory database with the app's schema.
///
/// Runs real SQLite on the test machine, so the SQL of the local data
/// sources is exercised without a device.
Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: createAppSchema,
      singleInstance: false,
    ),
  );
}
