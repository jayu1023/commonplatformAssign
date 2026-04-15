import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:drift/drift.dart';

class BookmarkDao {
  BookmarkDao(this._db);

  final AppDatabase _db;

  Future<bool> toggleBookmark({
    required int localUserId,
    required String movieId,
    required String movieTitle,
    required String posterPath,
    required String releaseDate,
  }) async {
    final existing = await (_db.select(_db.bookmarks)
          ..where(
            (tbl) => tbl.localUserId.equals(localUserId) & tbl.movieId.equals(movieId),
          ))
        .getSingleOrNull();

    if (existing != null) {
      await (_db.delete(_db.bookmarks)..where((tbl) => tbl.id.equals(existing.id))).go();
      return false;
    }

    await _db.into(_db.bookmarks).insert(
          BookmarksCompanion.insert(
            localUserId: localUserId,
            movieId: movieId,
            movieTitle: movieTitle,
            posterPath: posterPath,
            releaseDate: releaseDate,
            createdAt: Value(DateTime.now()),
          ),
        );
    return true;
  }

  Future<bool> isBookmarked({
    required int localUserId,
    required String movieId,
  }) async {
    final row = await (_db.select(_db.bookmarks)
          ..where(
            (tbl) => tbl.localUserId.equals(localUserId) & tbl.movieId.equals(movieId),
          ))
        .getSingleOrNull();
    return row != null;
  }

  Future<List<Bookmark>> getBookmarksForUser(int localUserId) {
    return (_db.select(_db.bookmarks)
          ..where((tbl) => tbl.localUserId.equals(localUserId))
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)]))
        .get();
  }
}
