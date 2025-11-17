import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/playlist.dart';
import '../models/song.dart';
import '../services/jiosaavn_service.dart';
import '../services/playlist_service.dart';
import '../services/audio_service.dart';
import '../widgets/mini_player.dart';
import '../widgets/song_list_tile.dart';
import 'player_screen.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final Playlist playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  final PlaylistService _playlistService = PlaylistService();
  final ImagePicker _imagePicker = ImagePicker();
  
  List<Song> _songs = [];
  bool _isLoading = true;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _loadSongs();
  }

  Future<void> _loadSongs() async {
    setState(() => _isLoading = true);
    
    print('Loading ${widget.playlist.songIds.length} songs for playlist: ${widget.playlist.name}');
    
    final songs = <Song>[];
    for (var songId in widget.playlist.songIds) {
      try {
        print('Fetching song: $songId');
        final songData = await _jioSaavnService.getSongById(songId);
        print('Song data received: ${songData.isNotEmpty ? "YES" : "NO"}, keys: ${songData.keys}');
        
        if (songData.isNotEmpty) {
          final song = Song.fromJson(songData);
          songs.add(song);
          print('Added song: ${song.name}');
        } else {
          print('Song data is empty for: $songId');
        }
      } catch (e, stackTrace) {
        print('Error loading song $songId: $e');
        print('Stack trace: $stackTrace');
      }
    }
    
    print('Total songs loaded: ${songs.length}');
    
    setState(() {
      _songs = songs;
      _isLoading = false;
    });
  }

  Future<void> _editPlaylist() async {
    final nameController = TextEditingController(text: widget.playlist.name);
    final descController = TextEditingController(text: widget.playlist.description);
    String? selectedImagePath = widget.playlist.imageUrl;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Edit Playlist', style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () async {
                    final image = await _imagePicker.pickImage(source: ImageSource.gallery);
                    if (image != null) {
                      setDialogState(() {
                        selectedImagePath = image.path;
                      });
                    }
                  },
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(8),
                      image: selectedImagePath != null
                          ? DecorationImage(
                              image: FileImage(File(selectedImagePath!)),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: selectedImagePath == null
                        ? const Icon(Icons.add_photo_alternate, color: Colors.white38, size: 40)
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    labelStyle: TextStyle(color: Colors.white54),
                  ),
                ),
                TextField(
                  controller: descController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    labelStyle: TextStyle(color: Colors.white54),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () async {
                await _playlistService.updatePlaylist(
                  widget.playlist.id,
                  name: nameController.text,
                  description: descController.text,
                  imagePath: selectedImagePath != widget.playlist.imageUrl ? selectedImagePath : null,
                );
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportPlaylist() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          backgroundColor: Color(0xFF1A1A1A),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.white),
              SizedBox(height: 16),
              Text('Exporting playlist with song data...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
      
      final jsonData = await _playlistService.exportPlaylist(
        widget.playlist.id,
        getSongData: (songId) async {
          return await _jioSaavnService.getSongById(songId);
        },
      );
      
      // Close loading dialog
      if (mounted) Navigator.pop(context);
      
      // Get downloads directory
      final directory = Platform.isWindows
          ? Directory('${Platform.environment['USERPROFILE']}\\Downloads')
          : await getApplicationDocumentsDirectory();
      
      // Create file with playlist name and timestamp
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final safePlaylistName = widget.playlist.name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final fileName = 'voidloop_${safePlaylistName}_$timestamp.json';
      final file = File('${directory.path}${Platform.isWindows ? '\\' : '/'}$fileName');
      await file.writeAsString(jsonData);
      
      if (mounted) {
        // Show success dialog
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Export Successful', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Playlist "${widget.playlist.name}" has been exported to:',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white12,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: SelectableText(
                    file.path,
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ],
            ),
            actions: [
              if (!Platform.isWindows)
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      subject: 'VoidLoop Playlist: ${widget.playlist.name}',
                    );
                  },
                  child: const Text('Share', style: TextStyle(color: Colors.white)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting playlist: $e')),
        );
      }
    }
  }

  Future<void> _deletePlaylist() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Delete Playlist', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to delete this playlist?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _playlistService.deletePlaylist(widget.playlist.id);
      Navigator.pop(context);
    }
  }

  Future<void> _downloadPlaylist() async {
    if (!mounted) return;
    setState(() => _isDownloading = true);
    
    try {
      int downloaded = 0;
      for (var song in _songs) {
        if (!await _playlistService.isSongDownloaded(song.id)) {
          // Get the highest quality audio URL
          final audioUrl = song.downloadUrls.isNotEmpty 
              ? song.downloadUrls.last.url 
              : song.downloadUrl ?? '';
          
          if (audioUrl.isNotEmpty) {
            final success = await _playlistService.downloadSong(song, audioUrl);
            if (success) downloaded++;
          }
        }
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                Text('Downloaded $downloaded songs ✓'),
              ],
            ),
            backgroundColor: const Color(0xFF1A1A1A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error downloading playlist: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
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
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white24, Colors.black],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: Colors.white12,
                        borderRadius: BorderRadius.circular(8),
                        image: widget.playlist.imageUrl != null
                            ? DecorationImage(
                                image: FileImage(File(widget.playlist.imageUrl!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: widget.playlist.imageUrl == null
                          ? const Icon(Icons.queue_music, size: 60, color: Colors.white38)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              if (_isDownloading)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  ),
                )
              else
                IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: _downloadPlaylist,
                  tooltip: 'Download for offline',
                ),
              PopupMenuButton(
                icon: const Icon(Icons.more_vert),
                color: const Color(0xFF1A1A1A),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('Edit', style: TextStyle(color: Colors.white)),
                    onTap: _editPlaylist,
                  ),
                  PopupMenuItem(
                    child: const Text('Export Playlist', style: TextStyle(color: Colors.white)),
                    onTap: _exportPlaylist,
                  ),
                  PopupMenuItem(
                    child: const Text('Share', style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Share.share('Check out my playlist: ${widget.playlist.name}');
                    },
                  ),
                  PopupMenuItem(
                    child: const Text('Delete', style: TextStyle(color: Colors.red)),
                    onTap: _deletePlaylist,
                  ),
                ],
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.playlist.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.playlist.description != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.playlist.description!,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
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
          else ...[
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final song = _songs[index];
                  return SongListTile(
                    song: song,
                    allSongs: _songs,
                    index: index,
                    playlistId: widget.playlist.id,
                    onUpdate: _loadSongs,
                  );
                },
                childCount: _songs.length,
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(
                  top: 20,
                  bottom: audioService.currentSong != null ? 85 : 20,
                ),
                child: const Center(
                  child: Text(
                    'Powered By Rishab',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
            ),
          ],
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
