import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_service.dart';
import '../models/song.dart';
import '../widgets/song_list_tile.dart';

class SectionDetailScreen extends StatelessWidget {
  final String sectionTitle;
  final List<dynamic> items;

  const SectionDetailScreen({
    super.key,
    required this.sectionTitle,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    
    // Convert items to songs
    final songs = items
        .where((item) => item['type'] == 'song' || item['downloadUrl'] != null)
        .map((item) {
          try {
            return Song.fromJson(item);
          } catch (e) {
            print('Error parsing song: $e');
            return null;
          }
        })
        .where((song) => song != null)
        .cast<Song>()
        .toList();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          sectionTitle,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
      body: songs.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.music_note, size: 80, color: Colors.white24),
                  SizedBox(height: 20),
                  Text(
                    'No songs in this section',
                    style: TextStyle(color: Colors.white38, fontSize: 18),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          if (songs.isNotEmpty) {
                            audioService.playSong(
                              songs[0],
                              playlist: songs,
                              index: 0,
                              source: PlaylistSource.homeSection,
                            );
                          }
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Play All'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 30,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () {
                          audioService.addMultipleToQueue(songs);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added ${songs.length} songs to queue'),
                              backgroundColor: const Color(0xFF1DB954),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.queue_music),
                        label: const Text('Add All to Queue'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white24,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: songs.length,
                    itemBuilder: (context, index) {
                      return SongListTile(
                        song: songs[index],
                        allSongs: songs,
                        index: index,
                        source: PlaylistSource.homeSection,
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
