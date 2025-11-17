class DownloadUrl {
  final String quality;
  final String url;

  DownloadUrl({required this.quality, required this.url});

  factory DownloadUrl.fromJson(Map<String, dynamic> json) {
    return DownloadUrl(
      quality: json['quality'] ?? '',
      url: json['url'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'url': url,
    };
  }
}

class Song {
  final String id;
  final String name;
  final String? album;
  final List<Artist> artists;
  final String imageUrl;
  final String? downloadUrl;
  final List<DownloadUrl> downloadUrls;
  final int? duration;
  final String? language;
  final bool explicitContent;

  Song({
    required this.id,
    required this.name,
    this.album,
    required this.artists,
    required this.imageUrl,
    this.downloadUrl,
    List<DownloadUrl>? downloadUrls,
    this.duration,
    this.language,
    this.explicitContent = false,
  }) : downloadUrls = downloadUrls ?? [];

  factory Song.fromJson(Map<String, dynamic> json) {
    return Song(
      id: json['id'] ?? '',
      name: json['name'] ?? json['title'] ?? '',
      album: json['album']?['name'] ?? json['album'],
      artists: (json['artists']?['primary'] as List?)
              ?.map((a) => Artist.fromJson(a))
              .toList() ??
          [],
      imageUrl: _extractImageUrl(json['image']),
      downloadUrl: _extractDownloadUrl(json['downloadUrl']),
      downloadUrls: _extractDownloadUrls(json['downloadUrl']),
      duration: json['duration'],
      language: json['language'],
      explicitContent: json['explicitContent'] ?? false,
    );
  }

  static String _extractImageUrl(dynamic image) {
    if (image is List && image.isNotEmpty) {
      return image.last['url'] ?? '';
    }
    return image?.toString() ?? '';
  }

  static String? _extractDownloadUrl(dynamic downloadUrl) {
    if (downloadUrl is List && downloadUrl.isNotEmpty) {
      return downloadUrl.last['url'];
    }
    return downloadUrl?.toString();
  }

  static List<DownloadUrl> _extractDownloadUrls(dynamic downloadUrl) {
    if (downloadUrl is List) {
      return downloadUrl
          .map((item) => DownloadUrl.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    return [];
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'title': name,
      'album': album,
      'artists': {
        'primary': artists.map((a) => a.toJson()).toList(),
      },
      'image': imageUrl,
      'downloadUrl': downloadUrls.map((d) => d.toJson()).toList(),
      'duration': duration,
      'language': language,
      'explicitContent': explicitContent,
    };
  }

  Map<String, dynamic> toSupabaseJson() {
    return {
      'id': id,
      'title': name,
      'artist': artists.map((a) => a.name).join(', '),
      'album': album,
      'genre': null,
      'language': language,
      'image_url': imageUrl,
      'release_year': null,
    };
  }
}

class Artist {
  final String id;
  final String name;
  final String? imageUrl;

  Artist({
    required this.id,
    required this.name,
    this.imageUrl,
  });

  factory Artist.fromJson(Map<String, dynamic> json) {
    return Artist(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      imageUrl: json['image'] is List && (json['image'] as List).isNotEmpty
          ? json['image'][0]['url']
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image': imageUrl != null ? [{'url': imageUrl}] : [],
    };
  }
}
