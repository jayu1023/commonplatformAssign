import 'package:assign_123/app/controllers/movie_list_controller.dart';
import 'package:assign_123/app/data/models/movie_model.dart';
import 'package:assign_123/app/routes/app_routes.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

const _movieSurface = Color(0xFFF8FAFC);
const _movieInk = Color(0xFF0F172A);
const _movieMuted = Color(0xFF475569);
const _movieAccent = Color(0xFF0EA5E9);

class MovieListScreen extends ConsumerWidget {
  const MovieListScreen({required this.userId, super.key});

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(movieListControllerProvider(userId));

    return Scaffold(
      backgroundColor: _movieSurface,
      appBar: AppBar(
        title: Text('Movies for User #$userId'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: controller.isRetrying ? 34 : 0,
            width: double.infinity,
            color: const Color(0xFFFEF3C7),
            alignment: Alignment.center,
            child: controller.isRetrying
                ? const Text(
                    'Reconnecting...',
                    style: TextStyle(
                      color: Color(0xFF92400E),
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: PagingListener<int, MovieModel>(
              controller: controller.pagingController,
              builder: (context, state, fetchNextPage) {
                return PagedListView<int, MovieModel>(
                  state: state,
                  fetchNextPage: fetchNextPage,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  builderDelegate: PagedChildBuilderDelegate<MovieModel>(
                    itemBuilder: (context, movie, index) {
                      return _MovieCard(
                        movie: movie,
                        isBookmarked: controller.isBookmarked(movie.id),
                        onTap: () async {
                          await Navigator.of(context).pushNamed(
                            AppRoutes.movieDetail,
                            arguments: <String, dynamic>{
                              'movieId': movie.id,
                              'userId': userId,
                            },
                          );
                          await controller.refreshBookmarks();
                        },
                        onToggleBookmark: () => controller.toggleBookmark(movie),
                      );
                    },
                    firstPageProgressIndicatorBuilder: (_) => const _MovieLoadingList(),
                    newPageProgressIndicatorBuilder: (_) => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    firstPageErrorIndicatorBuilder: (_) => _SimpleError(
                      message: 'Unable to load movies.',
                      onRetry: controller.pagingController.refresh,
                    ),
                    newPageErrorIndicatorBuilder: (_) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: TextButton.icon(
                          onPressed: fetchNextPage,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Load more failed. Tap to retry'),
                        ),
                      ),
                    ),
                    noItemsFoundIndicatorBuilder: (_) => _SimpleError(
                      message: 'No movies found.',
                      onRetry: controller.pagingController.refresh,
                      showIcon: false,
                    ),
                    noMoreItemsIndicatorBuilder: (_) => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text(
                          'You are all caught up.',
                          style: TextStyle(color: _movieMuted),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MovieCard extends StatelessWidget {
  const _MovieCard({
    required this.movie,
    required this.isBookmarked,
    required this.onTap,
    required this.onToggleBookmark,
  });

  final MovieModel movie;
  final bool isBookmarked;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final posterUrl = movie.posterUrl;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x120F172A),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: posterUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: posterUrl,
                                width: 72,
                                height: 96,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => const _PosterPlaceholder(),
                                errorWidget: (_, __, ___) => const _PosterPlaceholder(),
                              )
                            : const _PosterPlaceholder(),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              movie.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _movieInk,
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              movie.releaseDate.isEmpty
                                  ? 'Release date unavailable'
                                  : movie.releaseDate,
                              style: const TextStyle(
                                color: _movieMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onToggleBookmark,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isBookmarked ? const Color(0xFFE0F2FE) : const Color(0xFFF1F5F9),
                  border: Border.all(
                    color: isBookmarked
                        ? const Color(0xFF7DD3FC)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      size: 16,
                      color: isBookmarked ? _movieAccent : _movieMuted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isBookmarked ? 'Saved' : 'Save',
                      style: TextStyle(
                        color: isBookmarked ? _movieAccent : _movieMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 96,
      color: const Color(0xFFE2E8F0),
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: _movieMuted),
    );
  }
}

class _MovieLoadingList extends StatelessWidget {
  const _MovieLoadingList();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List<Widget>.generate(
          5,
          (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              height: 124,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SimpleError extends StatelessWidget {
  const _SimpleError({
    required this.message,
    required this.onRetry,
    this.showIcon = true,
  });

  final String message;
  final VoidCallback onRetry;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) const Icon(Icons.wifi_off_rounded, color: _movieMuted, size: 34),
            if (showIcon) const SizedBox(height: 10),
            Text(
              message,
              style: const TextStyle(color: _movieInk, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
