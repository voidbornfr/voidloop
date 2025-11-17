import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

class BatteryOptimizationService {
  static Future<void> requestBatteryOptimizationExemption() async {
    if (!Platform.isAndroid) return;
    
    try {
      // Request to ignore battery optimizations for uninterrupted playback
      final status = await Permission.ignoreBatteryOptimizations.status;
      
      if (!status.isGranted) {
        print('📱 Requesting battery optimization exemption...');
        final result = await Permission.ignoreBatteryOptimizations.request();
        
        if (result.isGranted) {
          print('✅ Battery optimization exemption granted');
        } else {
          print('⚠️ Battery optimization exemption denied - background playback may be affected');
        }
      } else {
        print('✅ Battery optimization already exempted');
      }
    } catch (e) {
      print('❌ Error requesting battery optimization exemption: $e');
    }
  }
  
  static Future<bool> isBatteryOptimizationExempted() async {
    if (!Platform.isAndroid) return true;
    
    try {
      final status = await Permission.ignoreBatteryOptimizations.status;
      return status.isGranted;
    } catch (e) {
      print('❌ Error checking battery optimization status: $e');
      return false;
    }
  }
}
