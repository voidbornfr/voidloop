import 'dart:io';
import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/playlist.dart';
import '../models/song.dart';

class PlaylistService {
  static const String _playlistsBox = 'playlists';
  static const String _likedSongsBox = 'liked_songs';
  static const String _downloadedSongsBox = 'downloaded_songs';
  static const String _playlistImagesBox = 'playlist_images';
  
  final _uuid = const Uuid();

  // Initialize Hive boxes
  static Future<void> init() async {
    try {
      await Hive.initFlutter();
      
      if (!Hive.isBoxOpen(_playlistsBox)) {
        await Hive.openBox(_playlistsBox);
      }
      if (!Hive.isBoxOpen(_likedSongsBox)) {
        await Hive.openBox(_likedSongsBox);
      }
      if (!Hive.isBoxOpen(_downloadedSongsBox)) {
        await Hive.openBox(_downloadedSongsBox);
      }
      if (!Hive.isBoxOpen(_playlistImagesBox)) {
        await Hive.openBox(_playlistImagesBox);
      }
      
      print('PlaylistService initialized successfully');
    } catch (e) {
      print('Error initializing PlaylistService: $e');
    }
  }

  // Get boxes
  Future<Box> _getPlaylistsBox() async {
    if (!Hive.isBoxOpen(_playlistsBox)) {
      await Hive.openBox(_playlistsBox);
    }
    return Hive.box(_playlistsBox);
  }

  Future<Box> _getLikedSongsBox() async {
    if (!Hive.isBoxOpen(_likedSongsBox)) {
      await Hive.openBox(_likedSongsBox);
    }
    return Hive.box(_likedSongsBox);
  }

  Future<Box> _getDownloadedSongsBox() async {
    if (!Hive.isBoxOpen(_downloadedSongsBox)) {
      await Hive.openBox(_downloadedSongsBox);
    }
    return Hive.box(_downloadedSongsBox);
  }



  // PLAYLIST MANAGEMENT

  // Create a new playlist
  Future<Playlist> createPlaylist(String name, {String? description, String? imagePath}) async {
    try {
      final box = await _getPlaylistsBox();
      final playlistId = _uuid.v4();
      
      String? imageUrl;
      if (imagePath != null) {
        imageUrl = await _savePlaylistImage(playlistId, imagePath);
      }
      
      final playlist = Playlist(
        id: playlistId,
        name: name,
        description: description,
        imageUrl: imageUrl,
        songIds: [],
        userId: 'local-user',
        createdAt: DateTime.now(),
      );
      
      await box.put(playlistId, jsonEncode(playlist.toJson()));
      print('Created playlist: $name');
      return playlist;
    } catch (e) {
      print('Error creating playlist: $e');
      rethrow;
    }
  }

  // Get all playlists
  Future<List<Playlist>> getAllPlaylists() async {
    try {
      final box = await _getPlaylistsBox();
      final playlists = <Playlist>[];
      
      for (var key in box.keys) {
        try {
          final jsonStr = box.get(key) as String;
          final playlist = Playlist.fromJson(jsonDecode(jsonStr));
          playlists.add(playlist);
        } catch (e) {
          print('Error parsing playlist $key: $e');
        }
      }
      
      // Sort by creation date (newest first)
      playlists.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return playlists;
    } catch (e) {
      print('Error getting playlists: $e');
      return [];
    }
  }

  // Get a single playlist
  Future<Playlist?> getPlaylist(String playlistId) async {
    try {
      final box = await _getPlaylistsBox();
      final jsonStr = box.get(playlistId) as String?;
      
      if (jsonStr != null) {
        return Playlist.fromJson(jsonDecode(jsonStr));
      }
      return null;
    } catch (e) {
      print('Error getting playlist: $e');
      return null;
    }
  }

