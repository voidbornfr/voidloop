import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/song.dart';
import '../services/jiosaavn_service.dart';
import '../services/audio_service.dart';
import '../services/playlist_service.dart';
import '../widgets/song_options_sheet.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final JioSaavnService _jioSaavnService = JioSaavnService();
  
  List<Song> _searchResults = [];
  bool _isSearching = false;

  Future<void> _performSearch(String query) async {
    if (query.isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isSearching = true);
    
    try {
      final result = await _jioSaavnService.searchSongs(query, limit: 30);
      final results = result['results'] as List? ?? [];
      
      final songs = results.map((item) {
        return Song.fromJson(item as Map<String, dynamic>);
      }).toList();
      
      setState(() {
        _searchResults = songs;
        _isSearching = false;
      });
    } catch (e) {
      print('Error searching: $e');
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: TextField(
          controller: _searchController,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search songs, artists, albums...',
            hintStyle: const TextStyle(color: Colors.white38),
            border: InputBorder.none,
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.white),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchResults = []);
                    },
                  )
                : null,
          ),
          onChanged: (value) {
            _performSearch(value);
          },
        ),
      ),
      body: _isSearching
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _searchResults.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search, size: 80, color: Colors.white24),
                      const SizedBox(height: 20),
                      Text(
                        _searchController.text.isEmpty
                            ? 'Search for music'
                            : 'No results found',
                        style: const TextStyle(color: Colors.white38, fontSize: 18),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _searchResults.length,
                  itemBuilder: (context, index) {
                    final song = _searchResults[index];
                    return _SongListItem(
                      song: song,
                      allSongs: _searchResults,
                      index: index,
                    );
                  },
                ),
    );
  }
}

class _SongListItem extends StatefulWidget {
  final Song song;
  final List<Song> allSongs;
  final int index;

  const _SongListItem({
    required this.song,
    required this.allSongs,
    required this.index,
  });

  @override
  State<_SongListItem> createState() => _SongListItemState();
}

class _SongListItemState extends State<_SongListItem> {
  bool _isDownloaded = false;

  @override
  void initState() {
    super.initState();
    _checkDownloadStatus();
  }

  Future<void> _checkDownloadStatus() async {
    final playlistService = PlaylistService();
    final downloaded = await playlistService.isSongDownloaded(widget.song.id);
    if (mounted) {
      setState(() => _isDownloaded = downloaded);
    }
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
                  audioService.playSong(widget.song, playlist: widget.allSongs, index: widget.index, source: PlaylistSource.search);
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onPressed: () {
                SongOptionsSheet.show(context, widget.song, onUpdate: _checkDownloadStatus);
              },
            ),
          ],
        ),
        onTap: () {
          audioService.playSong(widget.song, playlist: widget.allSongs, index: widget.index, source: PlaylistSource.search);
        },
      ),
    );
  }
}
