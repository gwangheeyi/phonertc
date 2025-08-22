import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'signaling.dart';

class PublisherPage extends StatefulWidget {
  final String wsUrl, roomId;
  const PublisherPage({super.key, required this.wsUrl, required this.roomId});
  @override
  State<PublisherPage> createState() => _PublisherPageState();
}

class _PublisherPageState extends State<PublisherPage> {
  final _local = RTCVideoRenderer();
  final _remote = RTCVideoRenderer();
  Signaling? _sig;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _local.initialize();
    await _remote.initialize();
    _sig = Signaling(
      wsUrl: widget.wsUrl,
      roomId: widget.roomId,
      localRenderer: _local,
      remoteRenderer: _remote,
      isPublisher: true,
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
      appBar: AppBar(title: Text('Publisher (${widget.roomId})')),
      body: Column(children: [
        Expanded(child: RTCVideoView(_local, mirror: false)),
        const Divider(height: 1),
        Expanded(child: RTCVideoView(_remote)),
      ]),
    );
  }
}
