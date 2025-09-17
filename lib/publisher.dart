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
  
  // Zoom controllers for both videos
  final TransformationController _localZoomController = TransformationController();
  final TransformationController _remoteZoomController = TransformationController();
  
  // Camera and audio controls
  bool _isMuted = false;
  bool _isFrontCamera = true;
  
  // Video view modes: 0 = remote only, 1 = both, 2 = local only
  int _viewMode = 1;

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
    _localZoomController.dispose();
    _remoteZoomController.dispose();
    super.dispose();
  }
  
  // Zoom functions
  void _zoomIn(TransformationController controller) {
    final Matrix4 matrix = controller.value.clone();
    matrix.scale(1.2);
    controller.value = matrix;
  }
  
  void _zoomOut(TransformationController controller) {
    final Matrix4 matrix = controller.value.clone();
    matrix.scale(0.8);
    controller.value = matrix;
  }
  
  void _resetZoom(TransformationController controller) {
    controller.value = Matrix4.identity();
  }
  
  // Camera and audio control functions
  void _toggleMute() async {
    setState(() {
      _isMuted = !_isMuted;
    });
    
    if (_sig?.localStream != null) {
      final audioTracks = _sig!.localStream!.getAudioTracks();
      for (final track in audioTracks) {
        track.enabled = !_isMuted;
      }
    }
  }
  
  void _toggleCamera() async {
    if (_sig?.localStream != null) {
      // Stop current video tracks
      final videoTracks = _sig!.localStream!.getVideoTracks();
      for (final track in videoTracks) {
        track.stop();
        _sig!.localStream!.removeTrack(track);
      }
      
      // Remove old tracks from peer connection
      final senders = await _sig!.pc!.getSenders();
      for (final sender in senders) {
        if (sender.track?.kind == 'video') {
          await _sig!.pc!.removeTrack(sender);
        }
      }
      
      // Toggle camera state
      setState(() {
        _isFrontCamera = !_isFrontCamera;
      });
      
      // Get new camera stream
      final constraints = {
        'audio': !_isMuted,
        'video': {
          'facingMode': _isFrontCamera ? 'user' : 'environment',
          'width': {'ideal': 640},
          'height': {'ideal': 480},
          'frameRate': {'ideal': 15},
        }
      };
      
      try {
        final newStream = await navigator.mediaDevices.getUserMedia(constraints);
        _sig!.localStream = newStream;
        _local.srcObject = newStream;
        
        // Add new video tracks to peer connection
        final videoTracks = newStream.getVideoTracks();
        for (final track in videoTracks) {
          await _sig!.pc!.addTrack(track, newStream);
        }
        
        // Create new offer to update the connection
        final offer = await _sig!.pc!.createOffer();
        await _sig!.pc!.setLocalDescription(offer);
        _sig!.sendMessage({'type': 'offer', 'room': _sig!.roomId, 'sdp': offer.sdp});
        
      } catch (e) {
        print('Error switching camera: $e');
        // Revert the state if switching failed
        setState(() {
          _isFrontCamera = !_isFrontCamera;
        });
      }
    }
  }
  
  // Video view mode toggle function
  void _toggleViewMode() {
    setState(() {
      _viewMode = (_viewMode + 1) % 3;
    });
  }
  
  // Get the appropriate icon for current view mode
  IconData _getViewModeIcon() {
    switch (_viewMode) {
      case 0: return Icons.visibility; // Remote only
      case 1: return Icons.view_agenda; // Both videos
      case 2: return Icons.videocam; // Local only
      default: return Icons.view_agenda;
    }
  }
  
  // Get tooltip text for current view mode
  String _getViewModeTooltip() {
    switch (_viewMode) {
      case 0: return 'Remote Only';
      case 1: return 'Both Videos';
      case 2: return 'Your Video Only';
      default: return 'Both Videos';
    }
  }
  
  // Build video layout based on current view mode
  Widget _buildVideoLayout() {
    switch (_viewMode) {
      case 0: // Remote only
        return _buildRemoteOnlyLayout();
      case 1: // Both videos
        return _buildBothVideosLayout();
      case 2: // Local only
        return _buildLocalOnlyLayout();
      default:
        return _buildBothVideosLayout();
    }
  }
  
  // Remote video only layout
  Widget _buildRemoteOnlyLayout() {
    return Column(children: [
      Expanded(
        child: Container(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                color: Colors.black54,
                child: Row(
                  children: [
                    Icon(Icons.visibility, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Remote Video', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  transformationController: _remoteZoomController,
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: RTCVideoView(_remote),
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
  
  // Both videos layout (original)
  Widget _buildBothVideosLayout() {
    return Column(children: [
      // Remote viewer's video (top) - half screen
      Expanded(
        child: Container(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                color: Colors.black54,
                child: Row(
                  children: [
                    Icon(Icons.visibility, color: Colors.white, size: 18),
                    SizedBox(width: 8),
                    Text('Remote Video', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  transformationController: _remoteZoomController,
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: RTCVideoView(_remote),
                ),
              ),
            ],
          ),
        ),
      ),
      const Divider(height: 2, color: Colors.grey),
      // Publisher's own video (bottom) - half screen
      Expanded(
        child: Container(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Colors.black54,
                child: Row(
                  children: [
                    Icon(Icons.videocam, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text('Your Video', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                    Spacer(),
                    // Mute/Unmute button
                    GestureDetector(
                      onTap: _toggleMute,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          _isMuted ? Icons.mic_off : Icons.mic,
                          color: _isMuted ? Colors.red : Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    // Camera switch button
                    GestureDetector(
                      onTap: _toggleCamera,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          _isFrontCamera ? Icons.camera_front : Icons.camera_rear,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  transformationController: _localZoomController,
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: RTCVideoView(_local, mirror: false),
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }
  
  // Local video only layout
  Widget _buildLocalOnlyLayout() {
    return Column(children: [
      Expanded(
        child: Container(
          width: double.infinity,
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Colors.black54,
                child: Row(
                  children: [
                    Icon(Icons.videocam, color: Colors.white, size: 16),
                    SizedBox(width: 6),
                    Text('Your Video', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                    Spacer(),
                    // Mute/Unmute button
                    GestureDetector(
                      onTap: _toggleMute,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          _isMuted ? Icons.mic_off : Icons.mic,
                          color: _isMuted ? Colors.red : Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    SizedBox(width: 4),
                    // Camera switch button
                    GestureDetector(
                      onTap: _toggleCamera,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          _isFrontCamera ? Icons.camera_front : Icons.camera_rear,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  transformationController: _localZoomController,
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: RTCVideoView(_local, mirror: false),
                ),
              ),
            ],
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Video Call (${widget.roomId})'),
        actions: [
          // Video view mode toggle button
          IconButton(
            onPressed: _toggleViewMode,
            icon: Icon(_getViewModeIcon()),
            tooltip: _getViewModeTooltip(),
          ),
          // Remote video zoom controls
          PopupMenuButton<String>(
            icon: Icon(Icons.zoom_in),
            tooltip: 'Remote Video Zoom',
            onSelected: (value) {
              switch (value) {
                case 'zoom_in':
                  _zoomIn(_remoteZoomController);
                  break;
                case 'zoom_out':
                  _zoomOut(_remoteZoomController);
                  break;
                case 'reset':
                  _resetZoom(_remoteZoomController);
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'zoom_in', child: Text('Remote: Zoom In')),
              PopupMenuItem(value: 'zoom_out', child: Text('Remote: Zoom Out')),
              PopupMenuItem(value: 'reset', child: Text('Remote: Reset Zoom')),
            ],
          ),
          // Local video zoom controls
          PopupMenuButton<String>(
            icon: Icon(Icons.zoom_out),
            tooltip: 'Your Video Zoom',
            onSelected: (value) {
              switch (value) {
                case 'zoom_in':
                  _zoomIn(_localZoomController);
                  break;
                case 'zoom_out':
                  _zoomOut(_localZoomController);
                  break;
                case 'reset':
                  _resetZoom(_localZoomController);
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'zoom_in', child: Text('Your Video: Zoom In')),
              PopupMenuItem(value: 'zoom_out', child: Text('Your Video: Zoom Out')),
              PopupMenuItem(value: 'reset', child: Text('Your Video: Reset Zoom')),
            ],
          ),
        ],
      ),
      body: _buildVideoLayout(),
    );
  }
}
