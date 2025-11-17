import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../services/audio_service.dart';
import '../services/playlist_service.dart';

class SongCard extends StatelessWidget {
  final Song song;
  final List<Song> allSongs;
  final int index;
  final PlaylistSource? source;

  const SongCard({
    super.key,
    required this.song,
    required this.allSongs,
    required this.index,
    this.source,
  });

  void _showAddToPlaylistDialog(BuildContext context) async {
    final playlistService = PlaylistService();
    final playlists = await playlistService.getAllPlaylists();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Add to Playlist',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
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
              title: Text(playlist.name, style: const TextStyle(color: Colors.white)),
              subtitle: Text('${playlist.songIds.length} songs', style: const TextStyle(color: Colors.white54)),
              onTap: () async {
                await playlistService.addSongToPlaylist(playlist.id, song.id);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added to ${playlist.name}')),
                );
              },
            )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);

    return GestureDetector(
      onTap: () {
        audioService.playSong(song, playlist: allSongs, index: index, source: source);
      },
      onLongPress: () {
        SongOptionsSheet.show(context, song);
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    song.imageUrl,
                    width: 160,
                    height: 160,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 160,
                      height: 160,
                      color: Colors.white12,
                      child: const Icon(Icons.music_note, size: 50, color: Colors.white38),
                    ),
                  ),
                ),
                if (audioService.currentSong?.id == song.id)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.equalizer,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              song.name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              song.artists.map((a) => a.name).join(', '),
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
