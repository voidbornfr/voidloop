import 'package:hive_flutter/hive_flutter.dart';

class LocalStorageService {
  static const String _recentlyPlayedBox = 'recently_played';
  static const String _recentlyPlayedKey = 'song_ids';
  
  // Initialize Hive
  static Future<void> init() async {
    try {
      await Hive.initFlutter();
      if (!Hive.isBoxOpen(_recentlyPlayedBox)) {
        await Hive.openBox(_recentlyPlayedBox);
      }
      print('LocalStorageService initialized successfully');
    } catch (e) {
      print('Error initializing LocalStorageService: $e');
    }
  }

  // Ensure box is open
  Future<Box> _getBox() async {
    if (!Hive.isBoxOpen(_recentlyPlayedBox)) {
      await Hive.openBox(_recentlyPlayedBox);
    }
    return Hive.box(_recentlyPlayedBox);
  }

  // Get recently played song IDs
  Future<List<String>> getRecentlyPlayedSongs({int limit = 10}) async {
    try {
      final box = await _getBox();
      final songIds = box.get(_recentlyPlayedKey, defaultValue: <String>[]) as List;
      
      // Convert to List<String> and take only the requested limit
      return songIds.cast<String>().take(limit).toList();
    } catch (e) {
      print('Error getting recently played songs: $e');
      return [];
    }
  }

  // Add a song to recently played
  Future<void> addRecentlyPlayed(String songId) async {
    try {
      final box = await _getBox();
      final songIds = box.get(_recentlyPlayedKey, defaultValue: <String>[]) as List;
      final songIdsList = songIds.cast<String>().toList();
      
      // Remove if already exists (to move to front)
      songIdsList.remove(songId);
      
      // Add to front
      songIdsList.insert(0, songId);
      
      // Keep only last 50 songs
      if (songIdsList.length > 50) {
        songIdsList.removeRange(50, songIdsList.length);
      }
      
      // Save back to box
      await box.put(_recentlyPlayedKey, songIdsList);
      
      print('Added song $songId to recently played. Total: ${songIdsList.length}');
    } catch (e) {
      print('Error adding recently played song: $e');
    }
  }

  // Clear recently played
  Future<void> clearRecentlyPlayed() async {
    try {
      final box = await _getBox();
      await box.delete(_recentlyPlayedKey);
      print('Cleared recently played songs');
    } catch (e) {
      print('Error clearing recently played: $e');
    }
  }

  // Check if has listening history
  Future<bool> hasListeningHistory() async {
    try {
      final songs = await getRecentlyPlayedSongs(limit: 1);
      return songs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Cache song data for offline/quick access
  Future<void> cacheSongData(String songId, Map<String, dynamic> songData) async {
    try {
      final box = await _getBox();
      final cacheKey = 'song_cache_$songId';
      await box.put(cacheKey, songData);
      print('Cached song data for: $songId');
    } catch (e) {
      print('Error caching song data: $e');
    }
  }

  // Get cached song data
  Future<Map<String, dynamic>?> getCachedSongData(String songId) async {
    try {
      final box = await _getBox();
      final cacheKey = 'song_cache_$songId';
      final data = box.get(cacheKey);
      if (data != null && data is Map) {
        return Map<String, dynamic>.from(data);
      }
      return null;
    } catch (e) {
      print('Error getting cached song data: $e');
      return null;
    }
  }
}
