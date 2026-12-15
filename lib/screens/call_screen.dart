import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/constants.dart';
import '../models/movie.dart';
import '../widgets/state_views.dart';

/// Group video call for a movie room ("watch and talk together"),
/// powered by the Agora RTC SDK. Everybody who opens the call for the same
/// movie joins the same channel: movie_<id>.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.movie});

  final Movie movie;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  RtcEngine? _engine;
  final List<int> _remoteUids = [];
  bool _joined = false;
  bool _muted = false;
  String? _error;

  String get _channel => 'movie_${widget.movie.id}';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (Env.agoraAppId.isEmpty) {
      setState(() => _error =
          'Video calling is not configured. Run the app with --dart-define=AGORA_APP_ID=<your app id>.');
      return;
    }
    final perms = await [Permission.camera, Permission.microphone].request();
    if (!perms.values.every((s) => s.isGranted)) {
      if (mounted) {
        setState(() => _error = 'Camera and microphone permissions are required.');
      }
      return;
    }
    try {
      final engine = createAgoraRtcEngine();
      _engine = engine;
      await engine.initialize(const RtcEngineContext(
        appId: Env.agoraAppId,
        channelProfile: ChannelProfileType.channelProfileCommunication,
      ));
      engine.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          if (mounted) setState(() => _joined = true);
        },
        onUserJoined: (connection, uid, elapsed) {
          if (mounted) setState(() => _remoteUids.add(uid));
        },
        onUserOffline: (connection, uid, reason) {
          if (mounted) setState(() => _remoteUids.remove(uid));
        },
        onError: (err, msg) {
          if (mounted) setState(() => _error = 'Call error: $msg');
        },
      ));
      await engine.enableVideo();
      await engine.startPreview();
      await engine.joinChannel(
        token: '', // App ID in "testing mode" needs no token
        channelId: _channel,
        uid: 0,
        options: const ChannelMediaOptions(
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          channelProfile: ChannelProfileType.channelProfileCommunication,
        ),
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not start the call.');
    }
  }

  Future<void> _hangUp() async {
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      await engine.leaveChannel();
      await engine.release();
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    final engine = _engine;
    _engine = null;
    if (engine != null) {
      engine.leaveChannel().then((_) => engine.release());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final engine = _engine;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text('Call: ${widget.movie.title}', overflow: TextOverflow.ellipsis),
        backgroundColor: Colors.transparent,
      ),
      body: _error != null
          ? EmptyView(
              icon: Icons.videocam_off_outlined,
              title: 'Call unavailable',
              subtitle: _error!,
            )
          : engine == null || !_joined
              ? const LoadingView()
              : Stack(
                  children: [
                    Positioned.fill(
                      child: _remoteUids.isEmpty
                          ? const Center(
                              child: Text(
                                'Waiting for others to joinâ€¦',
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : AgoraVideoView(
                              controller: VideoViewController.remote(
                                rtcEngine: engine,
                                canvas: VideoCanvas(uid: _remoteUids.first),
                                connection: RtcConnection(channelId: _channel),
                              ),
                            ),
                    ),
                    Positioned(
                      right: 16,
                      top: 16,
                      width: 110,
                      height: 150,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AgoraVideoView(
                          controller: VideoViewController(
                            rtcEngine: engine,
                            canvas: const VideoCanvas(uid: 0),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 32,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            tooltip: _muted ? 'Unmute' : 'Mute',
                            icon: Icon(_muted ? Icons.mic_off : Icons.mic),
                            onPressed: () async {
                              setState(() => _muted = !_muted);
                              await engine.muteLocalAudioStream(_muted);
                            },
                          ),
                          const SizedBox(width: 20),
                          IconButton.filled(
                            tooltip: 'End call',
                            style: IconButton.styleFrom(backgroundColor: Colors.red),
                            icon: const Icon(Icons.call_end),
                            onPressed: _hangUp,
                          ),
                          const SizedBox(width: 20),
                          IconButton.filledTonal(
                            tooltip: 'Switch camera',
                            icon: const Icon(Icons.cameraswitch_outlined),
                            onPressed: () => engine.switchCamera(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

