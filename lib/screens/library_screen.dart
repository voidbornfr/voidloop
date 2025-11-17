import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import '../models/playlist.dart';
import '../services/playlist_service.dart';
import '../services/jiosaavn_service.dart';
import '../services/local_storage_service.dart';
import 'playlist_detail_screen.dart';
import 'liked_songs_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final PlaylistService _playlistService = PlaylistService();
  final ImagePicker _imagePicker = ImagePicker();
  List<Playlist> _playlists = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    setState(() => _isLoading = true);
    final playlists = await _playlistService.getAllPlaylists();
    setState(() {
      _playlists = playlists;
      _isLoading = false;
    });
  }

  Future<void> _createPlaylist() async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    String? selectedImagePath;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text('Create Playlist', style: TextStyle(color: Colors.white)),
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
                    hintText: 'Playlist name',
                    hintStyle: TextStyle(color: Colors.white38),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white24),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Description (optional)',
                    hintStyle: TextStyle(color: Colors.white38),
                    enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: Colors.white24),
                    ),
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
                if (nameController.text.isNotEmpty) {
                  try {
                    await _playlistService.createPlaylist(
                      nameController.text,
                      description: descController.text.isEmpty ? null : descController.text,
                      imagePath: selectedImagePath,
                    );
                    Navigator.pop(context);
                    _loadPlaylists();
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error creating playlist: $e')),
                    );
                  }
                }
              },
              child: const Text('Create', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showImportExportMenu() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A1A),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.file_upload, color: Colors.white),
              title: const Text('Export All Playlists', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                await _exportAllPlaylists();
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_download, color: Colors.white),
              title: const Text('Import Playlists', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                await _importPlaylists();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportAllPlaylists() async {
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
              Text('Exporting playlists with song data...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
      
      final jsonData = await _playlistService.exportAllPlaylists(
        getSongData: (songId) async {
          final jioSaavnService = JioSaavnService();
          return await jioSaavnService.getSongById(songId);
        },
      );
      
      // Close loading dialog
      if (mounted) Navigator.pop(context);
      
      // Get downloads directory
      final directory = Platform.isWindows
          ? Directory('${Platform.environment['USERPROFILE']}\\Downloads')
          : await getApplicationDocumentsDirectory();
      
      // Create file with timestamp
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
      final fileName = 'voidloop_playlists_$timestamp.json';
      final file = File('${directory.path}${Platform.isWindows ? '\\' : '/'}$fileName');
      await file.writeAsString(jsonData);
      
      if (mounted) {
        // Show success dialog with file location
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A1A),
            title: const Text('Export Successful', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your playlists have been exported to:',
                  style: TextStyle(color: Colors.white70),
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
                const SizedBox(height: 10),
                const Text(
                  'You can share this file or import it on another device.',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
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
                      subject: 'VoidLoop Playlists Export',
                      text: 'My VoidLoop playlists',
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
          SnackBar(content: Text('Error exporting playlists: $e')),
        );
      }
    }
  }

  Future<void> _importPlaylists() async {
    try {
      // Use file picker to select JSON file
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        dialogTitle: 'Select VoidLoop Playlists Export File',
      );

      if (result != null && result.files.single.path != null) {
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
                Text('Importing playlists and caching songs...', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        );
        
        final file = File(result.files.single.path!);
        final jsonData = await file.readAsString();
        
        // Import playlists with song caching
        final localStorageService = LocalStorageService();
        final imported = await _playlistService.importAllPlaylists(
          jsonData,
          cacheSongData: (songData) async {
            // Cache song data in local storage for instant access
            await localStorageService.cacheSongData(songData['id'], songData);
          },
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        if (mounted) {
          _loadPlaylists();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Successfully imported ${imported.length} playlists with all songs'),
              backgroundColor: const Color(0xFF1DB954),
            ),
          );
        }
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted) Navigator.pop(context);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error importing playlists: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('Your Library', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.import_export),
            onPressed: _showImportExportMenu,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createPlaylist,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _playlists.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.library_music, size: 80, color: Colors.white24),
                      const SizedBox(height: 20),
                      const Text(
                        'No playlists yet',
                        style: TextStyle(color: Colors.white38, fontSize: 18),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _createPlaylist,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                        ),
                        child: const Text('Create Playlist'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _playlists.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        leading: Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.purple, Colors.blue],
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(Icons.favorite, color: Colors.white),
                        ),
                        title: const Text('Liked Songs', style: TextStyle(color: Colors.white)),
                        subtitle: const Text('Your favorite tracks', style: TextStyle(color: Colors.white54)),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const LikedSongsScreen(),
                            ),
                          );
                        },
                      );
                    }
                    
                    final playlist = _playlists[index - 1];
                    return ListTile(
                      leading: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white12,
                          borderRadius: BorderRadius.circular(4),
                          image: playlist.imageUrl != null
                              ? DecorationImage(
                                  image: FileImage(File(playlist.imageUrl!)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: playlist.imageUrl == null
                            ? const Icon(Icons.queue_music, color: Colors.white38)
                            : null,
                      ),
                      title: Text(playlist.name, style: const TextStyle(color: Colors.white)),
                      subtitle: Text(
                        '${playlist.songIds.length} songs',
                        style: const TextStyle(color: Colors.white54),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PlaylistDetailScreen(playlist: playlist),
                          ),
                        ).then((_) => _loadPlaylists());
                      },
                    );
                  },
                ),
    );
  }
}
