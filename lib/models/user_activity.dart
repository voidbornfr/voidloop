class UserActivity {
  final String id;
  final String userId;
  final String songId;
  final String action;
  final int score;
  final DateTime timestamp;

  UserActivity({
    required this.id,
    required this.userId,
    required this.songId,
    required this.action,
    required this.score,
    required this.timestamp,
  });

  factory UserActivity.fromJson(Map<String, dynamic> json) {
    return UserActivity(
      id: json['id'],
      userId: json['user_id'],
      songId: json['song_id'],
      action: json['action'],
      score: json['score'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'song_id': songId,
      'action': action,
      'score': score,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  static int getScoreForAction(String action) {
    switch (action) {
      case 'play':
        return 3;
      case 'like':
        return 5;
      case 'add':
        return 4;
      case 'skip':
        return -2;
      case 'replay':
        return 4;
      default:
        return 0;
    }
  }
}