  // Update playlist
  Future<void> updatePlaylist(String playlistId, {String? name, String? description, String? imagePath}) async {
    try {
      final playlist = await getPlaylist(playlistId);
      if (playlist == null) return;
      
      String? imageUrl = playlist.imageUrl;
      if (imagePath != null) {
        imageUrl = await _savePlaylistImage(playlistId, imagePath);
      }
      
      final updatedPlaylist = Playlist(
        id: playlist.id,
        name: name ?? playlist.name,
        description: description ?? playlist.description,
        imageUrl: imageUrl,
        songIds: playlist.songIds,
        userId: playlist.userId,
        createdAt: playlist.createdAt,
      );
      
      final box = await _getPlaylistsBox();
      await box.put(playlistId, jsonEncode(updatedPlaylist.toJson()));
      print('Updated playlist: $playlistId');
    } catch (e) {
      print('Error updating playlist: $e');
    }
  }

  // Delete playlist
  Future<void> deletePlaylist(String playlistId) async {
    try {
      final box = await _getPlaylistsBox();
      await box.delete(playlistId);
      
      // Delete playlist image if exists
      await _deletePlaylistImage(playlistId);
      
      print('Deleted playlist: $playlistId');
    } catch (e) {
      print('Error deleting playlist: $e');
    }
  }

