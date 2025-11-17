import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../services/jiosaavn_service.dart';
import '../services/playlist_service.dart';
import '../services/audio_service.dart';
import '../widgets/song_list_tile.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';

class LikedSongsScreen extends StatefulWidget {
  const LikedSongsScreen({super.key});

  @override
  State<LikedSongsScreen> createState() => _LikedSongsScreenState();
}

class _LikedSongsScreenState extends State<LikedSongsScreen> {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  final PlaylistService _playlistService = PlaylistService();
  
  List<Song> _songs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLikedSongs();
  }

  Future<void> _loadLikedSongs() async {
    setState(() => _isLoading = true);
    
    final likedSongIds = await _playlistService.getLikedSongIds();
    final songs = <Song>[];
    
    for (var songId in likedSongIds) {
      try {
        final songData = await _jioSaavnService.getSongById(songId);
        if (songData.isNotEmpty) {
          songs.add(Song.fromJson(songData));
        }
      } catch (e) {
        print('Error loading song $songId: $e');
      }
    }
    
    setState(() {
      _songs = songs;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.purple, Colors.black],
                  ),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 60),
                    Icon(Icons.favorite, size: 100, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Liked Songs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_songs.length} songs',
                    style: const TextStyle(color: Colors.white54, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  if (_songs.isNotEmpty)
                    ElevatedButton.icon(
                      onPressed: () {
                        audioService.playSong(_songs[0], playlist: _songs, index: 0, source: PlaylistSource.playlist);
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            )
          else if (_songs.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.favorite_border, size: 80, color: Colors.white24),
                    SizedBox(height: 20),
                    Text(
                      'No liked songs yet',
                      style: TextStyle(color: Colors.white38, fontSize: 18),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final song = _songs[index];
                  return SongListTile(
                    song: song,
                    allSongs: _songs,
                    index: index,
                    onUpdate: _loadLikedSongs,
                  );
                },
                childCount: _songs.length,
              ),
            ),
            if (audioService.currentSong != null)
              const SliverPadding(padding: EdgeInsets.only(bottom: 65)),
          ],
        ),
        if (audioService.currentSong != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PlayerScreen()),
                );
              },
              child: const MiniPlayer(),
            ),
          ),
        ],
      ),
    );
  }
}
