import 'package:uuid/uuid.dart';
import '../config/supabase_config.dart';
import '../models/song.dart';
import '../models/playlist.dart';
import '../models/user_activity.dart';

class SupabaseService {
  final _client = SupabaseConfig.client;
  final _uuid = const Uuid();

  // User Activity Tracking
  Future<void> trackActivity(String userId, String songId, String action) async {
    try {
      final score = UserActivity.getScoreForAction(action);
      await _client.from('user_activity').insert({
        'user_id': userId,
        'song_id': songId,
        'action': action,
        'score': score,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error tracking activity: $e');
    }
  }

  // Cache song metadata
  Future<void> cacheSong(Song song) async {
    try {
      await _client.from('songs').upsert(song.toSupabaseJson());
    } catch (e) {
      print('Error caching song: $e');
    }
  }

  // Get user's top songs based on activity score
  Future<List<Map<String, dynamic>>> getUserTopSongs(String userId, {int limit = 10}) async {
    try {
      final response = await _client
          .from('user_activity')
          .select('song_id')
          .eq('user_id', userId)
          .order('timestamp', ascending: false)
          .limit(limit * 3);
      
      if (response == null || response.isEmpty) {
        return [];
      }

      // Count occurrences and calculate scores
      final songScores = <String, int>{};
      for (var activity in response) {
        final songId = activity['song_id'] as String;
        songScores[songId] = (songScores[songId] ?? 0) + 1;
      }

      // Sort by score and return top songs
      final sortedSongs = songScores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sortedSongs
          .take(limit)
          .map((e) => {'song_id': e.key, 'total_score': e.value})
          .toList();
    } catch (e) {
      print('Error getting top songs: $e');
      return [];
    }
  }

  // Get recently played songs
  Future<List<String>> getRecentlyPlayedSongs(String userId, {int limit = 10}) async {
    try {
      final response = await _client
          .from('user_activity')
          .select('song_id')
          .eq('user_id', userId)
          .eq('action', 'play')
          .order('timestamp', ascending: false)
          .limit(limit);
      
      if (response == null || response.isEmpty) {
        return [];
      }

      // Remove duplicates while maintaining order
      final seenIds = <String>{};
      final uniqueSongs = <String>[];
      
      for (var activity in response) {
        final songId = activity['song_id'] as String;
        if (!seenIds.contains(songId)) {
          seenIds.add(songId);
          uniqueSongs.add(songId);
        }
      }

      return uniqueSongs;
    } catch (e) {
      print('Error getting recently played songs: $e');
      return [];
    }
  }

  // Playlist Management
  Future<String> createPlaylist(String userId, String name, {String? description}) async {
    try {
      final playlistId = _uuid.v4();
      await _client.from('playlists').insert({
        'id': playlistId,
        'user_id': userId,
        'name': name,
        'description': description,
        'song_ids': [],
        'created_at': DateTime.now().toIso8601String(),
      });
      return playlistId;
    } catch (e) {
      print('Error creating playlist: $e');
      rethrow;
    }
  }

  Future<List<Playlist>> getUserPlaylists(String userId) async {
    try {
      final response = await _client
          .from('playlists')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      
      return (response as List).map((json) => Playlist.fromJson(json)).toList();
    } catch (e) {
      print('Error getting playlists: $e');
      return [];
    }
  }

  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    try {
      final playlist = await _client.from('playlists').select().eq('id', playlistId).single();
      final songIds = List<String>.from(playlist['song_ids'] ?? []);
      
      if (!songIds.contains(songId)) {
        songIds.add(songId);
        await _client.from('playlists').update({'song_ids': songIds}).eq('id', playlistId);
      }
    } catch (e) {
      print('Error adding song to playlist: $e');
    }
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    try {
      final playlist = await _client.from('playlists').select().eq('id', playlistId).single();
      final songIds = List<String>.from(playlist['song_ids'] ?? []);
      songIds.remove(songId);
      await _client.from('playlists').update({'song_ids': songIds}).eq('id', playlistId);
    } catch (e) {
      print('Error removing song from playlist: $e');
    }
  }

  Future<void> deletePlaylist(String playlistId) async {
    try {
      await _client.from('playlists').delete().eq('id', playlistId);
    } catch (e) {
      print('Error deleting playlist: $e');
    }
  }

  Future<void> updatePlaylist(String playlistId, {String? name, String? description}) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (description != null) updates['description'] = description;
      
      await _client.from('playlists').update(updates).eq('id', playlistId);
    } catch (e) {
      print('Error updating playlist: $e');
    }
  }

  // Liked Songs
  Future<void> likeSong(String userId, String songId) async {
    try {
      await _client.from('liked_songs').insert({
        'user_id': userId,
        'song_id': songId,
        'created_at': DateTime.now().toIso8601String(),
      });
      await trackActivity(userId, songId, 'like');
    } catch (e) {
      print('Error liking song: $e');
    }
  }

  Future<void> unlikeSong(String userId, String songId) async {
    try {
      await _client.from('liked_songs').delete().match({'user_id': userId, 'song_id': songId});
    } catch (e) {
      print('Error unliking song: $e');
    }
  }

  Future<List<String>> getLikedSongIds(String userId) async {
    try {
      final response = await _client
          .from('liked_songs')
          .select('song_id')
          .eq('user_id', userId);
      
      return (response as List).map((item) => item['song_id'] as String).toList();
    } catch (e) {
      print('Error getting liked songs: $e');
      return [];
    }
  }
}
