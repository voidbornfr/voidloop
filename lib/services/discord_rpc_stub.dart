/// Stub implementation for web/unsupported platforms
class DiscordRPCWindows {
  Future<bool> connect() async => false;
  
  Future<bool> updatePresence({
    required String songName,
    required String artistName,
    required bool isPlaying,
    int? startTimestamp,
    int? endTimestamp,
  }) async => false;
  
  Future<bool> clearPresence() async => false;
  
  void disconnect() {}
  
  bool get isConnected => false;
}
