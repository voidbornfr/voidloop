class Playlist {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final List<String> songIds;
  final String userId;
  final DateTime createdAt;

  Playlist({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.songIds,
    required this.userId,
    required this.createdAt,
  });

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      imageUrl: json['image_url'],
      songIds: List<String>.from(json['song_ids'] ?? []),
      userId: json['user_id'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'image_url': imageUrl,
      'song_ids': songIds,
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
