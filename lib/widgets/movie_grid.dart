import 'package:flutter/material.dart';

import '../models/movie.dart';
import 'movie_card.dart';

/// Responsive poster grid. The column count adapts to the screen width
/// (no fixed sizes, so it cannot overflow). Calls [onNearEnd] when the user
/// scrolls close to the bottom, and shows [footer] under the grid.
class MovieGrid extends StatelessWidget {
  const MovieGrid({
    super.key,
    required this.movies,
    required this.heroPrefix,
    this.onNearEnd,
    this.footer,
  });

  final List<Movie> movies;
  final String heroPrefix;
  final VoidCallback? onNearEnd;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (onNearEnd != null && n.metrics.extentAfter < 500) onNearEnd!();
        return false;
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                childAspectRatio: 0.52,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: movies.length,
              itemBuilder: (context, i) {
                return TweenAnimationBuilder<double>(
                  key: ValueKey(movies[i].id),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - value)),
                      child: child,
                    ),
                  ),
                  child: MovieCard(movie: movies[i], heroPrefix: heroPrefix),
                );
              },
            ),
          ),
          if (footer != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Center(child: footer),
              ),
            ),
        ],
      ),
    );
  }
}

