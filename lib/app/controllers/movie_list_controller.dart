import 'dart:async';

import 'package:assign_123/app/data/models/movie_model.dart';
import 'package:assign_123/app/data/repositories/movie_repository.dart';
import 'package:assign_123/app/di/service_locator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

final movieListControllerProvider = ChangeNotifierProvider.autoDispose
    .family<MovieListController, int>((ref, userId) {
  final controller = MovieListController(
    movieRepository: getIt<MovieRepository>(),
    userId: userId,
  );
  return controller;
});

class MovieListController extends ChangeNotifier {
  MovieListController({
    required this.movieRepository,
    required this.userId,
  }) {
    pagingController = PagingController<int, MovieModel>(
      getNextPageKey: (state) {
        if (!_lastPageHadMore) {
          return null;
        }
        return state.nextIntPageKey;
      },
      fetchPage: _fetchPage,
    );

    unawaited(_loadBookmarks());
  }

  final MovieRepository movieRepository;
  final int userId;

  bool isLoading = false;
  bool hasError = false;
  bool isRetrying = false;
  final bookmarkedMovieIds = <String>{};

  late final PagingController<int, MovieModel> pagingController;
  bool _lastPageHadMore = true;
  bool _isDisposed = false;

  bool get _canUpdate => !_isDisposed;

  void _notifySafe() {
    if (_canUpdate) {
      notifyListeners();
    }
  }

  Future<List<MovieModel>> _fetchPage(int pageKey) async {
    if (!_canUpdate) {
      return const <MovieModel>[];
    }

    isLoading = true;
    hasError = false;
    _notifySafe();

    var attempt = 0;
    const maxAttempts = 3;

    while (attempt < maxAttempts) {
      try {
        if (attempt > 0) {
          isRetrying = true;
          _notifySafe();
          await Future<void>.delayed(Duration(seconds: 1 << (attempt - 1)));
          if (!_canUpdate) {
            return const <MovieModel>[];
          }
        }

        final page = await movieRepository.getTrendingMovies(pageKey);
        if (!_canUpdate) {
          return const <MovieModel>[];
        }

        _lastPageHadMore = page.hasMore;
        isRetrying = false;
        isLoading = false;
        hasError = false;
        _notifySafe();
        return page.movies;
      } catch (_) {
        if (!_canUpdate) {
          return const <MovieModel>[];
        }

        attempt += 1;
        if (attempt >= maxAttempts) {
          isRetrying = false;
          isLoading = false;
          hasError = true;
          _notifySafe();
          rethrow;
        }
      }
    }

    isLoading = false;
    hasError = true;
    _notifySafe();
    throw Exception('Failed to fetch movies');
  }

  Future<void> _loadBookmarks() async {
    if (userId <= 0) {
      return;
    }

    final ids = await movieRepository.getBookmarkedMovieIdsForUser(userId);
    if (!_canUpdate) {
      return;
    }

    bookmarkedMovieIds
      ..clear()
      ..addAll(ids);
    _notifySafe();
  }

  Future<void> refreshBookmarks() async {
    await _loadBookmarks();
  }

  Future<void> toggleBookmark(MovieModel movie) async {
    if (userId <= 0) {
      return;
    }

    final isNowBookmarked = await movieRepository.toggleBookmark(
      userId: userId,
      movie: movie,
    );
    if (!_canUpdate) {
      return;
    }

    if (isNowBookmarked) {
      bookmarkedMovieIds.add(movie.id);
    } else {
      bookmarkedMovieIds.remove(movie.id);
    }
    _notifySafe();
  }

  bool isBookmarked(String movieId) => bookmarkedMovieIds.contains(movieId);

  @override
  void dispose() {
    _isDisposed = true;
    pagingController.dispose();
    super.dispose();
  }
}
