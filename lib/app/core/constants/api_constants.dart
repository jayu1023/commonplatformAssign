class ApiConstants {
  ApiConstants._();

  static const reqresBaseUrl = 'https://reqres.in/api';
  static const reqresApiKey = String.fromEnvironment('REQRES_API_KEY');

  static const tmdbBaseUrl = 'https://api.themoviedb.org/3';
  static const omdbBaseUrl = 'https://www.omdbapi.com';
  static const tmdbImageBase = 'https://image.tmdb.org/t/p/w185';
  static const tmdbApiKey = String.fromEnvironment('TMDB_API_KEY');
  static const omdbApiKey = String.fromEnvironment('OMDB_API_KEY');
}
