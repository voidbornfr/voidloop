import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_service.dart';
import '../services/playlist_service.dart';
import '../widgets/song_options_sheet.dart';
import 'queue_screen.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final PlaylistService _playlistService = PlaylistService();
  bool _isLiked = false;

  @override
  void initState() {
    super.initState();
    _checkIfLiked();
  }

  Future<void> _checkIfLiked() async {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    if (audioService.currentSong != null) {
      final liked = await _playlistService.isSongLiked(audioService.currentSong!.id);
      setState(() => _isLiked = liked);
    }
  }

  Future<void> _toggleLike(String songId) async {
    if (_isLiked) {
      await _playlistService.unlikeSong(songId);
    } else {
      await _playlistService.likeSong(songId);
    }
    setState(() => _isLiked = !_isLiked);
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final song = audioService.currentSong;

    if (song == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black),
        body: const Center(
          child: Text('No song playing', style: TextStyle(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down, size: 32),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.queue_music),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QueueScreen()),
              );
            },
          ),
          IconButton(
            icon: Icon(
              _isLiked ? Icons.favorite : Icons.favorite_border,
              color: _isLiked ? Colors.red : Colors.white,
            ),
            onPressed: () => _toggleLike(song.id),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {
              SongOptionsSheet.show(context, song, onUpdate: _checkIfLiked);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const Spacer(),
          // Album Art
          Container(
            margin: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.1),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                song.imageUrl,
                width: 300,
                height: 300,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 300,
                  height: 300,
                  color: Colors.white12,
                  child: const Icon(Icons.music_note, size: 100, color: Colors.white38),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          // Song Info
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                Text(
                  song.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  song.artists.map((a) => a.name).join(', '),
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          // Progress Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                SliderTheme(
                  data: const SliderThemeData(
                    trackHeight: 3,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 14),
                    activeTrackColor: Colors.white,
                    inactiveTrackColor: Colors.white24,
                    thumbColor: Colors.white,
                  ),
                  child: Slider(
                    value: audioService.position.inSeconds.toDouble(),
                    max: audioService.duration.inSeconds.toDouble().clamp(1, double.infinity),
                    onChanged: (value) {
                      audioService.seek(Duration(seconds: value.toInt()));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(audioService.position),
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      Text(
                        _formatDuration(audioService.duration),
                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FutureBuilder<bool>(
                  future: _playlistService.isSongDownloaded(song.id),
                  builder: (context, snapshot) {
                    final isDownloaded = snapshot.data ?? false;
                    return IconButton(
                      icon: Icon(
                        isDownloaded ? Icons.check_circle : Icons.download,
                        color: isDownloaded ? Colors.green : Colors.white70,
                      ),
                      iconSize: 28,
                      onPressed: () async {
                        if (isDownloaded) {
                          await _playlistService.deleteDownloadedSong(song.id);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Download deleted')),
                          );
                        } else {
                          final audioUrl = song.downloadUrls.isNotEmpty
                              ? song.downloadUrls.last.url
                              : song.downloadUrl ?? '';
                          if (audioUrl.isNotEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Downloading...'), duration: Duration(seconds: 1)),
                            );
                            final success = await _playlistService.downloadSong(song, audioUrl);
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Row(
                                    children: [
                                      Icon(Icons.check_circle, color: Colors.green),
                                      SizedBox(width: 8),
                                      Text('Download complete ✓'),
                                    ],
                                  ),
                                ),
                              );
                            }
                          }
                        }
                        setState(() {});
                      },
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.skip_previous, color: Colors.white),
                  iconSize: 40,
                  onPressed: audioService.playPrevious,
                ),
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: IconButton(
                    icon: Icon(
                      audioService.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.black,
                    ),
                    iconSize: 40,
                    onPressed: () {
                      if (audioService.isPlaying) {
                        audioService.pause();
                      } else {
                        audioService.resume();
                      }
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.skip_next, color: Colors.white),
                  iconSize: 40,
                  onPressed: audioService.playNext,
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.repeat,
                        color: audioService.repeatPlaylist ? Colors.green : Colors.white70,
                      ),
                      iconSize: 28,
                      onPressed: () {
                        audioService.toggleRepeat();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              audioService.repeatPlaylist
                                  ? 'Repeat enabled'
                                  : 'Repeat disabled',
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.auto_awesome,
                        color: audioService.autoplayEnabled ? Colors.green : Colors.white70,
                      ),
                      iconSize: 28,
                      onPressed: () {
                        audioService.toggleAutoplay();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              audioService.autoplayEnabled
                                  ? 'Autoplay enabled - Recommendations will play'
                                  : 'Autoplay disabled',
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
