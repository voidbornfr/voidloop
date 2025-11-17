import 'dart:convert';
import 'package:http/http.dart' as http;
import 'local_storage_service.dart';

class JioSaavnService {
  static const String baseUrl = 'https://jiosaavn-api-gules-delta.vercel.app';
  
  // Cache for API responses
  final Map<String, Map<String, dynamic>> _songCache = {};
  final Map<String, Map<String, dynamic>> _albumCache = {};
  final Map<String, Map<String, dynamic>> _playlistCache = {};
  final Map<String, Map<String, dynamic>> _artistCache = {};
  
  // Cache expiry time (5 minutes)
  final Map<String, DateTime> _cacheTimestamps = {};
  static const Duration _cacheExpiry = Duration(minutes: 5);

  // Global Search
  Future<Map<String, dynamic>> searchAll(String query) async {
    try {
      final uri = Uri.parse('$baseUrl/api/search').replace(queryParameters: {'query': query});
      print('Searching all: $uri');
      final response = await http.get(uri);
      print('Search all response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error in search all: $e');
      return {};
    }
  }

  // Search Songs
  Future<Map<String, dynamic>> searchSongs(String query, {int page = 0, int limit = 10}) async {
    try {
      final params = {
        'query': query,
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      final uri = Uri.parse('$baseUrl/api/search/songs').replace(queryParameters: params);
      print('Searching songs: $uri');
      final response = await http.get(uri);
      print('Search songs response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error searching songs: $e');
      return {};
    }
  }

  // Search Albums
  Future<Map<String, dynamic>> searchAlbums(String query, {int page = 0, int limit = 10}) async {
    try {
      final params = {
        'query': query,
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      final uri = Uri.parse('$baseUrl/api/search/albums').replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error searching albums: $e');
      return {};
    }
  }

  // Search Artists
  Future<Map<String, dynamic>> searchArtists(String query, {int page = 0, int limit = 10}) async {
    try {
      final params = {
        'query': query,
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      final uri = Uri.parse('$baseUrl/api/search/artists').replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error searching artists: $e');
      return {};
    }
  }

  // Search Playlists
  Future<Map<String, dynamic>> searchPlaylists(String query, {int page = 0, int limit = 10}) async {
    try {
      final params = {
        'query': query,
        'page': page.toString(),
        'limit': limit.toString(),
      };
      
      final uri = Uri.parse('$baseUrl/api/search/playlists').replace(queryParameters: params);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error searching playlists: $e');
      return {};
    }
  }

  // Get Song by ID with caching
  Future<Map<String, dynamic>> getSongById(String id) async {
    // Check persistent cache first (from imports)
    try {
      final localStorageService = LocalStorageService();
      final cachedData = await localStorageService.getCachedSongData(id);
      if (cachedData != null) {
        print('Using persistent cached song: $id, data keys: ${cachedData.keys}');
        // Also update in-memory cache
        _songCache[id] = cachedData;
        _cacheTimestamps['song_$id'] = DateTime.now();
        return cachedData;
      } else {
        print('No persistent cache found for: $id');
      }
    } catch (e) {
      print('Error checking persistent cache: $e');
    }
    
    // Check in-memory cache
    final cacheKey = 'song_$id';
    if (_songCache.containsKey(id)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null && DateTime.now().difference(timestamp) < _cacheExpiry) {
        print('Using in-memory cached song: $id');
        return _songCache[id]!;
      }
    }
    
    try {
      final uri = Uri.parse('$baseUrl/api/songs/$id');
      print('Getting song by ID: $uri');
      final response = await http.get(uri);
      print('Get song response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final songs = data['data'] as List;
          if (songs.isNotEmpty) {
            final songData = Map<String, dynamic>.from(songs[0] as Map);
            
            // Cache the result in memory
            _songCache[id] = songData;
            _cacheTimestamps[cacheKey] = DateTime.now();
            
            return songData;
          }
        }
      }
      return {};
    } catch (e) {
      print('Error getting song by id: $e');
      return {};
    }
  }

  // Get Songs by IDs
  Future<List<dynamic>> getSongsByIds(String ids) async {
    try {
      final uri = Uri.parse('$baseUrl/api/songs').replace(queryParameters: {'ids': ids});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as List<dynamic>;
        }
      }
      return [];
    } catch (e) {
      print('Error getting songs by ids: $e');
      return [];
    }
  }

  // Get Song Suggestions
  Future<List<dynamic>> getSongSuggestions(String id, {int limit = 10}) async {
    try {
      final uri = Uri.parse('$baseUrl/api/songs/$id/suggestions')
          .replace(queryParameters: {'limit': limit.toString()});
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as List<dynamic>;
        }
      }
      return [];
    } catch (e) {
      print('Error getting song suggestions: $e');
      return [];
    }
  }

  // Get Album by ID with caching
  Future<Map<String, dynamic>> getAlbumById(String id) async {
    // Check cache first
    final cacheKey = 'album_$id';
    if (_albumCache.containsKey(id)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null && DateTime.now().difference(timestamp) < _cacheExpiry) {
        print('Using cached album: $id');
        return _albumCache[id]!;
      }
    }
    
    try {
      final uri = Uri.parse('$baseUrl/api/albums').replace(queryParameters: {'id': id});
      print('Getting album by ID: $uri');
      final response = await http.get(uri);
      print('Get album response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final albumData = Map<String, dynamic>.from(data['data'] as Map);
          
          // Cache the result
          _albumCache[id] = albumData;
          _cacheTimestamps[cacheKey] = DateTime.now();
          
          return albumData;
        }
      }
      return {};
    } catch (e) {
      print('Error getting album: $e');
      return {};
    }
  }

  // Get Artist by ID with caching
  Future<Map<String, dynamic>> getArtistById(String id, {
    int page = 0,
    int songCount = 10,
    int albumCount = 10,
    String sortBy = 'popularity',
    String sortOrder = 'desc',
  }) async {
    // Check cache first
    final cacheKey = 'artist_${id}_${page}_${songCount}_$albumCount';
    if (_artistCache.containsKey(cacheKey)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null && DateTime.now().difference(timestamp) < _cacheExpiry) {
        print('Using cached artist: $id');
        return _artistCache[cacheKey]!;
      }
    }
    
    try {
      final uri = Uri.parse('$baseUrl/api/artists/$id').replace(queryParameters: {
        'page': page.toString(),
        'songCount': songCount.toString(),
        'albumCount': albumCount.toString(),
        'sortBy': sortBy,
        'sortOrder': sortOrder,
      });
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final artistData = Map<String, dynamic>.from(data['data'] as Map);
          
          // Cache the result
          _artistCache[cacheKey] = artistData;
          _cacheTimestamps[cacheKey] = DateTime.now();
          
          return artistData;
        }
      }
      return {};
    } catch (e) {
      print('Error getting artist: $e');
      return {};
    }
  }

  // Get Artist Songs
  Future<Map<String, dynamic>> getArtistSongs(String id, {
    int page = 0,
    String sortBy = 'popularity',
    String sortOrder = 'desc',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/artists/$id/songs').replace(queryParameters: {
        'page': page.toString(),
        'sortBy': sortBy,
        'sortOrder': sortOrder,
      });
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting artist songs: $e');
      return {};
    }
  }

  // Get Artist Albums
  Future<Map<String, dynamic>> getArtistAlbums(String id, {
    int page = 0,
    String sortBy = 'popularity',
    String sortOrder = 'desc',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/artists/$id/albums').replace(queryParameters: {
        'page': page.toString(),
        'sortBy': sortBy,
        'sortOrder': sortOrder,
      });
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting artist albums: $e');
      return {};
    }
  }

  // Get Playlist by ID with caching
  Future<Map<String, dynamic>> getPlaylistById(String id, {int page = 0, int limit = 10}) async {
    // Check cache first
    final cacheKey = 'playlist_${id}_${page}_$limit';
    if (_playlistCache.containsKey(cacheKey)) {
      final timestamp = _cacheTimestamps[cacheKey];
      if (timestamp != null && DateTime.now().difference(timestamp) < _cacheExpiry) {
        print('Using cached playlist: $id');
        return _playlistCache[cacheKey]!;
      }
    }
    
    try {
      final uri = Uri.parse('$baseUrl/api/playlists').replace(queryParameters: {
        'id': id,
        'page': page.toString(),
        'limit': limit.toString(),
      });
      print('Getting playlist by ID: $uri');
      final response = await http.get(uri);
      print('Get playlist response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final playlistData = Map<String, dynamic>.from(data['data'] as Map);
          
          // Cache the result
          _playlistCache[cacheKey] = playlistData;
          _cacheTimestamps[cacheKey] = DateTime.now();
          
          return playlistData;
        }
      }
      return {};
    } catch (e) {
      print('Error getting playlist: $e');
      return {};
    }
  }

  // Helper method for backward compatibility - returns list of song results
  Future<List<dynamic>> search({
    required String query,
    required String type,
    int page = 1,
    int n = 50,
  }) async {
    try {
      Map<String, dynamic> result;
      
      switch (type) {
        case 'song':
          result = await searchSongs(query, page: page - 1, limit: n);
          break;
        case 'album':
          result = await searchAlbums(query, page: page - 1, limit: n);
          break;
        case 'artist':
          result = await searchArtists(query, page: page - 1, limit: n);
          break;
        case 'playlist':
          result = await searchPlaylists(query, page: page - 1, limit: n);
          break;
        default:
          result = {};
      }
      
      return result['results'] ?? [];
    } catch (e) {
      print('Error in search: $e');
      return [];
    }
  }

  // Clear cache method
  void clearCache() {
    _songCache.clear();
    _albumCache.clear();
    _playlistCache.clear();
    _artistCache.clear();
    _cacheTimestamps.clear();
    print('Cache cleared');
  }
  
  // Additional endpoints from rajputhemant.dev API
  static const String altBaseUrl = 'https://jiosaavn.rajputhemant.dev';

  // Get Trending
  Future<Map<String, dynamic>> getTrending({String type = 'song', String? language}) async {
    try {
      final params = {
        'type': type,
        if (language != null) 'lang': language,
      };
      
      final uri = Uri.parse('$altBaseUrl/get/trending').replace(queryParameters: params);
      print('Getting trending: $uri');
      final response = await http.get(uri);
      print('Trending response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'SUCCESS' && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting trending: $e');
      return {};
    }
  }

  // Get Charts
  Future<List<dynamic>> getCharts({String? language}) async {
    try {
      final params = {
        if (language != null) 'lang': language,
      };
      
      final uri = Uri.parse('$altBaseUrl/get/charts').replace(queryParameters: params);
      print('Getting charts: $uri');
      final response = await http.get(uri);
      print('Charts response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'SUCCESS' && data['data'] != null) {
          return data['data'] as List<dynamic>;
        }
      }
      return [];
    } catch (e) {
      print('Error getting charts: $e');
      return [];
    }
  }

  // Get Top Albums
  Future<Map<String, dynamic>> getTopAlbums({String? language}) async {
    try {
      final params = {
        if (language != null) 'lang': language,
      };
      
      final uri = Uri.parse('$altBaseUrl/get/top-albums').replace(queryParameters: params);
      print('Getting top albums: $uri');
      final response = await http.get(uri);
      print('Top albums response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'SUCCESS' && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting top albums: $e');
      return {};
    }
  }

  // Get Featured Playlists
  Future<Map<String, dynamic>> getFeaturedPlaylists({String? language}) async {
    try {
      final params = {
        if (language != null) 'lang': language,
      };
      
      final uri = Uri.parse('$altBaseUrl/get/featured-playlists').replace(queryParameters: params);
      print('Getting featured playlists: $uri');
      final response = await http.get(uri);
      print('Featured playlists response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'SUCCESS' && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting featured playlists: $e');
      return {};
    }
  }

  // Get Top Artists
  Future<Map<String, dynamic>> getTopArtists({String? language}) async {
    try {
      final params = {
        if (language != null) 'lang': language,
      };
      
      final uri = Uri.parse('$altBaseUrl/get/top-artists').replace(queryParameters: params);
      print('Getting top artists: $uri');
      final response = await http.get(uri);
      print('Top artists response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'SUCCESS' && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return {};
    } catch (e) {
      print('Error getting top artists: $e');
      return {};
    }
  }
}
