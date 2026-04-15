import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:drift/drift.dart';

class UserDao {
  UserDao(this._db);

  final AppDatabase _db;

  Future<int> insertUser({
    String? serverId,
    required String name,
    required String job,
    required String syncStatus,
    DateTime? createdAt,
  }) {
    return _db.into(_db.users).insert(
          UsersCompanion.insert(
            serverId: Value(serverId),
            name: name,
            job: job,
            syncStatus: syncStatus,
            createdAt: Value(createdAt ?? DateTime.now()),
          ),
        );
  }

  Future<List<User>> getPendingUsers() {
    return (_db.select(_db.users)..where((tbl) => tbl.syncStatus.equals('pending'))).get();
  }

  Future<List<User>> getAllUsers() {
    return (_db.select(_db.users)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }

  Future<int> updateUserServerId({
    required int localUserId,
    required String serverId,
  }) {
    return (_db.update(_db.users)..where((tbl) => tbl.id.equals(localUserId))).write(
      UsersCompanion(
        serverId: Value(serverId),
        syncStatus: const Value('synced'),
      ),
    );
  }
}
