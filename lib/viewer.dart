import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'signaling.dart';

class ViewerPage extends StatefulWidget {
  final String wsUrl, roomId;
  const ViewerPage({super.key, required this.wsUrl, required this.roomId});
  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  final _remote = RTCVideoRenderer();
  Signaling? _sig;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _remote.initialize();
    _sig = Signaling(
      wsUrl: widget.wsUrl, roomId: widget.roomId,
      localRenderer: RTCVideoRenderer()..initialize(), // unused, but ok
      remoteRenderer: _remote, isPublisher: false,
    );
    await _sig!.connect();
    setState(() {});
  }

  @override
  void dispose() {
    _sig?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(title: Text('Viewer (${widget.roomId})')),
      body: RTCVideoView(_remote),
    );
  }
}
