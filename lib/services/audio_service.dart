import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:just_audio_background/just_audio_background.dart';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import '../models/song.dart';
import 'local_storage_service.dart';
import 'playlist_service.dart';
import 'jiosaavn_service.dart';
import 'discord_rpc_service.dart';
import 'audio_player_wrapper.dart' as wrapper;

enum PlaylistSource { search, playlist, album, artist, recommendations, queue, homeSection }

class AudioPlayerService extends ChangeNotifier {
  // Use platform-specific audio player
  final bool _isDesktop = !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  ja.AudioPlayer? _audioPlayer;
  wrapper.AudioPlayerWrapper? _audioPlayerWrapper;
  
  final LocalStorageService _localStorageService = LocalStorageService();
  final PlaylistService _playlistService = PlaylistService();
  final JioSaavnService _jioSaavnService = JioSaavnService();
  final DiscordRPCService _discordRPC = DiscordRPCService();
  
  Song? _currentSong;
  List<Song> _playlist = [];
  List<Song> _queue = []; // User-managed queue
  int _currentIndex = 0;
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  PlaylistSource _playlistSource = PlaylistSource.queue;
  bool _repeatPlaylist = true; // Auto-restart playlist when finished
  bool _autoplayEnabled = true; // Enable autoplay with recommendations
  bool _isLoadingRecommendations = false;
  bool _isInitialized = false;

  AudioPlayerService() {
    _initializeAudioPlayer();
    _initializeAudioSession();
    _initializeDiscordRPC();
  }
  
  void _initializeAudioPlayer() {
    try {
      if (_isDesktop) {
        // Use audioplayers for desktop
        print('🎵 Initializing desktop audio player (audioplayers)...');
        _audioPlayerWrapper = wrapper.AudioPlayerWrapper();
        print('✅ Desktop audio player wrapper created');
        
        _audioPlayerWrapper!.playerStateStream.listen((state) {
          _isPlaying = state.playing;
          _updateDiscordPresence();
          notifyListeners();
        });

        _audioPlayerWrapper!.durationStream.listen((duration) {
          _duration = duration ?? Duration.zero;
          _updateDiscordPresence();
          notifyListeners();
        });

        _audioPlayerWrapper!.positionStream.listen((position) {
          _position = position;
          notifyListeners();
        });

        _audioPlayerWrapper!.processingStateStream.listen((state) {
          if (state == wrapper.ProcessingState.completed) {
            playNext();
          }
        });
        
        print('✅ Desktop audio player initialized successfully');
      } else {
        // Use just_audio for mobile
        print('🎵 Initializing mobile audio player (just_audio)...');
        _audioPlayer = ja.AudioPlayer();
        print('✅ Mobile audio player created');
      
      _audioPlayer!.playerStateStream.listen((state) {
        _isPlaying = state.playing;
        _updateDiscordPresence();
        notifyListeners();
      });

      _audioPlayer!.durationStream.listen((duration) {
        _duration = duration ?? Duration.zero;
        _updateDiscordPresence();
        notifyListeners();
      });

      _audioPlayer!.positionStream.listen((position) {
        _position = position;
        notifyListeners();
      });

      _audioPlayer!.processingStateStream.listen((state) {
        if (state == ja.ProcessingState.completed) {
          playNext();
        }
      });
      
      // Handle playback errors and retry
      _audioPlayer!.playbackEventStream.listen(
        (event) {},
        onError: (Object e, StackTrace stackTrace) {
          print('❌ Playback error: $e');
          _handlePlaybackError(e);
        },
      );
        
        print('✅ Mobile audio player initialized successfully');
      }
    } catch (e) {
      print('❌ Error initializing audio player: $e');
      print('Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }
  
  Future<void> _initializeDiscordRPC() async {
    try {
      await _discordRPC.initialize();
    } catch (e) {
      print('❌ Error initializing Discord RPC: $e');
    }
  }
  
  void _updateDiscordPresence() {
    if (_currentSong != null) {
      _discordRPC.updatePresence(
        song: _currentSong!,
        isPlaying: _isPlaying,
        position: _position,
        duration: _duration,
      );
    }
  }
  
  Future<void> _initializeAudioSession() async {
    if (_isInitialized) return;
    
    // Audio session is only for mobile platforms
    if (_isDesktop) {
      _isInitialized = true;
      print('✅ Desktop audio initialized (no session needed)');
      return;
    }
    
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions: AVAudioSessionCategoryOptions.duckOthers,
        avAudioSessionMode: AVAudioSessionMode.spokenAudio,
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.defaultPolicy,
        avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.music,
          flags: AndroidAudioFlags.none,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
        androidWillPauseWhenDucked: false,
      ));
      
      // Handle audio interruptions (calls, notifications, etc.)
      session.interruptionEventStream.listen((event) {
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              // Lower volume but keep playing
              _audioPlayer?.setVolume(0.3);
              break;
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              // Pause playback
              if (_isPlaying) {
                pause();
              }
              break;
          }
        } else {
          // Interruption ended
          switch (event.type) {
            case AudioInterruptionType.duck:
              // Restore volume
              _audioPlayer?.setVolume(1.0);
              break;
            case AudioInterruptionType.pause:
              // Resume if we should
              if (event.type == AudioInterruptionType.pause) {
                resume();
              }
              break;
            case AudioInterruptionType.unknown:
              break;
          }
        }
      });
      
