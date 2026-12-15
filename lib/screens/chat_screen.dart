import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/routes.dart';
import '../models/chat_message.dart';
import '../models/movie.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_controller.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';
import '../widgets/content_width.dart';
import '../widgets/state_views.dart';
import 'call_screen.dart';

/// Real-time discussion room for one movie (Firestore snapshots).
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();
    return ChangeNotifierProvider(
      create: (context) => ChatController(
        context.read<ChatService>(),
        movieId: movie.id,
        movieTitle: movie.title,
        uid: auth.uid ?? '',
        name: auth.displayName,
      ),
      child: _ChatView(movie: movie),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({required this.movie});

  final Movie movie;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _input = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Opening a room subscribes this device to its push notifications.
    context
        .read<NotificationService>()
        .subscribeToMovie(widget.movie.id)
        .catchError((_) {});
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    final error = await context.read<ChatController>().send(text);
    if (error != null && mounted) { showDialog(context: context, builder: (_) => AlertDialog(title: const Text('Chat error'), content: SelectableText(error))); }
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatController>();
    final me = chat.uid;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.movie.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Video call',
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () => Navigator.of(context).push(
              fadeSlideRoute(CallScreen(movie: widget.movie)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _messages(chat, me)),
          SafeArea(
            top: false,
            child: ContentWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        textInputAction: TextInputAction.send,
                        maxLength: 500,
                        maxLines: null,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Write a message...',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Send',
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded),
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

  Widget _messages(ChatController chat, String me) {
    if (chat.loading) return const LoadingView();
    if (chat.error != null && chat.messages.isEmpty) {
      return EmptyView(
        icon: Icons.cloud_off_outlined,
        title: 'Chat unavailable',
        subtitle: chat.error!,
      );
    }
    if (chat.messages.isEmpty) {
      return const EmptyView(
        icon: Icons.forum_outlined,
        title: 'No messages yet',
        subtitle: 'Start the discussion about this movie.',
      );
    }
    return ContentWidth(
      child: ListView.builder(
        reverse: true, // newest at the bottom
        padding: const EdgeInsets.all(12),
        itemCount: chat.messages.length,
        itemBuilder: (context, i) =>
            _Bubble(message: chat.messages[i], mine: chat.messages[i].uid == me),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: mine ? scheme.primary.withValues(alpha: 0.85) : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!mine)
              Text(
                message.name,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: Colors.white70, fontWeight: FontWeight.w700),
              ),
            Text(message.text),
          ],
        ),
      ),
    );
  }
}


