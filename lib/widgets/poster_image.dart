import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/constants.dart';

/// Network image from TMDB with a placeholder and an error fallback.
class PosterImage extends StatelessWidget {
  const PosterImage({
    super.key,
    required this.path,
    this.size = 'w500',
    this.fit = BoxFit.cover,
    this.borderRadius = 12,
  });

  final String? path;
  final String size;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final url = tmdbImageUrl(path, size: size);
    final placeholder = Container(
      color: const Color(0xFF1C1D24),
      alignment: Alignment.center,
      child: const Icon(Icons.movie_outlined, color: Colors.white24, size: 36),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: url == null
          ? placeholder
          : CachedNetworkImage(
              imageUrl: url,
              fit: fit,
              fadeInDuration: const Duration(milliseconds: 250),
              placeholder: (context, _) =>
                  Container(color: const Color(0xFF1C1D24)),
              errorWidget: (context, _, __) => placeholder,
            ),
    );
  }
}

