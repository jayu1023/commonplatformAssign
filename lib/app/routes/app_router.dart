import 'package:assign_123/app/routes/app_routes.dart';
import 'package:assign_123/app/views/add_user/add_user_screen.dart';
import 'package:assign_123/app/views/movie_detail/movie_detail_screen.dart';
import 'package:assign_123/app/views/movies/movie_list_screen.dart';
import 'package:assign_123/app/views/users/user_list_screen.dart';
import 'package:flutter/material.dart';

class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.users:
        return MaterialPageRoute<dynamic>(
          builder: (_) => const UserListScreen(),
          settings: settings,
        );
      case AppRoutes.addUser:
        return MaterialPageRoute<dynamic>(
          builder: (_) => const AddUserScreen(),
          settings: settings,
        );
      case AppRoutes.movies:
        final args = settings.arguments as Map<String, dynamic>?;
        final userId = (args?['userId'] as num?)?.toInt() ?? 0;
        return MaterialPageRoute<dynamic>(
          builder: (_) => MovieListScreen(userId: userId),
          settings: settings,
        );
      case AppRoutes.movieDetail:
        final args = settings.arguments as Map<String, dynamic>?;
        final movieId = (args?['movieId'] ?? '').toString();
        final userId = (args?['userId'] as num?)?.toInt() ?? 0;
        return MaterialPageRoute<dynamic>(
          builder: (_) => MovieDetailScreen(movieId: movieId, userId: userId),
          settings: settings,
        );
      default:
        return MaterialPageRoute<dynamic>(
          builder: (_) => const Scaffold(
            body: Center(child: Text('Route not found')),
          ),
        );
    }
  }
}
