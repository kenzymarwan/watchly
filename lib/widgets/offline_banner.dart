import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/connectivity_provider.dart';

/// Slides in at the top of the app when the device loses its connection.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final online = context.select<ConnectivityProvider, bool>((c) => c.isOnline);
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      child: online
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              color: const Color(0xFF7A2E0E),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 16),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      "You're offline. Showing saved data.",
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

