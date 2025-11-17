import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/song.dart';
import 'discord_rpc_windows.dart' if (dart.library.html) 'discord_rpc_stub.dart';

class DiscordRPCService {
  static final DiscordRPCService _instance = DiscordRPCService._internal();
  factory DiscordRPCService() => _instance;
  DiscordRPCService._internal();

  DiscordRPCWindows? _windowsRPC;
  bool _isInitialized = false;
  bool _isConnected = false;
  Timer? _updateTimer;

  /// Initialize Discord RPC
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Check platform
      if (kIsWeb) {
        print('ℹ️ Discord RPC is not available on web');
        return;
      }

      if (Platform.isWindows) {
        print('🎮 Initializing Discord RPC for Windows...');
        _windowsRPC = DiscordRPCWindows();
        _isConnected = await _windowsRPC!.connect();
        
        if (_isConnected) {
          _isInitialized = true;
          print('✅ Discord RPC initialized successfully on Windows');
          await _setIdlePresence();
        } else {
          print('⚠️ Could not connect to Discord');
          print('ℹ️ Make sure Discord desktop app is running');
        }
        return;
      }

      if (Platform.isAndroid || Platform.isIOS) {
        print('ℹ️ Discord RPC: Mobile platforms use Discord app deep linking');
        print('ℹ️ Rich Presence requires Discord desktop app running on same network');
        print('ℹ️ This is a Discord API limitation, not a VoidLoop limitation');
        // Mobile doesn't support native Discord RPC due to Discord's API restrictions
        // Discord RPC only works with desktop Discord client via IPC/named pipes
        _isInitialized = true; // Mark as initialized to prevent repeated attempts
        return;
      }

      // macOS and Linux
      print('ℹ️ Discord RPC: macOS/Linux support not implemented yet');
      print('ℹ️ Would require Unix socket implementation');
    } catch (e) {
      print('❌ Error initializing Discord RPC: $e');
      _isInitialized = false;
      _isConnected = false;
    }
  }

  /// Update presence when a song is playing
  Future<void> updatePresence({
    required Song song,
    required bool isPlaying,
    Duration? position,
    Duration? duration,
  }) async {
    if (!_isInitialized || !_isConnected) {
      await initialize();
      if (!_isInitialized || !_isConnected) return;
    }

    try {
      final artistName = song.artists.isNotEmpty
          ? song.artists.map((a) => a.name).join(', ')
          : 'Unknown Artist';

      // Calculate timestamps for progress bar
      int? startTimestamp;
      int? endTimestamp;

      if (isPlaying && position != null && duration != null && duration.inSeconds > 0) {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        startTimestamp = now - position.inSeconds;
        endTimestamp = startTimestamp + duration.inSeconds;
      }

      if (Platform.isWindows && _windowsRPC != null) {
        await _windowsRPC!.updatePresence(
          songName: song.name,
          artistName: artistName,
          isPlaying: isPlaying,
          startTimestamp: startTimestamp,
          endTimestamp: endTimestamp,
        );
      }
    } catch (e) {
      print('❌ Error updating Discord presence: $e');
      _isConnected = false;
    }
  }

  /// Set idle presence
  Future<void> _setIdlePresence() async {
    if (!_isInitialized) return;

    try {
      if (Platform.isWindows && _windowsRPC != null) {
        await _windowsRPC!.updatePresence(
          songName: 'Idle',
          artistName: 'Browsing music',
          isPlaying: false,
        );
      }
    } catch (e) {
      print('❌ Error setting idle presence: $e');
    }
  }

  /// Clear presence (show nothing)
  Future<void> clearPresence() async {
    if (!_isInitialized) return;

    try {
      if (Platform.isWindows && _windowsRPC != null) {
        await _windowsRPC!.clearPresence();
      }
    } catch (e) {
      print('❌ Error clearing Discord presence: $e');
    }
  }

  /// Start periodic updates for playing songs
  void startPeriodicUpdates({
    required Song song,
    required bool Function() isPlayingCallback,
    required Duration Function() positionCallback,
    required Duration Function() durationCallback,
  }) {
    _updateTimer?.cancel();

    // Update every 15 seconds to keep presence fresh
    _updateTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      if (isPlayingCallback()) {
        await updatePresence(
          song: song,
          isPlaying: true,
          position: positionCallback(),
          duration: durationCallback(),
        );
      }
    });
  }

  /// Stop periodic updates
  void stopPeriodicUpdates() {
    _updateTimer?.cancel();
    _updateTimer = null;
  }

  /// Shutdown Discord RPC
  Future<void> shutdown() async {
    stopPeriodicUpdates();
    
    if (Platform.isWindows && _windowsRPC != null) {
      _windowsRPC!.disconnect();
    }
    
    _isInitialized = false;
    _isConnected = false;
  }

  /// Check if Discord RPC is available and connected
  bool get isAvailable => _isInitialized && _isConnected;
}
