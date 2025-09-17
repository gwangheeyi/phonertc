import 'dart:convert';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class Signaling {
  final String wsUrl, roomId;
  final RTCVideoRenderer localRenderer, remoteRenderer;
  final bool isPublisher;
  WebSocketChannel? _ch;
  RTCPeerConnection? pc;
  MediaStream? localStream;

  Signaling({
    required this.wsUrl,
    required this.roomId,
    required this.localRenderer,
    required this.remoteRenderer,
    required this.isPublisher,
  });

  Future<void> connect() async {
    _ch = WebSocketChannel.connect(Uri.parse(wsUrl));
    _ch!.stream.listen(_onMsg, onError: (e) => print('ws error $e'));
    _send({'type': 'join', 'room': roomId});

    final config = {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        // {'urls': 'turn:YOUR_TURN_HOST:3478', 'username': 'user', 'credential': 'pass'},
      ]
    };
    pc = await createPeerConnection(config);

    pc!.onIceCandidate = (c) {
      if (c.candidate != null) {
        _send({
          'type': 'ice',
          'room': roomId,
          'candidate': c.candidate,
          'sdpMid': c.sdpMid,
          'sdpMLineIndex': c.sdpMLineIndex,
        });
      }
    };
    pc!.onTrack = (ev) {
      if (ev.streams.isNotEmpty) remoteRenderer.srcObject = ev.streams[0];
    };

    if (isPublisher) {
      final constraints = {
        'audio': true,
        'video': {
          'facingMode': 'user',
          'width': {'ideal': 640},
          'height': {'ideal': 480},
          'frameRate': {'ideal': 15},
        }
      };
      localStream = await navigator.mediaDevices.getUserMedia(constraints);
      localRenderer.srcObject = localStream;
      for (final t in localStream!.getTracks()) {
        await pc!.addTrack(t, localStream!);
      }
      final offer = await pc!.createOffer();
      await pc!.setLocalDescription(offer);
      _send({'type': 'offer', 'room': roomId, 'sdp': offer.sdp});
    }
  }

  Future<void> _onMsg(dynamic data) async {
    final m = jsonDecode(data as String);
    switch (m['type']) {
      case 'offer':
        if (!isPublisher) {
          await pc!
              .setRemoteDescription(RTCSessionDescription(m['sdp'], 'offer'));
          final ans = await pc!.createAnswer();
          await pc!.setLocalDescription(ans);
          _send({'type': 'answer', 'room': roomId, 'sdp': ans.sdp});
        }
        break;
      case 'answer':
        if (isPublisher) {
          await pc!
              .setRemoteDescription(RTCSessionDescription(m['sdp'], 'answer'));
        }
        break;
      case 'ice':
        await pc!.addCandidate(
          RTCIceCandidate(m['candidate'], m['sdpMid'], m['sdpMLineIndex']),
        );
        break;
    }
  }

  void _send(Map<String, dynamic> m) => _ch?.sink.add(jsonEncode(m));
  void sendMessage(Map<String, dynamic> m) => _send(m);

  Future<void> dispose() async {
    try {
      await localStream?.dispose();
    } catch (_) {}
    try {
      await pc?.close();
    } catch (_) {}
    try {
      await _ch?.sink.close();
    } catch (_) {}
    await localRenderer.dispose();
    await remoteRenderer.dispose();
  }
}
