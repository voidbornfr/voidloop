class DeezerTrack {
  final String id;
  final String title;
  final String artistName;
  final String albumTitle;
  final String albumCover;
  final int duration;

  DeezerTrack({
    required this.id,
    required this.title,
    required this.artistName,
    required this.albumTitle,
    required this.albumCover,
    required this.duration,
  });

  factory DeezerTrack.fromJson(Map<String, dynamic> json) {
    return DeezerTrack(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      artistName: json['artist']?['name'] ?? '',
      albumTitle: json['album']?['title'] ?? '',
      albumCover: json['album']?['cover_xl'] ?? json['album']?['cover_big'] ?? '',
      duration: json['duration'] ?? 0,
    );
  }

  // Create search query for JioSaavn
  String get searchQuery => '$title $artistName';
}

class DeezerPlaylist {
  final String id;
  final String title;
  final String picture;
  final int nbTracks;

  DeezerPlaylist({
    required this.id,
    required this.title,
    required this.picture,
    required this.nbTracks,
  });

  factory DeezerPlaylist.fromJson(Map<String, dynamic> json) {
    return DeezerPlaylist(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      picture: json['picture_xl'] ?? json['picture_big'] ?? '',
      nbTracks: json['nb_tracks'] ?? 0,
    );
  }
}
