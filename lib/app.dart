import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/connectivity_provider.dart';
import 'providers/watchlist_provider.dart';
import 'screens/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/chat_service.dart';
import 'services/notification_service.dart';
import 'services/firestore_service.dart';
import 'services/storage_service.dart';
import 'services/tmdb_service.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

class WatchlyApp extends StatelessWidget {
  const WatchlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Services (stateless singletons)
        Provider<AuthService>(create: (_) => AuthService()),
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<StorageService>(create: (_) => StorageService()),
        Provider<TmdbService>(create: (_) => TmdbService()),
        Provider<ChatService>(create: (_) => ChatService()),
        Provider<NotificationService>(create: (_) => NotificationService()),

        // App state
        ChangeNotifierProvider(create: (_) => ConnectivityProvider()),
        ChangeNotifierProvider(
          create: (context) => AuthProvider(
            context.read<AuthService>(),
            context.read<FirestoreService>(),
            context.read<StorageService>(),
          ),
        ),
        // Watchlist follows the signed-in user.
        ChangeNotifierProxyProvider<AuthProvider, WatchlistProvider>(
          create: (context) => WatchlistProvider(context.read<FirestoreService>()),
          update: (context, auth, previous) =>
              (previous ?? WatchlistProvider(context.read<FirestoreService>()))
                ..bindUser(auth.uid),
        ),
      ],
      child: _NotificationInit(
        child: MaterialApp(
        scaffoldMessengerKey: messengerKey,
        title: 'Watchly',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const AuthGate(),
        ),
      ),
    );
  }
}

/// Starts push notifications once the provider tree exists.
class _NotificationInit extends StatefulWidget {
  const _NotificationInit({required this.child});

  final Widget child;

  @override
  State<_NotificationInit> createState() => _NotificationInitState();
}

class _NotificationInitState extends State<_NotificationInit> {
  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    context
        .read<NotificationService>()
        .init(messengerKey: messengerKey, currentUid: () => auth.uid)
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

