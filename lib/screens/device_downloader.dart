import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class DeviceDownloader {
  final Dio dio = Dio();

  Future<String> getSavePath(String fileName) async {
    final dir = await getExternalStorageDirectory();

    final downloadDir = Directory("${dir!.path}/MediaNest");

    if (!await downloadDir.exists()) {
      await downloadDir.create(recursive: true);
    }

    return "${downloadDir.path}/$fileName";
  }

  Future<void> downloadFile({
    required String url,
    required String fileName,
    Function(double progress)? onProgress,
  }) async {

    await Permission.storage.request();

    final savePath = await getSavePath(fileName);

    await dio.download(
      url,
      savePath,
      onReceiveProgress: (received, total) {
        if (total != -1) {
          onProgress?.call(received / total);
        }
      },
    );

    print("✅ Saved at: $savePath");

    // 📱 OPTIONAL: file will still appear in file manager
  }
}