import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../services/playlist_service.dart';
import '../services/audio_service.dart';

class SongOptionsSheet {
  static void show(
    BuildContext context,
    Song song, {
    VoidCallback? onUpdate,
    String? playlistId,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _SongOptionsContent(
        song: song,
        onUpdate: onUpdate,
        playlistId: playlistId,
      ),
    );
  }
}

class _SongOptionsContent extends StatefulWidget {
  final Song song;
  final VoidCallback? onUpdate;
  final String? playlistId;

  const _SongOptionsContent({
    required this.song,
    this.onUpdate,
    this.playlistId,
  });

  @override
  State<_SongOptionsContent> createState() => _SongOptionsContentState();
}

class _SongOptionsContentState extends State<_SongOptionsContent> {
  final PlaylistService _playlistService = PlaylistService();
  bool _isLiked = false;
  bool _isDownloaded = false;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    final liked = await _playlistService.isSongLiked(widget.song.id);
    final downloaded = await _playlistService.isSongDownloaded(widget.song.id);
    setState(() {
      _isLiked = liked;
      _isDownloaded = downloaded;
    });
  }

  Future<void> _toggleLike() async {
    if (_isLiked) {
      await _playlistService.unlikeSong(widget.song.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Removed from liked songs')),
      );
    } else {
      await _playlistService.likeSong(widget.song.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to liked songs')),
      );
    }
    setState(() => _isLiked = !_isLiked);
    widget.onUpdate?.call();
  }

  Future<void> _showAddToPlaylistDialog() async {
    final playlists = await _playlistService.getAllPlaylists();

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Add to Playlist',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (playlists.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'No playlists yet. Create one first!',
                style: TextStyle(color: Colors.white54),
              ),
            )
          else
            ...playlists.map((playlist) => ListTile(
              leading: const Icon(Icons.queue_music, color: Colors.white),
              title: Text(
                playlist.name,
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                '${playlist.songIds.length} songs',
                style: const TextStyle(color: Colors.white54),
              ),
              onTap: () async {
                await _playlistService.addSongToPlaylist(
                  playlist.id,
                  widget.song.id,
                );
                Navigator.pop(context);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added to ${playlist.name}')),
                );
                widget.onUpdate?.call();
              },
            )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Future<void> _toggleDownload() async {
    if (_isDownloaded) {
      await _playlistService.deleteDownloadedSong(widget.song.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Download deleted')),
        );
        setState(() => _isDownloaded = false);
      }
    } else {
      // Show downloading indicator
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Downloading...'), duration: Duration(seconds: 1)),
        );
      }
      
      final audioUrl = widget.song.downloadUrls.isNotEmpty
          ? widget.song.downloadUrls.last.url
          : widget.song.downloadUrl ?? '';
      
      if (audioUrl.isNotEmpty) {
        final success = await _playlistService.downloadSong(widget.song, audioUrl);
        if (mounted) {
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
                backgroundColor: Color(0xFF1A1A1A),
              ),
            );
            setState(() => _isDownloaded = true);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Download failed')),
            );
          }
        }
      }
    }
    widget.onUpdate?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Song info header
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  widget.song.imageUrl,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 60,
                    height: 60,
                    color: Colors.white12,
                    child: const Icon(Icons.music_note, color: Colors.white38),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.song.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.song.artists.map((a) => a.name).join(', '),
                      style: const TextStyle(color: Colors.white54, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.white12, height: 1),
        
        // Options
        ListTile(
          leading: const Icon(Icons.add_to_queue, color: Colors.white),
          title: const Text(
            'Add to Queue',
            style: TextStyle(color: Colors.white),
          ),
          onTap: () {
            final audioService = Provider.of<AudioPlayerService>(context, listen: false);
            audioService.addToQueue(widget.song);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Added "${widget.song.name}" to queue')),
            );
          },
        ),
        ListTile(
          leading: Icon(
            _isLiked ? Icons.favorite : Icons.favorite_border,
            color: _isLiked ? Colors.red : Colors.white,
          ),
          title: Text(
            _isLiked ? 'Remove from Liked Songs' : 'Like',
            style: const TextStyle(color: Colors.white),
          ),
          onTap: _toggleLike,
        ),
        ListTile(
          leading: const Icon(Icons.playlist_add, color: Colors.white),
          title: const Text(
            'Add to Playlist',
            style: TextStyle(color: Colors.white),
          ),
          onTap: _showAddToPlaylistDialog,
        ),
        ListTile(
          leading: Icon(
            _isDownloaded ? Icons.check_circle : Icons.download,
            color: _isDownloaded ? Colors.green : Colors.white,
          ),
          title: Text(
            _isDownloaded ? 'Downloaded ✓' : 'Download',
            style: const TextStyle(color: Colors.white),
          ),
          trailing: _isDownloaded
              ? IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    await _playlistService.deleteDownloadedSong(widget.song.id);
                    if (mounted) {
                      setState(() => _isDownloaded = false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Download deleted')),
                      );
                    }
                  },
                )
              : null,
          onTap: _isDownloaded ? null : _toggleDownload,
        ),
        if (widget.playlistId != null)
          ListTile(
            leading: const Icon(Icons.remove_circle_outline, color: Colors.red),
            title: const Text(
              'Remove from Playlist',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () async {
              await _playlistService.removeSongFromPlaylist(
                widget.playlistId!,
                widget.song.id,
              );
              Navigator.pop(context);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Removed from playlist')),
                );
              }
              widget.onUpdate?.call();
            },
          ),
        const SizedBox(height: 16),
      ],
    );
  }
}
