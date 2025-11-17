# Keep audio service classes
-keep class com.ryanheise.audioservice.** { *; }
-keep class com.ryanheise.just_audio.** { *; }
-keep class com.google.android.exoplayer2.** { *; }

# Keep media session classes
-keep class androidx.media.** { *; }
-keep interface androidx.media.** { *; }

# Keep notification classes
-keep class androidx.core.app.NotificationCompat** { *; }

# Keep audio focus classes
-keep class android.media.AudioManager** { *; }
-keep class android.media.AudioFocusRequest** { *; }
