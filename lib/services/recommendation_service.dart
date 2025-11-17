import '../models/song.dart';
import 'jiosaavn_service.dart';
import 'reccobeats_service.dart';
import 'supabase_service.dart';

class RecommendationService {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  final ReccoBeatsSer _reccoBeatsSer = ReccoBeatsSer();
  final SupabaseService _supabaseService = SupabaseService();

  /// Get personalized recommendations based on user's actual listening history
  Future<List<Song>> getPersonalizedRecommendations(String userId) async {
    try {
      // Get user's top songs based on their activity
      final topSongs = await _supabaseService.getUserTopSongs(userId, limit: 15);
      
      // If user has no listening history, return empty (will show other sections)
      if (topSongs.isEmpty) {
        return [];
      }

      final recommendations = <Song>[];
      final seenIds = <String>{};

      // Get similar songs for each of user's top songs
      for (var songData in topSongs.take(5)) {
        final songId = songData['song_id'];
        
        try {
          // Get suggestions from JioSaavn based on this song
          final suggestions = await _jioSaavnService.getSongSuggestions(songId, limit: 4);
          
          for (var song in suggestions) {
            if (!seenIds.contains(song.id) && recommendations.length < 20) {
              recommendations.add(song);
              seenIds.add(song.id);
            }
          }
        } catch (e) {
          print('Error getting suggestions for song $songId: $e');
          continue;
        }
      }

      // If we got some recommendations, shuffle and return
      if (recommendations.isNotEmpty) {
        recommendations.shuffle();
        return recommendations.take(20).toList();
      }

      return [];
    } catch (e) {
      print('Error getting personalized recommendations: $e');
      return [];
    }
  }

  /// Get recommendations based on recently played songs
  Future<List<Song>> getRecentlyPlayedRecommendations(String userId) async {
    try {
      final recentSongs = await _supabaseService.getRecentlyPlayedSongs(userId, limit: 5);
      
      if (recentSongs.isEmpty) {
        return [];
      }

      final recommendations = <Song>[];
      final seenIds = <String>{};

      for (var songId in recentSongs) {
        try {
          final suggestions = await _jioSaavnService.getSongSuggestions(songId, limit: 3);
          
          for (var song in suggestions) {
            if (!seenIds.contains(song.id) && recommendations.length < 15) {
              recommendations.add(song);
              seenIds.add(song.id);
            }
          }
        } catch (e) {
          continue;
        }
      }

      return recommendations;
    } catch (e) {
      print('Error getting recently played recommendations: $e');
      return [];
    }
  }

  /// Check if user has any listening history
  Future<bool> hasListeningHistory(String userId) async {
    try {
      final topSongs = await _supabaseService.getUserTopSongs(userId, limit: 1);
      return topSongs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<void> refreshRecommendations(String userId) async {
    await getPersonalizedRecommendations(userId);
  }
}