      // Handle becoming noisy (headphones unplugged)
      session.becomingNoisyEventStream.listen((_) {
        pause();
      });
      
      _isInitialized = true;
      print('✅ Audio session initialized successfully');
    } catch (e) {
      print('❌ Error initializing audio session: $e');
    }
  }
  
  Future<void> _handlePlaybackError(Object error) async {
    print('🔄 Attempting to recover from playback error...');
    
    // Wait a bit before retrying
    await Future.delayed(const Duration(seconds: 2));
    
    // Try to resume playback
    if (_currentSong != null && !_isPlaying) {
      try {
        if (_isDesktop) {
          await _audioPlayerWrapper?.play();
        } else {
          await _audioPlayer?.play();
        }
        print('✅ Playback recovered');
      } catch (e) {
        print('❌ Failed to recover playback: $e');
        // Try playing next song
        playNext();
      }
    }
  }

  Song? get currentSong => _currentSong;
  bool get isPlaying => _isPlaying;
  Duration get duration => _duration;
  Duration get position => _position;
  List<Song> get playlist => _playlist;
  List<Song> get queue => _queue;
  int get currentIndex => _currentIndex;
  PlaylistSource get playlistSource => _playlistSource;
  bool get repeatPlaylist => _repeatPlaylist;
  bool get autoplayEnabled => _autoplayEnabled;
  bool get isLoadingRecommendations => _isLoadingRecommendations;

  Future<void> _trackPlayAction() async {
    if (_currentSong != null) {
      try {
        await _localStorageService.addRecentlyPlayed(_currentSong!.id);
        print('✅ Tracked play for song: ${_currentSong!.name} (ID: ${_currentSong!.id})');
      } catch (e) {
        print('❌ Error tracking play action: $e');
      }
    }
  }

  Future<void> playSong(Song song, {List<Song>? playlist, int? index, PlaylistSource? source, int retryCount = 0}) async {
    try {
      _currentSong = song;
      
      if (playlist != null) {
        _playlist = playlist;
        _currentIndex = index ?? 0;
        _playlistSource = source ?? PlaylistSource.queue;
      }

      // Check if song is downloaded for offline playback
      final offlinePath = await _playlistService.getDownloadedSongPath(song.id);
      final audioUrl = offlinePath ?? song.downloadUrl ?? '';
      
      if (_isDesktop) {
        // Desktop: Use audioplayers
        if (_audioPlayerWrapper == null) {
          throw Exception('Audio player wrapper is null! Desktop audio not initialized.');
        }
        print('🎵 Setting audio source: $audioUrl');
        await _audioPlayerWrapper!.setAudioSource(audioUrl, song: song);
        print('Playing ${offlinePath != null ? "offline" : "online"}: ${song.name}');
        await _audioPlayerWrapper!.play();
      } else {
        // Mobile: Use just_audio with background support
        final artistName = song.artists.isNotEmpty ? song.artists.map((a) => a.name).join(', ') : 'Unknown Artist';
        final audioSource = offlinePath != null
            ? ja.AudioSource.file(
                offlinePath,
                tag: MediaItem(
                  id: song.id,
                  title: song.name,
                  artist: artistName,
                  artUri: Uri.parse(song.imageUrl),
                  duration: song.duration != null ? Duration(seconds: song.duration!) : null,
                ),
              )
            : ja.AudioSource.uri(
                Uri.parse(audioUrl),
                tag: MediaItem(
                  id: song.id,
                  title: song.name,
                  artist: artistName,
                  artUri: Uri.parse(song.imageUrl),
                  duration: song.duration != null ? Duration(seconds: song.duration!) : null,
                ),
              );
        
        await _audioPlayer!.setAudioSource(audioSource);
        print('Playing ${offlinePath != null ? "offline" : "online"}: ${song.name}');
        await _audioPlayer!.play();
      }
      
      // Track immediately when song starts playing
      await _trackPlayAction();
      
      // Update Discord presence
      _updateDiscordPresence();
      
      notifyListeners();
    } catch (e) {
      print('❌ Error playing song (attempt ${retryCount + 1}): $e');
      
      // Retry logic for network errors
      if (retryCount < 3) {
        print('🔄 Retrying in ${(retryCount + 1) * 2} seconds...');
        await Future.delayed(Duration(seconds: (retryCount + 1) * 2));
        await playSong(song, playlist: playlist, index: index, source: source, retryCount: retryCount + 1);
      } else {
        print('❌ Failed to play song after 3 attempts, skipping to next');
        // Skip to next song after multiple failures
        await Future.delayed(const Duration(seconds: 1));
        playNext();
      }
    }
  }

  Future<void> pause() async {
    if (_isDesktop) {
      await _audioPlayerWrapper?.pause();
    } else {
      await _audioPlayer?.pause();
    }
    _updateDiscordPresence();
    notifyListeners();
  }

  Future<void> resume() async {
    if (_isDesktop) {
      await _audioPlayerWrapper?.play();
    } else {
      await _audioPlayer?.play();
    }
    _updateDiscordPresence();
    notifyListeners();
  }

  Future<void> playNext() async {
    // First check if there's a user queue
    if (_queue.isNotEmpty) {
      final nextSong = _queue.removeAt(0);
      await playSong(nextSong, playlist: _playlist, index: _currentIndex, source: _playlistSource);
      return;
    }

    // For search results and home sections, skip to suggestions immediately
    if (_playlistSource == PlaylistSource.search || _playlistSource == PlaylistSource.homeSection) {
      if (_autoplayEnabled && _currentSong != null) {
        await _loadAndPlayRecommendations();
        return;
      }
    }

    // Then check regular playlist (for albums, artists, playlists)
    if (_playlist.isNotEmpty && _currentIndex < _playlist.length - 1) {
      _currentIndex++;
      await playSong(_playlist[_currentIndex], playlist: _playlist, index: _currentIndex, source: _playlistSource);
    } else if (_playlist.isNotEmpty && _currentIndex >= _playlist.length - 1) {
      // End of playlist reached - load recommendations if autoplay is enabled
      if (_autoplayEnabled && _currentSong != null) {
        await _loadAndPlayRecommendations();
      } else if (_repeatPlaylist && _playlist.isNotEmpty) {
        // Restart playlist from beginning
        _currentIndex = 0;
        await playSong(_playlist[0], playlist: _playlist, index: 0, source: _playlistSource);
      }
    } else if (_autoplayEnabled && _currentSong != null) {
      // No playlist, just load recommendations
      await _loadAndPlayRecommendations();
    }
  }

  Future<void> _loadAndPlayRecommendations() async {
    if (_isLoadingRecommendations || _currentSong == null) return;
    
    try {
      _isLoadingRecommendations = true;
      notifyListeners();
      
      print('🎵 Loading recommendations for: ${_currentSong!.name}');
      
      // Try to get recommendations from ReccoBeats API first (better recommendations)
      List<Song> recommendedSongs = [];
      
      try {
        final suggestions = await _jioSaavnService.getSongSuggestions(_currentSong!.id, limit: 30);
        if (suggestions.isNotEmpty) {
          recommendedSongs = suggestions.map((json) => Song.fromJson(json)).toList();
          print('✅ Got ${recommendedSongs.length} recommendations from JioSaavn');
        }
      } catch (e) {
        print('⚠️ Error getting JioSaavn recommendations: $e');
      }
      
      if (recommendedSongs.isNotEmpty) {
        // Shuffle recommendations for variety
        recommendedSongs.shuffle();
        
        _playlist = recommendedSongs;
        _currentIndex = 0;
        _playlistSource = PlaylistSource.recommendations;
        
        await playSong(recommendedSongs[0], playlist: recommendedSongs, index: 0, source: PlaylistSource.recommendations);
        print('🎶 Now playing recommendations: ${recommendedSongs.length} songs queued');
      } else {
        print('❌ No recommendations found');
      }
    } catch (e) {
      print('❌ Error loading recommendations: $e');
    } finally {
      _isLoadingRecommendations = false;
      notifyListeners();
    }
  }

  Future<void> playPrevious() async {
    if (_playlist.isNotEmpty && _currentIndex > 0) {
      _currentIndex--;
      await playSong(_playlist[_currentIndex], playlist: _playlist, index: _currentIndex);
    }
  }

  Future<void> seek(Duration position) async {
    if (_isDesktop) {
      await _audioPlayerWrapper?.seek(position);
    } else {
      await _audioPlayer?.seek(position);
    }
  }

  Future<void> stop() async {
    if (_isDesktop) {
      await _audioPlayerWrapper?.stop();
    } else {
      await _audioPlayer?.stop();
    }
    _currentSong = null;
    await _discordRPC.clearPresence();
    notifyListeners();
  }

  // Queue Management
  void addToQueue(Song song) {
    _queue.add(song);
    notifyListeners();
    print('Added to queue: ${song.name}');
  }

  void addMultipleToQueue(List<Song> songs) {
    _queue.addAll(songs);
    notifyListeners();
    print('Added ${songs.length} songs to queue');
  }

  void removeFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      final removed = _queue.removeAt(index);
      notifyListeners();
      print('Removed from queue: ${removed.name}');
    }
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final song = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, song);
    notifyListeners();
    print('Reordered queue');
  }

  void clearQueue() {
    _queue.clear();
    notifyListeners();
    print('Queue cleared');
  }

  void playFromQueue(int index) {
    if (index >= 0 && index < _queue.length) {
      final song = _queue.removeAt(index);
      playSong(song, playlist: _playlist, index: _currentIndex, source: _playlistSource);
    }
  }

  void toggleRepeat() {
    _repeatPlaylist = !_repeatPlaylist;
    notifyListeners();
    print('Repeat playlist: $_repeatPlaylist');
  }

  void toggleAutoplay() {
    _autoplayEnabled = !_autoplayEnabled;
    notifyListeners();
    print('Autoplay: $_autoplayEnabled');
  }

  // Method to ensure audio player stays active
  Future<void> ensurePlaybackActive() async {
    if (_currentSong != null && !_isPlaying) {
      try {
        print('🔄 Ensuring playback is active...');
        if (_isDesktop) {
          await _audioPlayerWrapper?.play();
        } else {
          await _audioPlayer?.play();
        }
      } catch (e) {
        print('❌ Error ensuring playback: $e');
      }
    }
  }
  
  // Method to handle app lifecycle changes
  Future<void> handleAppLifecycleChange(bool isInBackground) async {
    if (isInBackground) {
      print('📱 App moved to background - maintaining audio session');
      // Ensure audio session stays active
      await _initializeAudioSession();
    } else {
      print('📱 App moved to foreground');
      // Check if playback is still active
      await ensurePlaybackActive();
    }
  }

  @override
  void dispose() {
    if (_isDesktop) {
      _audioPlayerWrapper?.dispose();
    } else {
      _audioPlayer?.dispose();
    }
    _discordRPC.shutdown();
    super.dispose();
  }
}
