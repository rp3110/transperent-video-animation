import 'package:flutter/material.dart';
import 'package:flutter_vap_plus/flutter_vap_plus.dart';
import 'health_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Transparent Health App',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const VapPlayerScreen(),
    const HealthScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.play_circle_outline),
            label: 'VAP Player',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.health_and_safety),
            label: 'Health Data',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.teal,
        onTap: _onItemTapped,
      ),
    );
  }
}

class VapPlayerScreen extends StatefulWidget {
  const VapPlayerScreen({super.key});

  @override
  State<VapPlayerScreen> createState() => _VapPlayerScreenState();
}

class _VapPlayerScreenState extends State<VapPlayerScreen> {
  late VapController vapController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('VAP Player'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: IgnorePointer(
          // VapView can set the width and height through the outer package Container()
          child: VapView(
            onControllerCreated: (controller) {
              vapController = controller;
              _playAsset("images/weddingcarok.mp4");
            },
          ),
        ),
      ),
    );
  }

  /// Play a file from a given path
  Future<void> _playFile(String path) async {
    await vapController.playPath(path);
  }

  /// Play an asset file
  Future<void> _playAsset(String asset) async {
    await vapController.playAsset(asset);
  }

  /// Stop playback
  void stopPlayback() {
    // VapController.stop();
  }
}