import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/jiosaavn_service.dart';
import '../services/local_storage_service.dart';
import '../services/audio_service.dart';
import '../models/song.dart';
import '../widgets/mini_player.dart';
import 'search_screen.dart';
import 'library_screen.dart';
import 'player_screen.dart';
import 'album_detail_screen.dart';
import 'artist_detail_screen.dart';
import 'jiosaavn_playlist_detail_screen.dart';
import 'section_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final JioSaavnService _jioSaavnService = JioSaavnService();
  final LocalStorageService _localStorageService = LocalStorageService();
  
  final Map<String, List<dynamic>> _sections = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  bool _hasRefreshed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Only refresh once to avoid repeated calls
    if (!_hasRefreshed && mounted) {
      _hasRefreshed = true;
      _refreshRecentlyPlayed();
    }
  }

  Future<void> _refreshRecentlyPlayed() async {
    // Only refresh recently played, not all sections
    try {
      final recentSongIds = await _localStorageService.getRecentlyPlayedSongs(limit: 10);
      
      if (recentSongIds.isEmpty) return;
      
      final recentSongs = <dynamic>[];
      for (var songId in recentSongIds.take(10)) {
        try {
          final songData = await _jioSaavnService.getSongById(songId);
          if (songData.isNotEmpty) {
            recentSongs.add(songData);
          }
        } catch (e) {
          print('Error loading recent song $songId: $e');
        }
      }
      
      if (recentSongs.isNotEmpty && mounted) {
        setState(() {
          _sections['Recently Played'] = recentSongs;
        });
      }
    } catch (e) {
      print('Error refreshing recently played: $e');
    }
  }

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);
    
    try {
      print('Starting to load home data...');
      
      // Load recently played and recommendations first
      await _loadRecentlyPlayed();
      await _loadRecommendations();
      
      // Load different sections using search queries (reduced to 15 items for performance)
      final results = await Future.wait([
        _jioSaavnService.searchSongs('trending 2024', limit: 15),
        _jioSaavnService.searchSongs('top hits 2024', limit: 15),
        _jioSaavnService.searchAlbums('new albums 2024', limit: 15),
        _jioSaavnService.searchPlaylists('top playlists', limit: 15),
        _jioSaavnService.searchArtists('popular artists', limit: 15),
        _jioSaavnService.searchSongs('bollywood hits', limit: 15),
        _jioSaavnService.searchSongs('english songs', limit: 15),
        _jioSaavnService.searchSongs('punjabi songs', limit: 15),
        _jioSaavnService.searchSongs('romantic songs', limit: 15),
        _jioSaavnService.searchSongs('party songs', limit: 15),
      ]);
      
      print('Home data loaded successfully');
      
      setState(() {
        _sections['Trending Now'] = (results[0] as Map<String, dynamic>)['results'] ?? [];
        _sections['Top Hits'] = (results[1] as Map<String, dynamic>)['results'] ?? [];
        _sections['New Albums'] = (results[2] as Map<String, dynamic>)['results'] ?? [];
        _sections['Featured Playlists'] = (results[3] as Map<String, dynamic>)['results'] ?? [];
        _sections['Popular Artists'] = (results[4] as Map<String, dynamic>)['results'] ?? [];
        _sections['Bollywood'] = (results[5] as Map<String, dynamic>)['results'] ?? [];
        _sections['English Hits'] = (results[6] as Map<String, dynamic>)['results'] ?? [];
        _sections['Punjabi'] = (results[7] as Map<String, dynamic>)['results'] ?? [];
        _sections['Romantic'] = (results[8] as Map<String, dynamic>)['results'] ?? [];
        _sections['Party'] = (results[9] as Map<String, dynamic>)['results'] ?? [];
        
        _isLoading = false;
      });
      
      print('State updated with ${_sections.length} sections');
      _sections.forEach((key, value) {
        print('Section "$key": ${value.length} items');
      });
    } catch (e, stackTrace) {
      print('Error loading home data: $e');
      print('Stack trace: $stackTrace');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRecentlyPlayed() async {
    try {
      print('Loading recently played songs...');
      final recentSongIds = await _localStorageService.getRecentlyPlayedSongs(limit: 10);
      
      if (recentSongIds.isEmpty) {
        print('No recently played songs found');
        return;
      }
      
      print('Found ${recentSongIds.length} recently played songs');
      
      // Fetch song details for recently played songs
      final recentSongs = <dynamic>[];
      for (var songId in recentSongIds.take(10)) {
        try {
          final songData = await _jioSaavnService.getSongById(songId);
          if (songData.isNotEmpty) {
            recentSongs.add(songData);
          }
        } catch (e) {
          print('Error loading recent song $songId: $e');
        }
      }
      
      if (recentSongs.isNotEmpty) {
        setState(() {
          _sections['Recently Played'] = recentSongs;
        });
        print('Loaded ${recentSongs.length} recently played songs');
      }
    } catch (e) {
      print('Error loading recently played: $e');
    }
  }

  Future<void> _loadRecommendations() async {
    try {
      print('Loading recommendations...');
      final recentSongIds = await _localStorageService.getRecentlyPlayedSongs(limit: 5);
      
      if (recentSongIds.isEmpty) {
        print('No recent songs for recommendations, using popular song for suggestions');
        // Use a popular song ID to get recommendations for new users
        try {
          final suggestions = await _jioSaavnService.getSongSuggestions('yDeAS8Eh', limit: 20);
          if (suggestions.isNotEmpty) {
            setState(() {
              _sections['Recommended for You'] = suggestions;
            });
            print('Loaded ${suggestions.length} default recommendations');
          }
        } catch (e) {
          print('Error getting default recommendations: $e');
        }
        return;
      }
      
      print('Getting recommendations based on ${recentSongIds.length} recent songs');
      
      // Get suggestions for the most recent songs
      final allSuggestions = <dynamic>[];
      final seenIds = <String>{};
      
      for (var songId in recentSongIds.take(3)) {
        try {
          final suggestions = await _jioSaavnService.getSongSuggestions(songId, limit: 10);
          
          for (var suggestion in suggestions) {
            final id = suggestion['id'] as String;
            if (!seenIds.contains(id) && !recentSongIds.contains(id)) {
              seenIds.add(id);
              allSuggestions.add(suggestion);
              
              if (allSuggestions.length >= 20) break;
            }
          }
          
          if (allSuggestions.length >= 20) break;
        } catch (e) {
          print('Error getting suggestions for song $songId: $e');
        }
      }
      
      if (allSuggestions.isNotEmpty) {
        setState(() {
          _sections['Recommended for You'] = allSuggestions;
        });
        print('Loaded ${allSuggestions.length} personalized recommendations');
      }
    } catch (e) {
      print('Error loading recommendations: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioService = Provider.of<AudioPlayerService>(context);
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          IndexedStack(
            index: _selectedIndex,
            children: [
              _buildHomeTab(),
              const SearchScreen(),
              const LibraryScreen(),
            ],
          ),
          if (audioService.currentSong != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PlayerScreen()),
                      );
                    },
                    child: const MiniPlayer(),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
                    ),
                    child: BottomNavigationBar(
                      currentIndex: _selectedIndex,
                      onTap: (index) => setState(() => _selectedIndex = index),
                      backgroundColor: Colors.black,
                      selectedItemColor: Colors.white,
                      unselectedItemColor: Colors.white38,
                      type: BottomNavigationBarType.fixed,
                      elevation: 0,
                      items: const [
                        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
                        BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
                        BottomNavigationBarItem(icon: Icon(Icons.library_music), label: 'Library'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      bottomNavigationBar: audioService.currentSong == null
          ? Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Colors.white12, width: 0.5)),
              ),
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                onTap: (index) => setState(() => _selectedIndex = index),
                backgroundColor: Colors.black,
                selectedItemColor: Colors.white,
                unselectedItemColor: Colors.white38,
                type: BottomNavigationBarType.fixed,
                elevation: 0,
                items: const [
                  BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
                  BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
                  BottomNavigationBarItem(icon: Icon(Icons.library_music), label: 'Library'),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildHomeTab() {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          floating: true,
          snap: true,
          backgroundColor: Colors.black,
          title: Row(
            children: [
              Image.asset(
                'public/logo.png',
                height: 40,
                width: 40,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              const Text(
                'VoidLoop',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: const Text(
                  'By VoidBorn',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_isLoading)
          const SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.white),
                  SizedBox(height: 20),
                  Text(
                    'Loading music...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                _buildGreetingSection(),
                const SizedBox(height: 20),
                ..._buildAllSections(),
                const SizedBox(height: 100),
              ],
            ),
          ),
      ],
    );
  }

  List<Widget> _buildAllSections() {
    final widgets = <Widget>[];
    
    // Define section order with Recently Played and Recommended at top
    final sectionOrder = [
      'Recently Played',
      'Recommended for You',
      'Trending Now',
      'Top Hits',
      'New Albums',
      'Featured Playlists',
      'Popular Artists',
      'Bollywood',
      'English Hits',
      'Punjabi',
      'Romantic',
      'Party',
    ];
    
    for (var title in sectionOrder) {
      final items = _sections[title];
      if (items != null && items.isNotEmpty) {
        widgets.add(_buildSection(title, items));
        widgets.add(const SizedBox(height: 25));
      }
    }
    
    return widgets;
  }

  Widget _buildGreetingSection() {
    final hour = DateTime.now().hour;
    String greeting;
    
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    } else {
      greeting = 'Good Evening';
    }
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Text(
        greeting,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<dynamic> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SectionDetailScreen(
                        sectionTitle: title,
                        items: items,
                      ),
                    ),
                  );
                },
                child: const Text(
                  'See all',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _HorizontalScrollSection(
          items: items,
          sectionTitle: title,
          onCardTap: _handleCardTap,
        ),
      ],
    );
  }

  void _handleCardTap(dynamic item, String sectionTitle) {
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    final itemType = item['type'] ?? '';
    final itemId = item['id'] ?? '';
    final itemName = item['name'] ?? item['title'] ?? 'Unknown';
    
    // Get image URL
    final imageList = item['image'] as List?;
    final imageUrl = imageList != null && imageList.isNotEmpty
        ? (imageList.last['url'] ?? '')
        : null;
    
    // Check if it's a song - play immediately
    if (itemType == 'song' || item['downloadUrl'] != null) {
      try {
        final song = Song.fromJson(item);
        audioService.playSong(song, source: PlaylistSource.recommendations);
        print('Playing song: ${song.name}');
      } catch (e) {
        print('Error playing song: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error playing song')),
        );
      }
      return;
    }
    
    // Handle albums - navigate to detail screen
    if (itemType == 'album') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AlbumDetailScreen(
            albumId: itemId,
            albumName: itemName,
            albumImage: imageUrl,
          ),
        ),
      );
      return;
    }
    
    // Handle playlists - navigate to detail screen
    if (itemType == 'playlist') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => JioSaavnPlaylistDetailScreen(
            playlistId: itemId,
            playlistName: itemName,
            playlistImage: imageUrl,
          ),
        ),
      );
      return;
    }
    
    // Handle artists - navigate to detail screen
    if (itemType == 'artist' || sectionTitle.contains('Artist')) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ArtistDetailScreen(
            artistId: itemId,
            artistName: itemName,
            artistImage: imageUrl,
          ),
        ),
      );
      return;
    }
    
    // Fallback for unknown types
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cannot open ${itemType}')),
    );
  }
}


