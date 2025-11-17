import '../models/song.dart';
import 'jiosaavn_service.dart';

class ReccoBeatsSer {
  final JioSaavnService _jioSaavnService = JioSaavnService();
  
  // Curated playlist IDs from JioSaavn for different categories
  static const Map<String, String> _playlistIds = {
    'trending': '1134543273', // Trending Today
    'topCharts': '158226722', // Top 50 Global
    'newReleases': '1134543272', // New Releases
    'pop': '1134543270', // Pop Hits
    'rock': '1134543271', // Rock Classics
    'chill': '1134543274', // Chill Vibes
    'workout': '1134543275', // Workout Mix
    'bollywood': '1134543276', // Bollywood Hits
    'indie': '82914609', // Indie English
    'party': '1134543277', // Party Mix
  };

  // Get trending songs
  Future<List<Song>> getTrendingSongs({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['trending']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching trending songs: $e');
      // Fallback to search
      return await _jioSaavnService.searchSongs('trending hits', limit: limit);
    }
  }

  // Get top charts
  Future<List<Song>> getTopCharts({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['topCharts']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching top charts: $e');
      return await _jioSaavnService.searchSongs('top hits', limit: limit);
    }
  }

  // Get new releases
  Future<List<Song>> getNewReleases({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['newReleases']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching new releases: $e');
      return await _jioSaavnService.searchSongs('new songs 2024', limit: limit);
    }
  }

  // Get songs by genre
  Future<List<Song>> getSongsByGenre(String genre, {int limit = 20}) async {
    try {
      final playlistId = _playlistIds[genre.toLowerCase()];
      if (playlistId != null) {
        final songs = await _jioSaavnService.getPlaylistSongs(playlistId);
        return songs.take(limit).toList();
      }
      
      // Fallback to search
      return await _jioSaavnService.searchSongs('$genre music', limit: limit);
    } catch (e) {
      print('Error fetching songs by genre: $e');
      return [];
    }
  }

  // Get songs by mood
  Future<List<Song>> getSongsByMood(String mood, {int limit = 20}) async {
    try {
      final playlistId = _playlistIds[mood.toLowerCase()];
      if (playlistId != null) {
        final songs = await _jioSaavnService.getPlaylistSongs(playlistId);
        return songs.take(limit).toList();
      }
      
      // Fallback to search
      return await _jioSaavnService.searchSongs('$mood music', limit: limit);
    } catch (e) {
      print('Error fetching songs by mood: $e');
      return [];
    }
  }

  // Get Bollywood hits
  Future<List<Song>> getBollywoodHits({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['bollywood']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching Bollywood hits: $e');
      return await _jioSaavnService.searchSongs('bollywood hits', limit: limit);
    }
  }

  // Get indie songs
  Future<List<Song>> getIndieSongs({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['indie']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching indie songs: $e');
      return await _jioSaavnService.searchSongs('indie music', limit: limit);
    }
  }

  // Get party mix
  Future<List<Song>> getPartyMix({int limit = 20}) async {
    try {
      final songs = await _jioSaavnService.getPlaylistSongs(_playlistIds['party']!);
      return songs.take(limit).toList();
    } catch (e) {
      print('Error fetching party mix: $e');
      return await _jioSaavnService.searchSongs('party songs', limit: limit);
    }
  }

  // Get recommended songs based on artist
  Future<List<Song>> getRecommendationsByArtist(String artistId, {int limit = 20}) async {
    try {
      // Get artist's top songs
      final songs = await _jioSaavnService.searchSongs('artist:$artistId', limit: limit);
      return songs;
    } catch (e) {
      print('Error fetching recommendations by artist: $e');
      return [];
    }
  }
}
