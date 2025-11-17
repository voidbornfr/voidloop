import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:audioplayers/audioplayers.dart' as ap;
import '../models/song.dart';

/// Platform-aware audio player wrapper
/// Uses just_audio on mobile, audioplayers on desktop
class AudioPlayerWrapper {
  // Mobile player (just_audio)
  ja.AudioPlayer? _justAudioPlayer;
  
  // Desktop player (audioplayers)
  ap.AudioPlayer? _audioPlayersPlayer;
  
  // Platform detection
  final bool _isDesktop = !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  
  // State streams
  final _playerStateController = StreamController<PlayerState>.broadcast();
  final _durationController = StreamController<Duration?>.broadcast();
  final _positionController = StreamController<Duration>.broadcast();
  final _processingStateController = StreamController<ProcessingState>.broadcast();
  
  // Current state
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  Timer? _positionTimer;
  
  AudioPlayerWrapper() {
    if (_isDesktop) {
      _initAudioPlayers();
    } else {
      _initJustAudio();
    }
  }
  
  void _initJustAudio() {
    _justAudioPlayer = ja.AudioPlayer();
    
    _justAudioPlayer!.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _playerStateController.add(PlayerState(playing: state.playing));
    });
    
    _justAudioPlayer!.durationStream.listen((duration) {
      _duration = duration ?? Duration.zero;
      _durationController.add(duration);
    });
    
    _justAudioPlayer!.positionStream.listen((position) {
      _position = position;
      _positionController.add(position);
    });
    
    _justAudioPlayer!.processingStateStream.listen((state) {
      ProcessingState processingState;
      switch (state) {
        case ja.ProcessingState.completed:
          processingState = ProcessingState.completed;
          break;
        case ja.ProcessingState.ready:
          processingState = ProcessingState.ready;
          break;
        case ja.ProcessingState.buffering:
          processingState = ProcessingState.buffering;
          break;
        case ja.ProcessingState.loading:
          processingState = ProcessingState.loading;
          break;
        default:
          processingState = ProcessingState.idle;
      }
      _processingStateController.add(processingState);
    });
  }
  
  void _initAudioPlayers() {
    _audioPlayersPlayer = ap.AudioPlayer();
    
    _audioPlayersPlayer!.onPlayerStateChanged.listen((state) {
      _isPlaying = state == ap.PlayerState.playing;
      _playerStateController.add(PlayerState(playing: _isPlaying));
      
      if (state == ap.PlayerState.completed) {
        _processingStateController.add(ProcessingState.completed);
      }
    });
    
    _audioPlayersPlayer!.onDurationChanged.listen((duration) {
      _duration = duration;
      _durationController.add(duration);
    });
    
    _audioPlayersPlayer!.onPositionChanged.listen((position) {
      _position = position;
      _positionController.add(position);
    });
  }
  
  // Unified API
  Stream<PlayerState> get playerStateStream => _playerStateController.stream;
  Stream<Duration?> get durationStream => _durationController.stream;
  Stream<Duration> get positionStream => _positionController.stream;
  Stream<ProcessingState> get processingStateStream => _processingStateController.stream;
  
  bool get isPlaying => _isPlaying;
  Duration get duration => _duration;
  Duration get position => _position;
  
  Future<void> setAudioSource(String url, {Song? song}) async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.setSourceUrl(url);
    } else {
      final audioSource = ja.AudioSource.uri(Uri.parse(url));
      await _justAudioPlayer!.setAudioSource(audioSource);
    }
  }
  
  Future<void> play() async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.resume();
    } else {
      await _justAudioPlayer!.play();
    }
  }
  
  Future<void> pause() async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.pause();
    } else {
      await _justAudioPlayer!.pause();
    }
  }
  
  Future<void> stop() async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.stop();
    } else {
      await _justAudioPlayer!.stop();
    }
  }
  
  Future<void> seek(Duration position) async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.seek(position);
    } else {
      await _justAudioPlayer!.seek(position);
    }
  }
  
  Future<void> setVolume(double volume) async {
    if (_isDesktop) {
      await _audioPlayersPlayer!.setVolume(volume);
    } else {
      await _justAudioPlayer!.setVolume(volume);
    }
  }
  
  void dispose() {
    _positionTimer?.cancel();
    _playerStateController.close();
    _durationController.close();
    _positionController.close();
    _processingStateController.close();
    
    if (_isDesktop) {
      _audioPlayersPlayer?.dispose();
    } else {
      _justAudioPlayer?.dispose();
    }
  }
}

// Unified state classes
class PlayerState {
  final bool playing;
  PlayerState({required this.playing});
}

enum ProcessingState {
  idle,
  loading,
  buffering,
  ready,
  completed,
}