// Horizontal scroll section with mouse wheel support for Windows
class _HorizontalScrollSection extends StatefulWidget {
  final List<dynamic> items;
  final String sectionTitle;
  final Function(dynamic, String) onCardTap;

  const _HorizontalScrollSection({
    required this.items,
    required this.sectionTitle,
    required this.onCardTap,
  });

  @override
  State<_HorizontalScrollSection> createState() => _HorizontalScrollSectionState();
}

class _HorizontalScrollSectionState extends State<_HorizontalScrollSection> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 190,
      child: Listener(
        onPointerSignal: (pointerSignal) {
          if (pointerSignal is PointerScrollEvent) {
            // Enable horizontal scroll with mouse wheel/trackpad on Windows
            if (_scrollController.hasClients) {
              final offset = pointerSignal.scrollDelta.dy;
              final newOffset = (_scrollController.offset + offset).clamp(
                0.0,
                _scrollController.position.maxScrollExtent,
              );
              _scrollController.jumpTo(newOffset);
            }
          }
        },
        child: Scrollbar(
          controller: _scrollController,
          thumbVisibility: false,
          child: ListView.builder(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            physics: const BouncingScrollPhysics(),
            itemCount: widget.items.length > 20 ? 20 : widget.items.length,
            itemBuilder: (context, index) {
              final item = widget.items[index];
              return _buildCard(item);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildCard(dynamic item) {
    // Handle different item types (songs, albums, playlists, artists)
    final imageList = item['image'] as List?;
    final imageUrl = imageList != null && imageList.isNotEmpty
        ? (imageList.last['url'] ?? '')
        : '';
    
    final title = item['name'] ?? item['title'] ?? 'Unknown';
    final subtitle = item['description'] ?? 
                     item['primaryArtists'] ?? 
                     item['artist'] ?? 
                     item['singers'] ?? 
                     '';
    
    final isArtist = widget.sectionTitle.contains('Artist');
    final isSong = item['type'] == 'song' || item['downloadUrl'] != null;
    
    return GestureDetector(
      onTap: () => widget.onCardTap(item, widget.sectionTitle),
      onLongPress: () {
        if (isSong) {
          try {
            final song = Song.fromJson(item);
            final audioService = Provider.of<AudioPlayerService>(context, listen: false);
            audioService.addToQueue(song);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(Icons.queue_music, color: Colors.white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Added "${song.name}" to queue',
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
          } catch (e) {
            print('Error adding to queue: $e');
          }
        }
      },
      child: Container(
        width: 140,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          crossAxisAlignment: isArtist ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(isArtist ? 70 : 8),
              child: Container(
                width: 140,
                height: 140,
                color: Colors.grey[900],
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          color: Colors.grey[900],
                          child: Icon(
                            isArtist ? Icons.person : Icons.music_note,
                            color: Colors.white38,
                            size: 50,
                          ),
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          isArtist ? Icons.person : Icons.music_note,
                          color: Colors.white38,
                          size: 50,
                        ),
                      )
                    : Icon(
                        isArtist ? Icons.person : Icons.music_note,
                        color: Colors.white38,
                        size: 50,
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: isArtist ? TextAlign.center : TextAlign.start,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (subtitle.isNotEmpty && !isArtist)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
