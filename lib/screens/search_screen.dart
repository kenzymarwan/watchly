import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../providers/movie_search_controller.dart';
import '../core/routes.dart';
import '../services/poster_scanner_service.dart';
import '../services/tmdb_service.dart';
import '../widgets/content_width.dart';
import '../widgets/movie_grid.dart';
import '../widgets/state_views.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MovieSearchController(context.read<TmdbService>()),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView>
    with AutomaticKeepAliveClientMixin {
  final _text = TextEditingController();
  final _scanner = PosterScannerService();
  bool _scanning = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _scanner.dispose();
    _text.dispose();
    super.dispose();
  }

  /// Asks for a photo (camera or gallery), reads the poster text on-device
  /// with ML Kit and runs a normal search with the detected title.
  Future<void> _scanPoster() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo of a poster'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final controller = context.read<MovieSearchController>();
    try {
      final picked = await ImagePicker().pickImage(source: source, maxWidth: 1600);
      if (picked == null || !mounted) return;
      setState(() => _scanning = true);
      final title = await _scanner.scanTitle(File(picked.path));
      if (!mounted) return;
      if (title == null) {
        showMessage(context, 'Could not read a title from that image.');
      } else {
        _text.text = title;
        controller.onQueryChanged(title);
        showMessage(context, 'Detected: "$title"');
      }
    } catch (e) {
      if (mounted) { showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Scan error'), content: SelectableText('$e'))); }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = context.watch<MovieSearchController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(76),
          child: ContentWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextField(
                controller: _text,
                textInputAction: TextInputAction.search,
                onChanged: controller.onQueryChanged,
                decoration: InputDecoration(
                  hintText: 'Search movies...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_text.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _text.clear();
                            controller.onQueryChanged('');
                          },
                        ),
                      _scanning
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : IconButton(
                              tooltip: 'Scan a movie poster',
                              icon: const Icon(Icons.document_scanner_outlined),
                              onPressed: _scanPoster,
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _body(controller),
      ),
    );
  }

  Widget _body(MovieSearchController c) {
    switch (c.state) {
      case SearchState.idle:
        return const EmptyView(
          key: ValueKey('idle'),
          icon: Icons.search_rounded,
          title: 'Find any movie',
          subtitle: 'Type a title to search the TMDB catalogue.',
        );
      case SearchState.loading:
        return const LoadingView(key: ValueKey('loading'));
      case SearchState.error:
        return ErrorView(
          key: const ValueKey('error'),
          error: c.error!,
          onRetry: c.retry,
        );
      case SearchState.empty:
        return EmptyView(
          key: const ValueKey('empty'),
          icon: Icons.sentiment_dissatisfied_outlined,
          title: 'No results for "${c.query}"',
          subtitle: 'Try a different title or check the spelling.',
        );
      case SearchState.loaded:
        return MovieGrid(
          key: const ValueKey('results'),
          movies: c.results,
          heroPrefix: 'search',
          onNearEnd: c.loadMore,
          footer: LoadMoreFooter(
            loading: c.loadingMore,
            failed: c.loadMoreFailed,
            onRetry: c.retryLoadMore,
          ),
        );
    }
  }
}


