import 'dart:async';

import 'package:assign_123/app/data/models/movie_model.dart';
import 'package:assign_123/app/data/repositories/movie_repository.dart';
import 'package:assign_123/app/di/service_locator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

@immutable
class MovieDetailArgs {
  const MovieDetailArgs({required this.movieId, required this.userId});

  final String movieId;
  final int userId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MovieDetailArgs &&
        other.movieId == movieId &&
        other.userId == userId;
  }

  @override
  int get hashCode => Object.hash(movieId, userId);
}

final movieDetailControllerProvider = ChangeNotifierProvider.autoDispose
    .family<MovieDetailController, MovieDetailArgs>((ref, args) {
  final controller = MovieDetailController(
    movieRepository: getIt<MovieRepository>(),
    movieId: args.movieId,
    userId: args.userId,
  );
  return controller;
});

class MovieDetailController extends ChangeNotifier {
  MovieDetailController({
    required this.movieRepository,
    required this.movieId,
    required this.userId,
  }) {
    if (movieId.isEmpty) {
      isLoading = false;
      hasError = true;
      errorMessage = 'Movie ID is missing.';
    } else {
      unawaited(_initialize());
    }
  }

  final MovieRepository movieRepository;
  final String movieId;
  final int userId;

  MovieModel? movie;
  bool isBookmarked = false;
  bool isLoading = true;
  bool hasError = false;
  bool isRetrying = false;
  String errorMessage = '';
  bool _isDisposed = false;

  bool get _canUpdate => !_isDisposed;

  void _notifySafe() {
    if (_canUpdate) {
      notifyListeners();
    }
  }

  Future<void> _initialize() async {
    await Future.wait(<Future<void>>[
      fetchMovieDetail(),
      _loadBookmarkState(),
    ]);
  }

  Future<void> fetchMovieDetail() async {
    if (!_canUpdate) {
      return;
    }

    isLoading = true;
    hasError = false;
    errorMessage = '';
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
            return;
          }
        }

        final fetchedMovie = await movieRepository.getMovieDetail(movieId);
        if (!_canUpdate) {
          return;
        }

        movie = fetchedMovie;
        isRetrying = false;
        isLoading = false;
        hasError = false;
        _notifySafe();
        return;
      } catch (error) {
        if (!_canUpdate) {
          return;
        }

        attempt += 1;
        if (attempt >= maxAttempts) {
          isRetrying = false;
          isLoading = false;
          hasError = true;
          errorMessage = error.toString().replaceFirst('Exception: ', '');
          _notifySafe();
        }
      }
    }
  }

  Future<void> _loadBookmarkState() async {
    if (userId <= 0 || movieId.isEmpty) {
      isBookmarked = false;
      _notifySafe();
      return;
    }
    isBookmarked = await movieRepository.isBookmarked(
      userId: userId,
      movieId: movieId,
    );
    _notifySafe();
  }

  Future<String?> toggleBookmark() async {
    final currentMovie = movie;
    if (currentMovie == null) {
      return null;
    }

    if (userId <= 0) {
      return 'Please open this movie from a selected user.';
    }

    final saved = await movieRepository.toggleBookmark(
      userId: userId,
      movie: currentMovie,
    );
    if (!_canUpdate) {
      return null;
    }

    isBookmarked = saved;
    _notifySafe();

    return saved ? 'Movie bookmarked for this user.' : 'Movie removed from bookmarks.';
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
