import 'package:flutter/material.dart';

/// Tappable 1â€“5 star rating. Tapping the current rating clears it.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, required this.onChanged});

  final int? rating;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final value = i + 1;
        final filled = (rating ?? 0) >= value;
        return IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: '$value star${value == 1 ? '' : 's'}',
          onPressed: () => onChanged(rating == value ? null : value),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              key: ValueKey(filled),
              color: filled ? const Color(0xFFFFC53D) : Colors.white38,
              size: 30,
            ),
          ),
        );
      }),
    );
  }
}

