import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/routes.dart';
import '../models/movie.dart';
import '../models/movie_detail.dart';
import '../providers/detail_controller.dart';
import '../screens/chat_screen.dart';
import '../services/tmdb_service.dart';
import '../widgets/content_width.dart';
import '../widgets/poster_image.dart';
import '../widgets/state_views.dart';
import '../widgets/watchlist_actions.dart';

class MovieDetailScreen extends StatelessWidget {
  const MovieDetailScreen({
    super.key,
    required this.movie,
    required this.heroTag,
  });

  final Movie movie;
  final String heroTag;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          DetailController(context.read<TmdbService>(), movie.id)..load(),
      child: _DetailView(movie: movie, heroTag: heroTag),
    );
  }
}

class _DetailView extends StatelessWidget {
  const _DetailView({required this.movie, required this.heroTag});

  final Movie movie;
  final String heroTag;

  Future<void> _openTrailer(BuildContext context, String key) async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=$key');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showMessage(context, 'Could not open the trailer.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DetailController>();
    final detail = controller.detail;
    final shown = detail?.movie ?? movie;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 240,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PosterImage(
                    path: shown.backdropPath ?? shown.posterPath,
                    size: 'w780',
                    borderRadius: 0,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xFF0F1014)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 110,
                          child: AspectRatio(
                            aspectRatio: 2 / 3,
                            child: Hero(
                              tag: heroTag,
                              child: PosterImage(path: shown.posterPath),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shown.title,
                                style: textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                [
                                  shown.year,
                                  if (detail?.runtimeLabel != null)
                                    detail!.runtimeLabel!,
                                ].join('  â€¢  '),
                                style: textTheme.bodyMedium
                                    ?.copyWith(color: Colors.white60),
                              ),
                              if (shown.voteAverage > 0) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.star_rounded,
                                      color: Color(0xFFFFC53D),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${shown.voteAverage.toStringAsFixed(1)} / 10',
                                      style: textTheme.bodyMedium
                                          ?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                              if (detail != null && detail.genres.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final g in detail.genres)
                                      Chip(
                                        label: Text(g),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    WatchlistActions(movie: shown),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        fadeSlideRoute(ChatScreen(movie: shown)),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Discuss this movie'),
                    ),
                    const SizedBox(height: 20),
                    if (detail?.tagline != null) ...[
                      Text(
                        detail!.tagline!,
                        style: textTheme.bodyLarge?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text('Overview', style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      shown.overview.isEmpty
                          ? 'No overview available.'
                          : shown.overview,
                      style: textTheme.bodyMedium?.copyWith(height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    _DetailBody(
                      controller: controller,
                      onTrailer: (key) => _openTrailer(context, key),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.controller, required this.onTrailer});

  final DetailController controller;
  final ValueChanged<String> onTrailer;

  @override
  Widget build(BuildContext context) {
    switch (controller.state) {
      case DetailState.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(child: CircularProgressIndicator()),
        );
      case DetailState.error:
        return SizedBox(
          height: 220,
          child: ErrorView(error: controller.error!, onRetry: controller.load),
        );
      case DetailState.loaded:
        final detail = controller.detail!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (detail.trailerKey != null) ...[
              OutlinedButton.icon(
                onPressed: () => onTrailer(detail.trailerKey!),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('Watch trailer'),
              ),
              const SizedBox(height: 24),
            ],
            if (detail.cast.isNotEmpty) ...[
              Text('Cast', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(
                height: 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: detail.cast.length,
                  separatorBuilder: (context, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => _CastTile(member: detail.cast[i]),
                ),
              ),
            ],
          ],
        );
    }
  }
}

class _CastTile extends StatelessWidget {
  const _CastTile({required this.member});

  final CastMember member;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 100,
            width: 100,
            child: PosterImage(path: member.profilePath, size: 'w185'),
          ),
          const SizedBox(height: 6),
          Text(
            member.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (member.character != null && member.character!.isNotEmpty)
            Text(
              member.character!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: Colors.white54),
            ),
        ],
      ),
    );
  }
}

