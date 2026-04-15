import 'package:assign_123/app/core/constants/api_constants.dart';
import 'package:assign_123/app/data/local/daos/bookmark_dao.dart';
import 'package:assign_123/app/data/local/database/app_database.dart';
import 'package:assign_123/app/data/models/movie_model.dart';
import 'package:assign_123/app/services/api_client.dart';

class MovieRepository {
  MovieRepository({
    required this.apiClient,
    required this.database,
    required this.bookmarkDao,
  });

  final ApiClient apiClient;
  final AppDatabase database;
  final BookmarkDao bookmarkDao;

  Future<MoviesPageResult> getTrendingMovies(int page) async {
    if (ApiConstants.tmdbApiKey.isNotEmpty) {
      try {
        final response = await apiClient.dio.get<Map<String, dynamic>>(
          '${ApiConstants.tmdbBaseUrl}/trending/movie/day',
          queryParameters: <String, dynamic>{
            'language': 'en-US',
            'page': page,
            'api_key': ApiConstants.tmdbApiKey,
          },
        );

        final payload = response.data ?? <String, dynamic>{};
        final items = ((payload['results'] as List<dynamic>?) ?? <dynamic>[])
            .map((entry) => MovieModel.fromTmdb(entry as Map<String, dynamic>))
            .toList();

        final totalPages = (payload['total_pages'] as num?)?.toInt() ?? page;
        return MoviesPageResult(
          page: page,
          hasMore: page < totalPages,
          movies: items,
        );
      } catch (_) {
        // Fall through to OMDB fallback.
      }
    }

    if (ApiConstants.omdbApiKey.isEmpty) {
      throw Exception('Both TMDB and OMDB API keys are missing or unavailable.');
    }

    final response = await apiClient.dio.get<Map<String, dynamic>>(
      ApiConstants.omdbBaseUrl,
      queryParameters: <String, dynamic>{
        's': 'trending',
        'type': 'movie',
        'page': page,
        'apikey': ApiConstants.omdbApiKey,
      },
    );

    final payload = response.data ?? <String, dynamic>{};
    final responseFlag = (payload['Response'] as String?) ?? 'False';
    if (responseFlag.toLowerCase() != 'true') {
      throw Exception((payload['Error'] as String?) ?? 'Failed to fetch movies');
    }

    final items = ((payload['Search'] as List<dynamic>?) ?? <dynamic>[])
        .map((entry) => MovieModel.fromOmdb(entry as Map<String, dynamic>))
        .toList();

    final totalResults = int.tryParse((payload['totalResults'] as String?) ?? '0') ?? 0;
    final totalPages = (totalResults / 10).ceil();

    return MoviesPageResult(
      page: page,
      hasMore: page < totalPages,
      movies: items,
    );
  }

  Future<MovieModel> getMovieDetail(String movieId) async {
    final isImdbId = movieId.toLowerCase().startsWith('tt');

    if (isImdbId) {
      if (ApiConstants.omdbApiKey.isNotEmpty) {
        try {
          return await _getOmdbMovieDetail(movieId);
        } catch (_) {
          // Fall through to TMDB find fallback.
        }
      }

      if (ApiConstants.tmdbApiKey.isNotEmpty) {
        return _getTmdbMovieByImdbId(movieId);
      }
    } else {
      if (ApiConstants.tmdbApiKey.isNotEmpty) {
        try {
          return await _getTmdbMovieDetail(movieId);
        } catch (_) {
          // Fall through to alternative source.
        }
      }

      if (ApiConstants.omdbApiKey.isNotEmpty) {
        return _getOmdbMovieDetail(movieId);
      }
    }

    throw Exception('Unable to fetch movie detail. Check API keys and movie ID.');
  }

  Future<MovieModel> _getTmdbMovieDetail(String movieId) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      '${ApiConstants.tmdbBaseUrl}/movie/$movieId',
      queryParameters: <String, dynamic>{
        'api_key': ApiConstants.tmdbApiKey,
      },
    );

    final payload = response.data ?? <String, dynamic>{};
    return MovieModel.fromTmdb(payload);
  }

  Future<MovieModel> _getTmdbMovieByImdbId(String imdbId) async {
    final findResponse = await apiClient.dio.get<Map<String, dynamic>>(
      '${ApiConstants.tmdbBaseUrl}/find/$imdbId',
      queryParameters: <String, dynamic>{
        'api_key': ApiConstants.tmdbApiKey,
        'external_source': 'imdb_id',
      },
    );

    final payload = findResponse.data ?? <String, dynamic>{};
    final results = (payload['movie_results'] as List<dynamic>?) ?? <dynamic>[];
    if (results.isEmpty) {
      throw Exception('Movie not found for IMDb ID: $imdbId');
    }

    final tmdbMovieId = ((results.first as Map<String, dynamic>)['id'] as num?)?.toInt();
    if (tmdbMovieId == null) {
      throw Exception('TMDB mapping failed for IMDb ID: $imdbId');
    }

    return _getTmdbMovieDetail(tmdbMovieId.toString());
  }

  Future<MovieModel> _getOmdbMovieDetail(String movieId) async {
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      ApiConstants.omdbBaseUrl,
      queryParameters: <String, dynamic>{
        'i': movieId,
        'apikey': ApiConstants.omdbApiKey,
      },
    );

    final payload = response.data ?? <String, dynamic>{};
    final responseFlag = (payload['Response'] as String?) ?? 'False';
    if (responseFlag.toLowerCase() != 'true') {
      throw Exception((payload['Error'] as String?) ?? 'Failed to fetch movie detail');
    }

    return MovieModel.fromOmdbDetail(payload);
  }

  Future<bool> toggleBookmark({
    required int userId,
    required MovieModel movie,
  }) {
    return bookmarkDao.toggleBookmark(
      localUserId: userId,
      movieId: movie.id,
      movieTitle: movie.title,
      posterPath: movie.posterPath,
      releaseDate: movie.releaseDate,
    );
  }

  Future<bool> isBookmarked({
    required int userId,
    required String movieId,
  }) {
    return bookmarkDao.isBookmarked(localUserId: userId, movieId: movieId);
  }

  Future<List<String>> getBookmarkedMovieIdsForUser(int userId) async {
    final rows = await bookmarkDao.getBookmarksForUser(userId);
    return rows.map((item) => item.movieId).toList();
  }
}
