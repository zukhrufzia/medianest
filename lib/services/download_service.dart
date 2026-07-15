import 'dart:io';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class DownloadService {
  
  /// Request storage/gallery permissions
  static Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      // Android 13+ ke liye photos aur videos permissions zaroori hain
      Map<Permission, PermissionStatus> statuses = await [
        Permission.photos,
        Permission.videos,
        Permission.storage,
      ].request();
      
      return statuses[Permission.photos]?.isGranted == true || 
             statuses[Permission.storage]?.isGranted == true;
    }
    return true;
  }

  /// Download file
  static Future<String?> downloadFile({
    required String url,
    required String fileName,
    bool saveToGallery = true,
    Function(double progress)? onProgress,
  }) async {
    try {
      // 1. Permissions check karein
      bool hasPermission = await requestPermissions();
      if (!hasPermission) {
        print("Permissions not granted");
        return null;
      }

      // 2. Temp Directory ka path lein (Yahan Gal ko access mil jata hai)
      final tempDir = await getTemporaryDirectory();
      final filePath = "${tempDir.path}/$fileName";

      // 3. Dio se file temp folder mein download karein
      await Dio().download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );

      // 4. Save image/video to phone gallery using Gal
      if (saveToGallery) {
        final lowerName = fileName.toLowerCase();

        if (lowerName.endsWith(".mp4") || lowerName.endsWith(".mov")) {
          await Gal.putVideo(filePath);
        } else if (lowerName.endsWith(".jpg") ||
            lowerName.endsWith(".jpeg") ||
            lowerName.endsWith(".png")) {
          await Gal.putImage(filePath);
        }
        print("successfully saved in gallery!");
      }

      return filePath;
    } catch (e) {
      print("Download Error: $e");
      return null;
    }
  }
}