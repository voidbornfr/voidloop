import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'config/supabase_config.dart';
import 'screens/splash_screen.dart';
import 'services/audio_service.dart';
import 'services/local_storage_service.dart';
import 'services/playlist_service.dart';
import 'services/battery_optimization_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize background audio service (mobile only)
  final isDesktop = !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  if (!isDesktop) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.voidloop.audio',
      androidNotificationChannelName: 'VoidLoop Audio',
      androidNotificationChannelDescription: 'VoidLoop music playback',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'mipmap/ic_launcher',
      androidShowNotificationBadge: true,
      notificationColor: const Color(0xFF000000),
    );
  } else {
    print('✅ Desktop mode - skipping just_audio_background initialization');
  }
  
  await Hive.initFlutter();
  await LocalStorageService.init();
  await PlaylistService.init();
  await SupabaseConfig.initialize();
  
  // Request battery optimization exemption for uninterrupted background playback (mobile only)
  if (!isDesktop) {
    await BatteryOptimizationService.requestBatteryOptimizationExemption();
  }
  
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AudioPlayerService()),
      ],
      child: const VoidLoopApp(),
    ),
  );
}

class VoidLoopApp extends StatefulWidget {
  const VoidLoopApp({super.key});

  @override
  State<VoidLoopApp> createState() => _VoidLoopAppState();
}

class _VoidLoopAppState extends State<VoidLoopApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    final audioService = Provider.of<AudioPlayerService>(context, listen: false);
    
    switch (state) {
      case AppLifecycleState.resumed:
        print('📱 App resumed');
        audioService.handleAppLifecycleChange(false);
        break;
      case AppLifecycleState.paused:
        print('📱 App paused');
        audioService.handleAppLifecycleChange(true);
        break;
      case AppLifecycleState.inactive:
        print('📱 App inactive');
        break;
      case AppLifecycleState.detached:
        print('📱 App detached');
        break;
      case AppLifecycleState.hidden:
        print('📱 App hidden');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoidLoop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: Colors.white,
        colorScheme: const ColorScheme.dark(
          primary: Colors.white,
          secondary: Colors.white70,
          surface: Color(0xFF121212),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          elevation: 0,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(color: Colors.white),
          bodyMedium: TextStyle(color: Colors.white70),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
