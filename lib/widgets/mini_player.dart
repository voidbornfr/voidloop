import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_service.dart';
import '../services/playlist_service.dart';

class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key});

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  final PlaylistService _playlistService = PlaylistService();
  bool _isDownloaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkDownloadStatus();
  }

  Future<void> _checkDownloadStatus() async {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    if (audioService.currentSong != null) {
      final downloaded = await _playlistService.isSongDownloaded(audioService.currentSong!.id);
      if (mounted) {
        setState(() => _isDownloaded = downloaded);
      }
    }
  }

  Future<void> _toggleDownload() async {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    final song = audioService.currentSong;
    if (song == null) return;

    if (_isDownloaded) {
      await _playlistService.deleteDownloadedSong(song.id);
      if (mounted) {
        setState(() => _isDownloaded = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download deleted')),
        );
      }
    } else {
      final audioUrl = song.downloadUrls.isNotEmpty
          ? song.downloadUrls.last.url
          : song.downloadUrl ?? '';
      
      if (audioUrl.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Downloading...'), duration: Duration(seconds: 1)),
          );
        }
        
        final success = await _playlistService.downloadSong(song, audioUrl);
        
        if (mounted) {
          if (success) {
            setState(() => _isDownloaded = true);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green),
                    SizedBox(width: 8),
                    Text('Download complete ✓'),
                  ],
                ),
                backgroundColor: Color(0xFF1A1A1A),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Download failed')),
            );
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final song = audioService.currentSong;

    if (song == null) return const SizedBox.shrink();

    return Container(
      height: 65,
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        border: Border(
          top: BorderSide(color: Colors.white12, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.zero,
            child: Image.network(
              song.imageUrl,
              width: 65,
              height: 65,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 65,
                height: 65,
                color: Colors.white12,
                child: const Icon(Icons.music_note, color: Colors.white38),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    song.artists.map((a) => a.name).join(', '),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              _isDownloaded ? Icons.check_circle : Icons.download,
              color: _isDownloaded ? Colors.green : Colors.white,
              size: 22,
            ),
            onPressed: _toggleDownload,
            tooltip: _isDownloaded ? 'Downloaded' : 'Download',
          ),
          IconButton(
            icon: const Icon(Icons.skip_previous, color: Colors.white, size: 28),
            onPressed: audioService.playPrevious,
          ),
          IconButton(
            icon: Icon(
              audioService.isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
              size: 32,
            ),
            onPressed: () {
              if (audioService.isPlaying) {
                audioService.pause();
              } else {
                audioService.resume();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.skip_next, color: Colors.white, size: 28),
            onPressed: audioService.playNext,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
