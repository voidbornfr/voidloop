import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../services/audio_service.dart';
import '../services/playlist_service.dart';
import 'song_options_sheet.dart';

class SongListTile extends StatefulWidget {
  final Song song;
  final List<Song> allSongs;
  final int index;
  final String? playlistId;
  final VoidCallback? onUpdate;
  final PlaylistSource? source;

  const SongListTile({
    super.key,
    required this.song,
    required this.allSongs,
    required this.index,
    this.playlistId,
    this.onUpdate,
    this.source,
  });

  @override
  State<SongListTile> createState() => _SongListTileState();
}

class _SongListTileState extends State<SongListTile> {
  bool _isDownloaded = false;
  final PlaylistService _playlistService = PlaylistService();

  @override
  void initState() {
    super.initState();
    _checkDownloadStatus();
  }

  Future<void> _checkDownloadStatus() async {
    final downloaded = await _playlistService.isSongDownloaded(widget.song.id);
    if (mounted) {
      setState(() => _isDownloaded = downloaded);
    }
  }

  void _handleUpdate() {
    _checkDownloadStatus();
    widget.onUpdate?.call();
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    
    return Dismissible(
      key: Key('${widget.song.id}_${widget.index}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        // Add to queue and show feedback
        audioService.addToQueue(widget.song);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.queue_music, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Added "${widget.song.name}" to queue',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF1DB954),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
        
        // Return false to prevent dismissal (keep item visible)
        return false;
      },
      background: Container(
        color: const Color(0xFF1DB954),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.queue_music, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text('Add to Queue', style: TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
      secondaryBackground: Container(
        color: const Color(0xFF1DB954),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.queue_music, color: Colors.white, size: 28),
            SizedBox(height: 4),
            Text('Add to Queue', style: TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.network(
            widget.song.imageUrl,
            width: 50,
            height: 50,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 50,
              height: 50,
              color: Colors.white12,
              child: const Icon(Icons.music_note, color: Colors.white38),
            ),
          ),
        ),
        title: Text(
          widget.song.name,
          style: const TextStyle(color: Colors.white),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          widget.song.artists.map((a) => a.name).join(', '),
          style: const TextStyle(color: Colors.white54),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isDownloaded)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: Icon(Icons.check_circle, color: Colors.green, size: 20),
              ),
            IconButton(
              icon: Icon(
                audioService.currentSong?.id == widget.song.id && audioService.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: Colors.white,
              ),
              onPressed: () {
                if (audioService.currentSong?.id == widget.song.id) {
                  if (audioService.isPlaying) {
                    audioService.pause();
                  } else {
                    audioService.resume();
                  }
                } else {
                  audioService.playSong(widget.song, playlist: widget.allSongs, index: widget.index, source: widget.source);
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onPressed: () {
                SongOptionsSheet.show(
                  context,
                  widget.song,
                  playlistId: widget.playlistId,
                  onUpdate: _handleUpdate,
                );
              },
            ),
          ],
        ),
        onTap: () {
          audioService.playSong(widget.song, playlist: widget.allSongs, index: widget.index, source: widget.source);
        },
      ),
    );
  }
}
