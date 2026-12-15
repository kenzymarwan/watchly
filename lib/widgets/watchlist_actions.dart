import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/routes.dart';
import '../models/movie.dart';
import '../models/watchlist_item.dart';
import '../providers/watchlist_provider.dart';
import 'rating_stars.dart';

/// "Add to watchlist" button that expands into status + rating controls
/// once the movie is saved.
class WatchlistActions extends StatelessWidget {
  const WatchlistActions({super.key, required this.movie});

  final Movie movie;

  Future<void> _run(BuildContext context, Future<String?> action) async {
    final error = await action;
    if (error != null && context.mounted) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final saved = watchlist.find(movie.id);

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: saved == null
          ? FilledButton.icon(
              onPressed: () => _run(context, watchlist.add(movie)),
              icon: const Icon(Icons.bookmark_add_outlined),
              label: const Text('Add to watchlist'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<WatchStatus>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: WatchStatus.toWatch,
                      icon: Icon(Icons.schedule_rounded),
                      label: Text('To watch'),
                    ),
                    ButtonSegment(
                      value: WatchStatus.watched,
                      icon: Icon(Icons.check_circle_outline_rounded),
                      label: Text('Watched'),
                    ),
                  ],
                  selected: {saved.status},
                  onSelectionChanged: (s) =>
                      _run(context, watchlist.setStatus(movie.id, s.first)),
                ),
                if (saved.status == WatchStatus.watched) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Your rating'),
                      const SizedBox(width: 8),
                      RatingStars(
                        rating: saved.rating,
                        onChanged: (r) =>
                            _run(context, watchlist.setRating(movie.id, r)),
                      ),
                    ],
                  ),
                ],
                TextButton.icon(
                  onPressed: () => _run(context, watchlist.remove(movie.id)),
                  icon: const Icon(Icons.bookmark_remove_outlined),
                  label: const Text('Remove from watchlist'),
                ),
              ],
            ),
    );
  }
}

