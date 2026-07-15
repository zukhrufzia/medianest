import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:medianest/config/app-config.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../state/app_state.dart';
import 'package:open_file/open_file.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import '../theme/terra_theme.dart';

class DownloaderScreen extends StatefulWidget {
  const DownloaderScreen({super.key});

  @override
  State<DownloaderScreen> createState() => _DownloaderScreenState();
}

class _DownloaderScreenState extends State<DownloaderScreen> {
  final TextEditingController _urlController = TextEditingController();

  IO.Socket? socket;
  bool _connected = false;
  Timer? _clipboardTimer;
  String? _detectedLink;
  String? _detectedPlatform;
  bool _showSmartPopup = false;

  @override
  void initState() {
    super.initState();
    _initSocket();
    _startClipboardMonitoring();
  }

  void _initSocket() {
    socket = IO.io(
      AppConfig.baseUrl, 
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setExtraHeaders({'Connection': 'upgrade', 'Upgrade': 'websocket'})
          .disableAutoConnect()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(1000)
          .setTimeout(10000)
          .build(),
    );
    socket!.connect();

    socket!.onConnect((_) {
      if (mounted) setState(() => _connected = true);
    });

    socket!.onConnectError((data) {
      debugPrint("❌ Downloader socket connection error: $data");
      if (mounted) setState(() => _connected = false);
    });

    socket!.onDisconnect((_) {
      debugPrint("⚠️ Downloader socket disconnected");
      if (mounted) setState(() => _connected = false);
    });

    // Handle progress updates from socket connection
    socket!.on("download-progress", (data) {
      if (!mounted) return;

      final jobId = data["jobId"].toString();
      final percentRaw = data["percent"];
      final percent = (percentRaw is num)
          ? percentRaw.toDouble()
          : double.tryParse(percentRaw.toString()) ?? 0.0;

      context.read<AppState>().updateDownloadProgress(
        jobId,
        percent / 100.0,
        "${percent.toInt()}% downloading",
      );
    });

    // Handle download completed event
    socket!.on("download-complete", (data) async {
      debugPrint("✅ DOWNLOAD COMPLETE EVENT: $data");
      if (!mounted) return;

      final fileName = data["fileName"] ?? "";
      final filePath = data["filePath"] ?? "";

      context.read<AppState>().markCompleted(
        data["jobId"],
        filePath,
      );

      // Save file path details to local vault
      _addToVault(filePath);

      if (fileName.isNotEmpty) {
        await _saveToDevice(filePath);
      }
    });
  }

  // Trigger media download from custom url
  void startDownload(String url) {
    final appState = context.read<AppState>();
    final jobId = DateTime.now().millisecondsSinceEpoch.toString();
    final platform = appState.detectPlatform(url);

    appState.addNewDownload(
      jobId,
      "media_$platform",
      "Starting...",
      true,
      url: url,
    );

    if (socket != null && _connected) {
      socket!.emit("start-download", {
        "url": url,
        "quality": "high",
        "jobId": jobId,
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not connected to the server. Please wait.'),
          backgroundColor: Colors.red,
        ),
      );
    }

    if (_showSmartPopup) {
      setState(() {
        _showSmartPopup = false;
        _detectedLink = null;
        _detectedPlatform = null;
      });
    }
  }

