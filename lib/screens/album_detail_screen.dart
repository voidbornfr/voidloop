import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/jiosaavn_service.dart';
import '../services/audio_service.dart';
import '../models/song.dart';
import '../widgets/song_list_tile.dart';

class AlbumDetailScreen extends StatefulWidget {
  final String albumId;
  final String albumName;
  final String? albumImage;

  const AlbumDetailScreen({
    super.key,
    required this.albumId,
    required this.albumName,
    this.albumImage,
  });

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  Map<String, dynamic> _albumData = {};
  List<Song> _songs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbumDetails();
  }

  Future<void> _loadAlbumDetails() async {
    setState(() => _isLoading = true);
    
    try {
      final albumData = await _jioSaavnService.getAlbumById(widget.albumId);
      final songs = albumData['songs'] as List?;
      
      setState(() {
        _albumData = albumData;
        _songs = songs?.map((s) => Song.fromJson(s)).toList() ?? [];
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading album: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);

    return Scaffold(
      backgroundColor: Colors.black,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: Colors.black,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey[900]!, Colors.black],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: widget.albumImage != null
                          ? Image.network(
                              widget.albumImage!,
                              width: 180,
                              height: 180,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 180,
                                height: 180,
                                color: Colors.grey[800],
                                child: const Icon(Icons.album, size: 80, color: Colors.white38),
                              ),
                            )
                          : Container(
                              width: 180,
                              height: 180,
                              color: Colors.grey[800],
                              child: const Icon(Icons.album, size: 80, color: Colors.white38),
                            ),
                    ),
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
                  Text(
                    _albumData['name'] ?? widget.albumName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_albumData['description'] != null)
                    Text(
                      _albumData['description'],
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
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
                        audioService.playSong(_songs[0], playlist: _songs, index: 0, source: PlaylistSource.album);
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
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
                  );
                },
                childCount: _songs.length,
              ),
            ),
        ],
      ),
    );
  }
}
