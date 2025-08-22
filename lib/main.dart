import 'package:flutter/material.dart';
import 'publisher.dart';
import 'viewer.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WebRTC Minimal',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Change this to your signaling server IP/port
  final _ws = TextEditingController(text: 'ws://192.168.0.10:8081');
  final _room = TextEditingController(text: 'room1');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('WebRTC Minimal')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _ws,
              decoration: const InputDecoration(
                labelText: 'Signaling WS URL',
                hintText: 'ws://<host>:8081',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _room,
              decoration: const InputDecoration(
                labelText: 'Room ID',
                hintText: 'room1',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PublisherPage(
                            wsUrl: _ws.text.trim(),
                            roomId: _room.text.trim(),
                          ),
                        ),
                      );
                    },
                    child: const Text('📷 Publisher'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ViewerPage(
                            wsUrl: _ws.text.trim(),
                            roomId: _room.text.trim(),
                          ),
                        ),
                      );
                    },
                    child: const Text('📺 Viewer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
