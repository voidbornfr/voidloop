import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Windows-specific Discord RPC implementation using Win32 Named Pipes
class DiscordRPCWindows {
  int _pipeHandle = INVALID_HANDLE_VALUE;
  bool _isConnected = false;
  int _nonce = 0;

  /// Connect to Discord IPC via Windows Named Pipe
  Future<bool> connect() async {
    if (_isConnected) return true;

    try {
      // Try to connect to Discord's named pipes
      for (int i = 0; i < 10; i++) {
        final pipeName = r'\\.\pipe\discord-ipc-' + i.toString();
        final pipeNamePtr = pipeName.toNativeUtf16();

        try {
          _pipeHandle = CreateFile(
            pipeNamePtr,
            GENERIC_READ | GENERIC_WRITE,
            0,
            nullptr,
            OPEN_EXISTING,
            0,
            NULL,
          );

          if (_pipeHandle != INVALID_HANDLE_VALUE) {
            print('✅ Connected to Discord pipe: $pipeName');
            _isConnected = true;

            // Send handshake
            await _sendHandshake();

            return true;
          }
        } finally {
          free(pipeNamePtr);
        }
      }

      print('❌ Could not connect to any Discord IPC pipe');
      print('ℹ️ Make sure Discord desktop app is running');
      return false;
    } catch (e) {
      print('❌ Error connecting to Discord: $e');
      return false;
    }
  }

  /// Send handshake to Discord
  Future<void> _sendHandshake() async {
    final payload = {
      'v': 1,
      'client_id': '1412351871443533903',
    };

    await _sendFrame(0, payload);
    print('✅ Handshake sent to Discord');
  }

  /// Send a frame to Discord
  Future<bool> _sendFrame(int opcode, Map<String, dynamic> data) async {
    if (!_isConnected || _pipeHandle == INVALID_HANDLE_VALUE) {
      return false;
    }

    try {
      final jsonData = jsonEncode(data);
      final jsonBytes = utf8.encode(jsonData);
      final length = jsonBytes.length;

      // Discord IPC frame format: [opcode (4 bytes)][length (4 bytes)][json data]
      final frameSize = 8 + length;
      final frame = Uint8List(frameSize);

      // Write opcode (little-endian)
      frame[0] = opcode & 0xFF;
      frame[1] = (opcode >> 8) & 0xFF;
      frame[2] = (opcode >> 16) & 0xFF;
      frame[3] = (opcode >> 24) & 0xFF;

      // Write length (little-endian)
      frame[4] = length & 0xFF;
      frame[5] = (length >> 8) & 0xFF;
      frame[6] = (length >> 16) & 0xFF;
      frame[7] = (length >> 24) & 0xFF;

      // Write JSON data
      frame.setRange(8, frameSize, jsonBytes);

      // Write to pipe
      final buffer = calloc<Uint8>(frameSize);
      try {
        for (int i = 0; i < frameSize; i++) {
          buffer[i] = frame[i];
        }

        final bytesWritten = calloc<DWORD>();
        try {
          final result = WriteFile(
            _pipeHandle,
            buffer,
            frameSize,
            bytesWritten,
            nullptr,
          );

          if (result == 0) {
            print('❌ Failed to write to Discord pipe');
            return false;
          }

          return true;
        } finally {
          free(bytesWritten);
        }
      } finally {
        free(buffer);
      }
    } catch (e) {
      print('❌ Error sending frame to Discord: $e');
      return false;
    }
  }

  /// Update Discord presence
  Future<bool> updatePresence({
    required String songName,
    required String artistName,
    required bool isPlaying,
    int? startTimestamp,
    int? endTimestamp,
  }) async {
    if (!_isConnected) {
      final connected = await connect();
      if (!connected) return false;
    }

    try {
      final activity = <String, dynamic>{
        'state': 'by $artistName',
        'details': isPlaying ? '🎵 $songName' : '⏸️ $songName',
        'assets': {
          'large_image': 'voidloop_logo',
          'large_text': 'VoidLoop Music',
          'small_image': isPlaying ? 'play' : 'pause',
          'small_text': isPlaying ? 'Playing' : 'Paused',
        },
        'buttons': [
          {
            'label': 'Listen on VoidLoop',
            'url': 'https://voidloop.app',
          },
        ],
      };

      if (startTimestamp != null && endTimestamp != null) {
        activity['timestamps'] = {
          'start': startTimestamp,
          'end': endTimestamp,
        };
      }

      final payload = {
        'cmd': 'SET_ACTIVITY',
        'args': {
          'pid': pid,
          'activity': activity,
        },
        'nonce': '${_nonce++}',
      };

      final success = await _sendFrame(1, payload);
      if (success) {
        print('✅ Discord presence updated: $songName - $artistName');
      }
      return success;
    } catch (e) {
      print('❌ Error updating Discord presence: $e');
      return false;
    }
  }

  /// Clear Discord presence
  Future<bool> clearPresence() async {
    if (!_isConnected) return false;

    try {
      final payload = {
        'cmd': 'SET_ACTIVITY',
        'args': {
          'pid': pid,
        },
        'nonce': '${_nonce++}',
      };

      return await _sendFrame(1, payload);
    } catch (e) {
      print('❌ Error clearing Discord presence: $e');
      return false;
    }
  }

  /// Disconnect from Discord
  void disconnect() {
    if (_pipeHandle != INVALID_HANDLE_VALUE) {
      CloseHandle(_pipeHandle);
      _pipeHandle = INVALID_HANDLE_VALUE;
      _isConnected = false;
      print('✅ Disconnected from Discord');
    }
  }

  bool get isConnected => _isConnected;
}
