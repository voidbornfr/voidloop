import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_service.dart';
import '../models/song.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    final queue = audioService.queue;
    final currentSong = audioService.currentSong;
    final playlist = audioService.playlist;
    final currentIndex = audioService.currentIndex;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Queue'),
        actions: [
          if (queue.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: () {
                audioService.clearQueue();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Queue cleared')),
                );
              },
            ),
        ],
      ),
      body: ListView(
        children: [
          // Now Playing
          if (currentSong != null) ...[
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Now Playing',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            _QueueSongTile(
              song: currentSong,
              isPlaying: true,
              onTap: null,
              onRemove: null,
            ),
            const Divider(color: Colors.white12, height: 32),
          ],

          // User Queue (Next Up)
          if (queue.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Next Up',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: queue.length,
              onReorder: (oldIndex, newIndex) {
                audioService.reorderQueue(oldIndex, newIndex);
              },
              itemBuilder: (context, index) {
                final song = queue[index];
                return _QueueSongTile(
                  key: ValueKey(song.id + index.toString()),
                  song: song,
                  isPlaying: false,
                  onTap: () => audioService.playFromQueue(index),
                  onRemove: () => audioService.removeFromQueue(index),
                  showDragHandle: true,
                );
              },
            ),
            const Divider(color: Colors.white12, height: 32),
          ],

          // Upcoming from Playlist
          if (playlist.isNotEmpty && currentIndex < playlist.length - 1) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Text(
                    'Upcoming',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _getSourceLabel(audioService.playlistSource),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: playlist.length - currentIndex - 1,
              itemBuilder: (context, index) {
                final actualIndex = currentIndex + index + 1;
                final song = playlist[actualIndex];
                return _QueueSongTile(
                  song: song,
                  isPlaying: false,
                  onTap: null,
                  onRemove: null,
                  showAddToQueue: true,
                  onAddToQueue: () {
                    audioService.addToQueue(song);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Added "${song.name}" to queue')),
                    );
                  },
                );
              },
            ),
          ],

          // Empty state
          if (queue.isEmpty && (playlist.isEmpty || currentIndex >= playlist.length - 1))
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.queue_music, size: 64, color: Colors.white24),
                    SizedBox(height: 16),
                    Text(
                      'Queue is empty',
                      style: TextStyle(color: Colors.white38, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _getSourceLabel(PlaylistSource source) {
    switch (source) {
      case PlaylistSource.search:
        return 'From Search';
      case PlaylistSource.playlist:
        return 'From Playlist';
      case PlaylistSource.album:
        return 'From Album';
      case PlaylistSource.artist:
        return 'From Artist';
      case PlaylistSource.recommendations:
        return 'Recommendations';
      case PlaylistSource.queue:
        return 'Queue';
      case PlaylistSource.homeSection:
        return 'From Home';
    }
  }
}

class _QueueSongTile extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final bool showDragHandle;
  final bool showAddToQueue;
  final VoidCallback? onAddToQueue;

  const _QueueSongTile({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.onTap,
    required this.onRemove,
    this.showDragHandle = false,
    this.showAddToQueue = false,
    this.onAddToQueue,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              song.imageUrl,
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
          if (isPlaying)
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Icon(Icons.play_arrow, color: Colors.white),
            ),
        ],
      ),
      title: Text(
        song.name,
        style: TextStyle(
          color: isPlaying ? Colors.green : Colors.white,
          fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        song.artists.map((a) => a.name).join(', '),
        style: const TextStyle(color: Colors.white54),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDragHandle)
            const Icon(Icons.drag_handle, color: Colors.white54)
          else if (showAddToQueue && onAddToQueue != null)
            IconButton(
              icon: const Icon(Icons.add_to_queue, color: Colors.white54),
              onPressed: onAddToQueue,
            )
          else if (onRemove != null)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white54),
              onPressed: onRemove,
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}
