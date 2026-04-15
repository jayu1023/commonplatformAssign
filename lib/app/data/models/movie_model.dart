import 'package:assign_123/app/core/constants/api_constants.dart';

class MovieModel {
  const MovieModel({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.releaseDate,
    this.overview,
  });

  final String id;
  final String title;
  final String posterPath;
  final String releaseDate;
  final String? overview;

  String get posterUrl {
    if (posterPath.isEmpty) {
      return '';
    }
    if (posterPath.startsWith('http')) {
      return posterPath;
    }
    return '${ApiConstants.tmdbImageBase}$posterPath';
  }

  factory MovieModel.fromTmdb(Map<String, dynamic> json) {
    return MovieModel(
      id: ((json['id'] as num?)?.toInt() ?? 0).toString(),
      title: (json['title'] as String?) ?? (json['name'] as String?) ?? 'Untitled',
      posterPath: (json['poster_path'] as String?) ?? '',
      releaseDate: (json['release_date'] as String?) ?? '',
      overview: (json['overview'] as String?) ?? '',
    );
  }

  factory MovieModel.fromOmdb(Map<String, dynamic> json) {
    return MovieModel(
      id: (json['imdbID'] as String?) ?? '',
      title: (json['Title'] as String?) ?? 'Untitled',
      posterPath: (json['Poster'] as String?) == 'N/A' ? '' : (json['Poster'] as String?) ?? '',
      releaseDate: (json['Year'] as String?) ?? '',
      overview: null,
    );
  }

  factory MovieModel.fromOmdbDetail(Map<String, dynamic> json) {
    final rawReleased = (json['Released'] as String?) ?? '';
    final rawOverview = (json['Plot'] as String?) ?? '';
    return MovieModel(
      id: (json['imdbID'] as String?) ?? '',
      title: (json['Title'] as String?) ?? 'Untitled',
      posterPath: (json['Poster'] as String?) == 'N/A' ? '' : (json['Poster'] as String?) ?? '',
      releaseDate: rawReleased == 'N/A' ? '' : rawReleased,
      overview: rawOverview == 'N/A' ? '' : rawOverview,
    );
  }
}

class MoviesPageResult {
  const MoviesPageResult({
    required this.page,
    required this.hasMore,
    required this.movies,
  });

  final int page;
  final bool hasMore;
  final List<MovieModel> movies;
}