  // Monitor system clipboard periodically for social media links
  void _startClipboardMonitoring() {
    _clipboardTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (!mounted) return;
      try {
        final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
        if (clipboardData == null || !mounted) return;
        
        final text = clipboardData.text?.trim() ?? '';

        if (text.isNotEmpty && _isValidSocialMediaLink(text)) {
          final platform = _detectPlatform(text);
          
          if (text != _urlController.text && text != _detectedLink && !_showSmartPopup) {
            setState(() {
              _detectedLink = text;
              _detectedPlatform = platform;
              _showSmartPopup = true;
            });
          }
        }
      } catch (e) {
        debugPrint("Clipboard check failed: $e");
      }
    });
  }

  bool _isValidSocialMediaLink(String text) {
    final lowerText = text.toLowerCase();
    return lowerText.contains('youtube.com') ||
           lowerText.contains('youtu.be') ||
           lowerText.contains('instagram.com') ||
           lowerText.contains('tiktok.com') ||
           lowerText.contains('facebook.com') ||
           lowerText.contains('twitter.com') ||
           lowerText.contains('x.com');
  }

  String _detectPlatform(String url) {
    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('youtube.com') || lowerUrl.contains('youtu.be')) return 'YouTube';
    if (lowerUrl.contains('instagram.com')) return 'Instagram';
    if (lowerUrl.contains('tiktok.com')) return 'TikTok';
    if (lowerUrl.contains('facebook.com')) return 'Facebook';
    if (lowerUrl.contains('twitter.com') || lowerUrl.contains('x.com')) return 'Twitter';
    return 'Social Media';
  }

  void _dismissSmartPopup() {
    setState(() {
      _showSmartPopup = false;
      _detectedLink = null;
      _detectedPlatform = null;
    });
  }

  void _acceptSmartDetection() {
    if (_detectedLink != null) {
      _urlController.text = _detectedLink!;
      startDownload(_detectedLink!);
    }
  }

  // Register downloaded media entry in local vault list
  void _addToVault(String serverFilePath) {
    try {
      final fileName = serverFilePath.split('\\').last.split('/').last;
      
      context.read<AppState>().addVaultFile(
        VaultFile(
          id: 'vault_${DateTime.now().millisecondsSinceEpoch}',
          name: fileName,
          size: 'Unknown',
          date: DateTime.now().toString().split(' ')[0],
          type: 'video',
        ),
      );
    } catch (e) {
      debugPrint('❌ Error adding to vault: $e');
    }
  }

  // Download media file locally and attempt to save to gallery or system directory
  // Download media file locally and attempt to save to gallery or system directory
  Future<void> _saveToDevice(String filePath) async {
    try {
      // 1. Request device storage permissions based on target Android version
      if (Platform.isAndroid) {
        // Android 13+ (SDK 33) ke liye photos aur videos permissions mangna zaroori hai
        Map<Permission, PermissionStatus> statuses = await [
          Permission.storage,
          Permission.photos,
          Permission.videos,
        ].request();
        
        debugPrint("Permissions Status: $statuses");
      }

      final dio = Dio();
      final fileName = filePath.split(RegExp(r'[\\/]')).last;
      final fileExtension = fileName.split('.').last.toLowerCase();

      // Setup clean path inside temp folder
      final tempDir = await getTemporaryDirectory();
      final localTempPath = '${tempDir.path}/$fileName';
      final localTempFile = File(localTempPath);
      
      final fileUrl = '${AppConfig.baseUrl}/downloads/$fileName';
      debugPrint("📡 Downloading file from server: $fileUrl");

      // Execute file download with ngrok header bypass
      await dio.download(
        fileUrl,
        localTempFile.path,
        options: Options(
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 90),
          headers: {
            "ngrok-skip-browser-warning": "true",
          },
        ),
      );

      if (await localTempFile.exists()) {
        bool gallerySuccess = false;
        
        // Attempt 1: Try registering media file into System Gallery using Gal Package
        try {
          if (fileExtension == 'jpg' || fileExtension == 'jpeg' || fileExtension == 'png') {
            await Gal.putImage(localTempFile.path);
          } else {
            await Gal.putVideo(localTempFile.path);
          }
          gallerySuccess = true;
          debugPrint("🎉 Saved to Gallery successfully!");
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('File saved to Gallery! 🎉'),
                backgroundColor: TerraTheme.primaryGreen,
                duration: Duration(seconds: 3),
              ),
            );
          }
        } catch (galError) {
          debugPrint("⚠️ Gallery save failed, trying fallback to File Manager: $galError");
        }
        
        // Attempt 2: Fallback / Copy to public downloads directory (File Manager)
        String downloadsDirectoryPath = '/storage/emulated/0/Download';
        Directory downloadsDir = Directory(downloadsDirectoryPath);
        
        if (!await downloadsDir.exists()) {
          final possiblePaths = [
            '/storage/emulated/0/Downloads',
            '/sdcard/Download',
            '/sdcard/Downloads',
          ];
          for (String path in possiblePaths) {
            if (await Directory(path).exists()) {
              downloadsDir = Directory(path);
              break;
            }
          }
        }

        if (await downloadsDir.exists()) {
          final finalPath = '${downloadsDir.path}/$fileName';
          
          // File copy karein
          await localTempFile.copy(finalPath);
          debugPrint("✅ Saved to File Manager (Downloads): $finalPath");
          
          // Agar gallery success nahi hui thi tabhi File Manager ka toast dikhayein
          if (!gallerySuccess && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Saved to Downloads Folder! 📁\nPath: $finalPath'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        } else {
          // Backup fallback: copy media file to App-specific local documents directory
          final appDocDir = await getApplicationDocumentsDirectory();
          final fallbackPath = '${appDocDir.path}/$fileName';
          await localTempFile.copy(fallbackPath);
          debugPrint("⚠️ Saved to Local App Documents: $fallbackPath");
          
          if (!gallerySuccess && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Saved to App Documents 📁\nPath: $fallbackPath'),
                backgroundColor: Colors.blue,
              ),
            );
          }
        }
        
        // Ahem Note: Delete karne se pehle thoda wait karein taake write operations safe ho jayein
        await Future.delayed(const Duration(seconds: 2));
        if (await localTempFile.exists()) {
          await localTempFile.delete();
          debugPrint("🧹 Temp file cleaned up.");
        }
      }
    } catch (e) {
      debugPrint("❌ Core Save Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Download Failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  // Pause socket active download job
  // Ek variable define karein class level par
bool _isActionProcessing = false;

void pauseDownload(String jobId) {
  // Agar pehle se action process ho raha hai, to request block kar do
  if (_isActionProcessing) return;

  setState(() {
    _isActionProcessing = true; 
  });

  // Socket event send karein
  socket.emit('pause-download', {'jobId': jobId});
  print("Emit: pause-download sent for $jobId");

  // Ek chota sa delay de kar flag reset karein (Debounce)
  Future.delayed(Duration(milliseconds: 500), () {
    setState(() {
      _isActionProcessing = false;
    });
  });
}

void resumeDownload(String jobId) {
  if (_isActionProcessing) return;

  setState(() {
    _isActionProcessing = true;
  });

  socket.emit('resume-download', {'jobId': jobId});
  print("Emit: resume-download sent for $jobId");

  Future.delayed(Duration(milliseconds: 500), () {
    setState(() {
      _isActionProcessing = false;
    });
  });
}

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    socket?.disconnect();
    socket?.dispose(); 
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final downloads = appState.activeDownloads;

    return Scaffold(
      backgroundColor: TerraTheme.backgroundCream,
      appBar: AppBar(
        title: const Text("MediaNest Downloader"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          Icon(
            _connected ? Icons.wifi : Icons.wifi_off,
            color: _connected ? TerraTheme.primaryGreen : Colors.red,
          ),
          const SizedBox(width: 15),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Input TextField for URLs
                TextField(
                  controller: _urlController,
                  decoration: InputDecoration(
                    hintText: "Paste Instagram / YouTube / TikTok link",
                    focusedBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: TerraTheme.primaryGreen, width: 2.0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: const BorderSide(color: Colors.grey, width: 1.0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.download, color: TerraTheme.primaryGreen),
                      onPressed: () {
                        final url = _urlController.text.trim();
                        if (url.isNotEmpty) startDownload(url);
                      },
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Download items List view
                Expanded(
                  child: ListView.builder(
                    itemCount: downloads.length,
                    itemBuilder: (context, index) {
                      final task = downloads[index];

                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 1,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Text(
                            task.filename,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: task.progress,
                                  backgroundColor: Colors.grey[200],
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    TerraTheme.primaryGreen,
                                  ),
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "${(task.progress * 100).toInt()}%",
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    task.speed,
                                    style: const TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          // Download card item primary actions
                          trailing: task.isCompleted
                              ? IconButton(
                                  icon: const Icon(Icons.open_in_new, color: TerraTheme.primaryGreen),
                                  onPressed: () {
                                    if (task.filePath != null) {
                                      OpenFile.open(task.filePath!);
                                    }
                                  },
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        task.isPaused ? Icons.play_arrow : Icons.pause,
                                        color: TerraTheme.primaryGreen,
                                      ),
                                      onPressed: () {
                                        if (task.isPaused) {
                                          _resumeDownload(task.id);
                                        } else {
                                          _pauseDownload(task.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // Smart clipboard url detector widget popup layout
          if (_showSmartPopup && _detectedLink != null)
            Positioned(
              top: 20,
              left: 16,
              right: 16,
              child: Material(
                elevation: 8,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: TerraTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.white),
                          const SizedBox(width: 8),
                          const Text(
                            'Smart Link Detected!',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: _dismissSmartPopup,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Platform: $_detectedPlatform',
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _detectedLink!,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _acceptSmartDetection,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: TerraTheme.primaryGreen,
                              ),
                              child: const Text('Download Now'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _dismissSmartPopup,
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Colors.white),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Dismiss'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}