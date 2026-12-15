import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_exception.dart';
import '../core/routes.dart';
import '../models/watchlist_item.dart';
import '../providers/watchlist_provider.dart';
import '../widgets/content_width.dart';
import '../widgets/poster_image.dart';
import '../widgets/state_views.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  WatchStatus? _filter; // null = all

  /// Items swiped away but not yet gone from the Firestore stream.
  /// A Dismissible must leave the tree immediately after onDismissed.
  final Set<int> _dismissed = {};

  Future<void> _remove(WatchlistItem item) async {
    setState(() => _dismissed.add(item.movieId));
    final error = await context.read<WatchlistProvider>().remove(item.movieId);
    if (!mounted) return;
    if (error != null) {
      setState(() => _dismissed.remove(item.movieId));
      showMessage(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final visible = watchlist.items
        .where((i) => !_dismissed.contains(i.movieId))
        .where((i) => _filter == null || i.status == _filter)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Watchlist'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _filter == null,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                  for (final s in WatchStatus.values)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: _filter == s,
                      onSelected: (_) => setState(() => _filter = s),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: _body(watchlist, visible),
    );
  }

  Widget _body(WatchlistProvider watchlist, List<WatchlistItem> visible) {
    if (watchlist.streamError != null) {
      return ErrorView(
        error: AppException(AppErrorType.unknown, watchlist.streamError!),
      );
    }
    if (watchlist.loading) return const LoadingView();
    if (visible.isEmpty) {
      return EmptyView(
        icon: Icons.bookmark_border_rounded,
        title: watchlist.items.isEmpty
            ? 'Your watchlist is empty'
            : 'Nothing in this list',
        subtitle: watchlist.items.isEmpty
            ? 'Open any movie and tap "Add to watchlist".'
            : 'Change the filter to see other movies.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      itemCount: visible.length,
      separatorBuilder: (context, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final item = visible[i];
        return ContentWidth(
          child: _WatchlistTile(
            key: ValueKey(item.movieId),
            item: item,
            onRemove: () => _remove(item),
          ),
        );
      },
    );
  }
}

class _WatchlistTile extends StatelessWidget {
  const _WatchlistTile({super.key, required this.item, required this.onRemove});

  final WatchlistItem item;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tag = 'watchlist-${item.movieId}';
    return Dismissible(
      key: ValueKey('dismiss-${item.movieId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline_rounded),
      ),
      onDismissed: (_) => onRemove(),
      child: Material(
        color: const Color(0xFF16171D),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openMovie(context, item.toMovie(), tag),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  height: 96,
                  child: Hero(
                    tag: tag,
                    child: PosterImage(path: item.posterPath, size: 'w185'),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.toMovie().year,
                        style:
                            textTheme.bodySmall?.copyWith(color: Colors.white54),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            item.status == WatchStatus.watched
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            size: 16,
                            color: item.status == WatchStatus.watched
                                ? Colors.greenAccent
                                : Colors.white54,
                          ),
                          const SizedBox(width: 6),
                          Text(item.status.label, style: textTheme.bodySmall),
                          if (item.rating != null) ...[
                            const SizedBox(width: 12),
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Color(0xFFFFC53D),
                            ),
                            Text('${item.rating}', style: textTheme.bodySmall),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

