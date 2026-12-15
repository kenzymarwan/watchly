import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/movie_list_controller.dart';
import '../services/tmdb_service.dart';
import '../widgets/movie_grid.dart';
import '../widgets/state_views.dart';

/// Browse screen: Trending / Popular / Top Rated tabs backed by TMDB.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const categories = MovieCategory.values;
    return DefaultTabController(
      length: categories.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Watchly',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            tabs: [for (final c in categories) Tab(text: c.label)],
          ),
        ),
        body: TabBarView(
          children: [for (final c in categories) _CategoryTab(category: c)],
        ),
      ),
    );
  }
}

class _CategoryTab extends StatefulWidget {
  const _CategoryTab({required this.category});

  final MovieCategory category;

  @override
  State<_CategoryTab> createState() => _CategoryTabState();
}

class _CategoryTabState extends State<_CategoryTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ChangeNotifierProvider(
      create: (context) =>
          MovieListController(context.read<TmdbService>(), widget.category)
            ..load(),
      child: _CategoryView(category: widget.category),
    );
  }
}

class _CategoryView extends StatelessWidget {
  const _CategoryView({required this.category});

  final MovieCategory category;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<MovieListController>();

    switch (controller.state) {
      case LoadState.loading:
        return const SkeletonGrid();
      case LoadState.error:
        return ErrorView(error: controller.error!, onRetry: controller.load);
      case LoadState.empty:
        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: const SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: 420,
              child: EmptyView(
                icon: Icons.movie_filter_outlined,
                title: 'Nothing to show yet',
                subtitle: 'Pull down to refresh.',
              ),
            ),
          ),
        );
      case LoadState.loaded:
        return RefreshIndicator(
          onRefresh: controller.refresh,
          child: MovieGrid(
            movies: controller.items,
            heroPrefix: 'home-${category.name}',
            onNearEnd: controller.loadMore,
            footer: LoadMoreFooter(
              loading: controller.loadingMore,
              failed: controller.loadMoreFailed,
              onRetry: controller.retryLoadMore,
            ),
          ),
        );
    }
  }
}