  // Add song to playlist
  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    try {
      final playlist = await getPlaylist(playlistId);
      if (playlist == null) return;
      
      if (!playlist.songIds.contains(songId)) {
        final updatedSongIds = [...playlist.songIds, songId];
        
        final updatedPlaylist = Playlist(
          id: playlist.id,
          name: playlist.name,
          description: playlist.description,
          imageUrl: playlist.imageUrl,
          songIds: updatedSongIds,
          userId: playlist.userId,
          createdAt: playlist.createdAt,
        );
        
        final box = await _getPlaylistsBox();
        await box.put(playlistId, jsonEncode(updatedPlaylist.toJson()));
        print('Added song $songId to playlist $playlistId');
      }
    } catch (e) {
      print('Error adding song to playlist: $e');
    }
  }

  // Remove song from playlist
  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    try {
      final playlist = await getPlaylist(playlistId);
      if (playlist == null) return;
      
      final updatedSongIds = playlist.songIds.where((id) => id != songId).toList();
      
      final updatedPlaylist = Playlist(
        id: playlist.id,
        name: playlist.name,
        description: playlist.description,
        imageUrl: playlist.imageUrl,
        songIds: updatedSongIds,
        userId: playlist.userId,
        createdAt: playlist.createdAt,
      );
      
      final box = await _getPlaylistsBox();
      await box.put(playlistId, jsonEncode(updatedPlaylist.toJson()));
      print('Removed song $songId from playlist $playlistId');
    } catch (e) {
      print('Error removing song from playlist: $e');
    }
  }

  // LIKED SONGS

  // Like a song
  Future<void> likeSong(String songId) async {
    try {
      final box = await _getLikedSongsBox();
      await box.put(songId, DateTime.now().toIso8601String());
      print('Liked song: $songId');
    } catch (e) {
      print('Error liking song: $e');
    }
  }

  // Unlike a song
  Future<void> unlikeSong(String songId) async {
    try {
      final box = await _getLikedSongsBox();
      await box.delete(songId);
      print('Unliked song: $songId');
    } catch (e) {
      print('Error unliking song: $e');
    }
  }

  // Check if song is liked
  Future<bool> isSongLiked(String songId) async {
    try {
      final box = await _getLikedSongsBox();
      return box.containsKey(songId);
    } catch (e) {
      print('Error checking if song is liked: $e');
      return false;
    }
  }

  // Get all liked song IDs
  Future<List<String>> getLikedSongIds() async {
    try {
      final box = await _getLikedSongsBox();
      return box.keys.cast<String>().toList();
    } catch (e) {
      print('Error getting liked songs: $e');
      return [];
    }
  }

  // OFFLINE DOWNLOADS

  // Download a song for offline playback
  Future<bool> downloadSong(Song song, String audioUrl, {bool addToDownloadsPlaylist = true}) async {
    try {
      print('Downloading song: ${song.name}');
      
      // Get app directory
      final directory = await getApplicationDocumentsDirectory();
      final songsDir = Directory('${directory.path}/songs');
      if (!await songsDir.exists()) {
        await songsDir.create(recursive: true);
      }
      
      // Download audio file
      final audioResponse = await http.get(Uri.parse(audioUrl));
      if (audioResponse.statusCode != 200) {
        print('Failed to download audio');
        return false;
      }
      
      final audioFile = File('${songsDir.path}/${song.id}.mp3');
      await audioFile.writeAsBytes(audioResponse.bodyBytes);
      
      // Download image
      String? imagePath;
      try {
        final imageResponse = await http.get(Uri.parse(song.imageUrl));
        if (imageResponse.statusCode == 200) {
          final imageFile = File('${songsDir.path}/${song.id}.jpg');
          await imageFile.writeAsBytes(imageResponse.bodyBytes);
          imagePath = imageFile.path;
        }
      } catch (e) {
        print('Error downloading image: $e');
      }
      
      // Save metadata
      final box = await _getDownloadedSongsBox();
      final downloadData = {
        'song': song.toJson(),
        'audioPath': audioFile.path,
        'imagePath': imagePath,
        'downloadedAt': DateTime.now().toIso8601String(),
      };
      await box.put(song.id, jsonEncode(downloadData));
      
      // Auto-add to Downloads playlist if requested
      if (addToDownloadsPlaylist) {
        await _ensureDownloadsPlaylist();
        final downloadsPlaylist = await _getDownloadsPlaylist();
        if (downloadsPlaylist != null) {
          await addSongToPlaylist(downloadsPlaylist.id, song.id);
        }
      }
      
      print('Successfully downloaded song: ${song.name}');
      return true;
    } catch (e) {
      print('Error downloading song: $e');
      return false;
    }
  }

  // Ensure Downloads playlist exists
  Future<void> _ensureDownloadsPlaylist() async {
    final existing = await _getDownloadsPlaylist();
    if (existing == null) {
      await createPlaylist(
        'Downloads',
        description: 'Your downloaded songs',
      );
      print('Created Downloads playlist');
    }
  }

  // Get Downloads playlist
  Future<Playlist?> _getDownloadsPlaylist() async {
    final playlists = await getAllPlaylists();
    return playlists.firstWhere(
      (p) => p.name == 'Downloads',
      orElse: () => playlists.first, // This will throw if empty, caught by caller
    );
  }

  // Delete downloaded song
  Future<void> deleteDownloadedSong(String songId) async {
    try {
      final box = await _getDownloadedSongsBox();
      final jsonStr = box.get(songId) as String?;
      
      if (jsonStr != null) {
        final data = jsonDecode(jsonStr);
        
        // Delete audio file
        final audioFile = File(data['audioPath']);
        if (await audioFile.exists()) {
          await audioFile.delete();
        }
        
        // Delete image file
        if (data['imagePath'] != null) {
          final imageFile = File(data['imagePath']);
          if (await imageFile.exists()) {
            await imageFile.delete();
          }
        }
        
        // Remove from box
        await box.delete(songId);
        print('Deleted downloaded song: $songId');
      }
    } catch (e) {
      print('Error deleting downloaded song: $e');
    }
  }

  // Check if song is downloaded
  Future<bool> isSongDownloaded(String songId) async {
    try {
      final box = await _getDownloadedSongsBox();
      return box.containsKey(songId);
    } catch (e) {
      return false;
    }
  }

  // Get downloaded song path
  Future<String?> getDownloadedSongPath(String songId) async {
    try {
      final box = await _getDownloadedSongsBox();
      final jsonStr = box.get(songId) as String?;
      
      if (jsonStr != null) {
        final data = jsonDecode(jsonStr);
        return data['audioPath'];
      }
      return null;
    } catch (e) {
      print('Error getting downloaded song path: $e');
      return null;
    }
  }

  // Get all downloaded songs
  Future<List<Song>> getDownloadedSongs() async {
    try {
      final box = await _getDownloadedSongsBox();
      final songs = <Song>[];
      
      for (var key in box.keys) {
        try {
          final jsonStr = box.get(key) as String;
          final data = jsonDecode(jsonStr);
          final song = Song.fromJson(data['song']);
          songs.add(song);
        } catch (e) {
          print('Error parsing downloaded song $key: $e');
        }
      }
      
      return songs;
    } catch (e) {
      print('Error getting downloaded songs: $e');
      return [];
    }
  }

  // Download entire playlist
  Future<void> downloadPlaylist(String playlistId, List<Song> songs, Function(String) getAudioUrl) async {
    try {
      print('Downloading playlist: $playlistId');
      
      for (var song in songs) {
        if (!await isSongDownloaded(song.id)) {
          final audioUrl = getAudioUrl(song.id);
          await downloadSong(song, audioUrl);
        }
      }
      
      print('Playlist download complete');
    } catch (e) {
      print('Error downloading playlist: $e');
    }
  }

  // IMPORT/EXPORT PLAYLISTS

  // Export playlist to JSON with full song data
  Future<String> exportPlaylist(String playlistId, {Function(String)? getSongData}) async {
    try {
      final playlist = await getPlaylist(playlistId);
      if (playlist == null) throw Exception('Playlist not found');
      
      // Fetch full song data for all songs in playlist
      final songsData = <Map<String, dynamic>>[];
      if (getSongData != null) {
        for (var songId in playlist.songIds) {
          try {
            final songData = await getSongData(songId);
            if (songData != null && songData is Map<String, dynamic>) {
              songsData.add(songData);
            }
          } catch (e) {
            print('Error fetching song $songId: $e');
          }
        }
      }
      
      final exportData = {
        'version': '2.0', // Updated version to include songs
        'playlist': playlist.toJson(),
        'songs': songsData, // Full song data
        'exportedAt': DateTime.now().toIso8601String(),
      };
      
      return jsonEncode(exportData);
    } catch (e) {
      print('Error exporting playlist: $e');
      rethrow;
    }
  }

  // Import playlist from JSON with full song data
  Future<Playlist> importPlaylist(String jsonData, {Function(Map<String, dynamic>)? cacheSongData}) async {
    try {
      final data = jsonDecode(jsonData);
      final playlistData = data['playlist'];
      final version = data['version'] ?? '1.0';
      
      // If version 2.0+, cache the song data
      if (version == '2.0' && data['songs'] != null && cacheSongData != null) {
        final songs = data['songs'] as List;
        for (var songData in songs) {
          try {
            await cacheSongData(songData as Map<String, dynamic>);
          } catch (e) {
            print('Error caching song data: $e');
          }
        }
      }
      
      // Create new playlist with imported data
      final newPlaylistId = _uuid.v4();
      
      // Use snake_case key as that's how Playlist.toJson() serializes
      final songIdsData = playlistData['song_ids'] ?? playlistData['songIds'];
      final songIdsList = songIdsData != null 
          ? List<String>.from(songIdsData)
          : <String>[];
      
      final playlist = Playlist(
        id: newPlaylistId,
        name: '${playlistData['name']} (Imported)',
        description: playlistData['description'],
        imageUrl: null, // Don't import image path
        songIds: songIdsList,
        userId: 'local-user',
        createdAt: DateTime.now(),
      );
      
      final box = await _getPlaylistsBox();
      await box.put(newPlaylistId, jsonEncode(playlist.toJson()));
      
      print('Imported playlist: ${playlist.name} with ${playlist.songIds.length} songs');
      return playlist;
    } catch (e) {
      print('Error importing playlist: $e');
      rethrow;
    }
  }

  // Export all playlists with full song data
  Future<String> exportAllPlaylists({Function(String)? getSongData}) async {
    try {
      final playlists = await getAllPlaylists();
      
      // Collect all unique song IDs from all playlists
      final allSongIds = <String>{};
      for (var playlist in playlists) {
        allSongIds.addAll(playlist.songIds);
      }
      
      // Fetch full song data for all unique songs
      final songsData = <Map<String, dynamic>>[];
      if (getSongData != null) {
        print('Fetching data for ${allSongIds.length} unique songs...');
        for (var songId in allSongIds) {
          try {
            final songData = await getSongData(songId);
            if (songData != null && songData is Map<String, dynamic>) {
              songsData.add(songData);
            }
          } catch (e) {
            print('Error fetching song $songId: $e');
          }
        }
      }
      
      final exportData = {
        'version': '2.0', // Updated version to include songs
        'playlists': playlists.map((p) => p.toJson()).toList(),
        'songs': songsData, // Full song data for all songs
        'exportedAt': DateTime.now().toIso8601String(),
      };
      
      print('Exported ${playlists.length} playlists with ${songsData.length} songs');
      return jsonEncode(exportData);
    } catch (e) {
      print('Error exporting all playlists: $e');
      rethrow;
    }
  }

  // Import multiple playlists with full song data
  Future<List<Playlist>> importAllPlaylists(String jsonData, {Function(Map<String, dynamic>)? cacheSongData}) async {
    try {
      final data = jsonDecode(jsonData);
      final playlistsData = data['playlists'] as List;
      final version = data['version'] ?? '1.0';
      
      // If version 2.0+, cache all song data first
      if (version == '2.0' && data['songs'] != null && cacheSongData != null) {
        final songs = data['songs'] as List;
        print('Caching ${songs.length} songs...');
        for (var songData in songs) {
          try {
            await cacheSongData(songData as Map<String, dynamic>);
          } catch (e) {
            print('Error caching song data: $e');
          }
        }
      }
      
      final importedPlaylists = <Playlist>[];
      
      for (var playlistData in playlistsData) {
        print('Importing playlist: ${playlistData['name']}');
        print('Playlist data keys: ${playlistData.keys}');
        
        // Use snake_case key as that's how Playlist.toJson() serializes
        final songIdsData = playlistData['song_ids'];
        print('SongIds in data (song_ids): $songIdsData');
        print('SongIds type: ${songIdsData.runtimeType}');
        print('SongIds length: ${songIdsData?.length ?? 0}');
        
        final newPlaylistId = _uuid.v4();
        final songIdsList = songIdsData != null 
            ? List<String>.from(songIdsData)
            : <String>[];
        
        print('Converted songIds list: $songIdsList');
        print('Converted songIds length: ${songIdsList.length}');
        
        final playlist = Playlist(
          id: newPlaylistId,
          name: '${playlistData['name']} (Imported)',
          description: playlistData['description'],
          imageUrl: null,
          songIds: songIdsList,
          userId: 'local-user',
          createdAt: DateTime.now(),
        );
        
        print('Created playlist with ${playlist.songIds.length} songs');
        
        final box = await _getPlaylistsBox();
        await box.put(newPlaylistId, jsonEncode(playlist.toJson()));
        importedPlaylists.add(playlist);
      }
      
      print('Imported ${importedPlaylists.length} playlists');
      return importedPlaylists;
    } catch (e) {
      print('Error importing playlists: $e');
      rethrow;
    }
  }

  // PLAYLIST IMAGES

  // Save playlist image
  Future<String> _savePlaylistImage(String playlistId, String imagePath) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imagesDir = Directory('${directory.path}/playlist_images');
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }
      
      final sourceFile = File(imagePath);
      final targetFile = File('${imagesDir.path}/$playlistId.jpg');
      await sourceFile.copy(targetFile.path);
      
      return targetFile.path;
    } catch (e) {
      print('Error saving playlist image: $e');
      return imagePath;
    }
  }

  // Delete playlist image
  Future<void> _deletePlaylistImage(String playlistId) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final imageFile = File('${directory.path}/playlist_images/$playlistId.jpg');
      
      if (await imageFile.exists()) {
        await imageFile.delete();
      }
    } catch (e) {
      print('Error deleting playlist image: $e');
    }
  }
}
