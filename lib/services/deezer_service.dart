import 'dart:convert';
import 'package:http/http.dart' as http;

class DeezerService {
  static const String baseUrl = 'https://api.deezer.com';

  // Get chart data (top tracks, albums, artists, playlists)
  Future<Map<String, dynamic>> getChart() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/chart'));
      
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return {};
    } catch (e) {
      print('Error fetching chart: $e');
      return {};
    }
  }

  // Get editorial playlists
  Future<List<Map<String, dynamic>>> getEditorialPlaylists() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/editorial/0/charts'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching editorial playlists: $e');
      return [];
    }
  }

  // Get playlist tracks
  Future<List<Map<String, dynamic>>> getPlaylistTracks(String playlistId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/playlist/$playlistId'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['tracks']?['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching playlist tracks: $e');
      return [];
    }
  }

  // Get genre list
  Future<List<Map<String, dynamic>>> getGenres() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/genre'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching genres: $e');
      return [];
    }
  }

  // Get artists by genre
  Future<List<Map<String, dynamic>>> getGenreArtists(String genreId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/genre/$genreId/artists'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching genre artists: $e');
      return [];
    }
  }

  // Get radio stations
  Future<List<Map<String, dynamic>>> getRadios() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/radio'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching radios: $e');
      return [];
    }
  }

  // Get radio tracks
  Future<List<Map<String, dynamic>>> getRadioTracks(String radioId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/radio/$radioId/tracks'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching radio tracks: $e');
      return [];
    }
  }

  // Search for tracks
  Future<List<Map<String, dynamic>>> searchTracks(String query, {int limit = 25}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/search/track?q=$query&limit=$limit'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error searching tracks: $e');
      return [];
    }
  }

  // Get artist's top tracks
  Future<List<Map<String, dynamic>>> getArtistTopTracks(String artistId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/artist/$artistId/top?limit=20'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching artist top tracks: $e');
      return [];
    }
  }

  // Get album tracks
  Future<List<Map<String, dynamic>>> getAlbumTracks(String albumId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/album/$albumId'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return List<Map<String, dynamic>>.from(data['tracks']?['data'] ?? []);
      }
      return [];
    } catch (e) {
      print('Error fetching album tracks: $e');
      return [];
    }
  }
}
