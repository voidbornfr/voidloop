import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/jiosaavn_service.dart';
import '../services/audio_service.dart';
import '../models/song.dart';
import '../widgets/song_list_tile.dart';

class ArtistDetailScreen extends StatefulWidget {
  final String artistId;
  final String artistName;
  final String? artistImage;

  const ArtistDetailScreen({
    super.key,
    required this.artistId,
    required this.artistName,
    this.artistImage,
  });

  @override
  State<ArtistDetailScreen> createState() => _ArtistDetailScreenState();
}

class _ArtistDetailScreenState extends State<ArtistDetailScreen> {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  Map<String, dynamic> _artistData = {};
  List<Song> _topSongs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArtistDetails();
  }

  Future<void> _loadArtistDetails() async {
    setState(() => _isLoading = true);
    
    try {
      final artistData = await _jioSaavnService.getArtistById(widget.artistId, songCount: 50);
      final topSongs = artistData['topSongs'] as List?;
      
      setState(() {
        _artistData = artistData;
        _topSongs = topSongs?.map((s) => Song.fromJson(s)).toList() ?? [];
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading artist: $e');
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
                    ClipOval(
                      child: widget.artistImage != null
                          ? Image.network(
                              widget.artistImage!,
                              width: 180,
                              height: 180,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 180,
                                height: 180,
                                color: Colors.grey[800],
                                child: const Icon(Icons.person, size: 80, color: Colors.white38),
                              ),
                            )
                          : Container(
                              width: 180,
                              height: 180,
                              color: Colors.grey[800],
                              child: const Icon(Icons.person, size: 80, color: Colors.white38),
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
                    _artistData['name'] ?? widget.artistName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_artistData['followerCount'] != null)
                    Text(
                      '${_artistData['followerCount']} followers',
                      style: const TextStyle(color: Colors.white54, fontSize: 14),
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    'Top Songs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_topSongs.isNotEmpty)
                    ElevatedButton.icon(
                      onPressed: () {
                        audioService.playSong(_topSongs[0], playlist: _topSongs, index: 0, source: PlaylistSource.artist);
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
                  final song = _topSongs[index];
                  return SongListTile(
                    song: song,
                    allSongs: _topSongs,
                    index: index,
                  );
                },
                childCount: _topSongs.length,
              ),
            ),
        ],
      ),
    );
  }
}
