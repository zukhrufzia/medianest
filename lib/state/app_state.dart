import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medianest/config/app-config.dart';
import 'package:medianest/screens/device_downloader.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class UserProfile {
  final String name;
  final String email;
  final String avatarUrl;

  UserProfile({
    required this.name,
    required this.email,
    required this.avatarUrl,
  });
}

class DownloadTask {
  final String id;
  final String filename;
  double progress;
  final String size;
  String speed;
  bool isPaused;
  final bool isVideo;

  String? filePath;
  bool get isCompleted => progress >= 1.0;

  DownloadTask({
    required this.id,
    required this.filename,
    required this.progress,
    required this.size,
    this.speed = '0 MB/s',
    this.isPaused = false,
    required this.isVideo,
    this.filePath,
  });
}

class PDFFile {
  final String id;
  final String name;
  final String size;
  final bool isImage;
  final String? path; // Add path field for actual file conversion

  PDFFile({
    required this.id,
    required this.name,
    required this.size,
    required this.isImage,
    this.path,
  });
}
class VaultFile {
  final String id;
  final String name;
  final String size;
  final String date;
  final String type;
  final String? avatarUrl;

  final String? filePath;

  VaultFile({
    required this.id,
    required this.name,
    required this.size,
    required this.date,
    required this.type,
    this.avatarUrl,
    this.filePath,
  });
}
class ChatMessage {
  final String text;
  final bool isBot;
  final bool isProcessing;
  final double progress;

  ChatMessage({
    required this.text,
    required this.isBot,
    this.isProcessing = false,
    this.progress = 0.0,
  });
}

class AppState extends ChangeNotifier {
  IO.Socket? _socket;
  ThemeMode _currentTheme = ThemeMode.light;
  ThemeMode get currentTheme => _currentTheme;
  AppState() {
    initSocket();
  }

  void initSocket() {
    if (_socket != null && _socket!.connected) return;

    // Use environment variable or default to localhost for web, IP for mobile
    const serverUrl = String.fromEnvironment(
      'SERVER_URL',
     defaultValue: AppConfig.baseUrl,
    );

    _socket = IO.io(
      serverUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling']) // Add polling as fallback
          .enableAutoConnect()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(1000)
          .setReconnectionDelayMax(5000)
          .setTimeout(10000)
          .build(),
    );

    _socket!.onConnect((_) {
      print("✅ Socket connected");
    });

    _socket!.onConnectError((data) {
      print("❌ Socket connection error: $data");
    });

    _socket!.onDisconnect((_) {
      print("⚠️ Socket disconnected");
    });

    // 📊 PROGRESS (MATCH BACKEND)
    _socket!.on("download-progress", (data) {
      print("PROGRESS: $data");

      final jobId = data["jobId"].toString();
      final percent = (data["percent"] ?? 0).toDouble() / 100.0;

      updateDownloadProgress(
        jobId,
        percent,
        "${data["percent"]}% downloading",
      );
    });

    // ✅ COMPLETE (FIXED MULTIPLE TIME SAVE BUG)
    _socket!.on("download-complete", (data) {
      final jobId = data["jobId"].toString();
      final String finalFileName = data["fileName"] ?? "";

      // 1. Check if this file name is already inside our Vault to prevent double insertion
      bool isAlreadyInVault = _vaultFiles.any((file) => 
        file.name.trim().toLowerCase() == finalFileName.trim().toLowerCase()
      );

      if (isAlreadyInVault) {
        print("⚠️ Vault Guard: Blocked duplicate socket complete signal for $finalFileName");
        return; 
      }

      final index = _activeDownloads.indexWhere(
        (e) => e.id.toString() == jobId,
      );

      if (index != -1) {
        final task = _activeDownloads[index];

        _activeDownloads[index].progress = 1.0;
        _activeDownloads[index].speed = "Completed";

      final localPath = data["filePath"];

addVaultFile(
  VaultFile(
    id: "vault_$jobId",
    name: finalFileName,
    size: task.size,
    date: "Today",
    type: "video",
    filePath: localPath,
  ),
);

        notifyListeners();
      }
    });

    // ❌ ERROR
    _socket!.on("download-error", (data) {
      print("❌ Download error: ${data["message"]}");
    });
  }
    
  // Firebase FireStore Database Sync
  Future<void> saveDownloadHistory({
    required String jobId,
    required String url,
    required String filePath,
  }) async {
    await FirebaseFirestore.instance.collection("downloads").doc(jobId).set({
      "jobId": jobId,
      "url": url,
      "filePath": filePath,
      "createdAt": DateTime.now(),
      "status": "completed",
    });
  }

  void pauseDownload(String id) {
    final index = _activeDownloads.indexWhere((e) => e.id == id);
    _socket!.emit("pause-download", {"jobId": id});
    if (index != -1) {
      _activeDownloads[index].isPaused = true;
      notifyListeners();
      print("Pause requested for $id");
    }
  }

  void resumeDownload(String id) {
    final index = _activeDownloads.indexWhere((e) => e.id == id);
    _socket!.emit("resume-download", {"jobId": id});
    if (index != -1) {
      _activeDownloads[index].isPaused = false;
      notifyListeners();
      print("Resume requested for $id");
    }
  }

  // 1. Logged in User Profile State (Gmail Linked)
  UserProfile _currentUser = UserProfile(
    name: "Gigi",
    email: "gigi_00@gmail.com",
    avatarUrl:
        "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=",
  );
  UserProfile get currentUser => _currentUser;

  void updateUserProfile(String name, String email) {
    _currentUser = UserProfile(
      name: name,
      email: email,
      avatarUrl: _currentUser.avatarUrl,
    );
    notifyListeners();
  }

  void setUserProfile(UserProfile user) {
    _currentUser = user;
    notifyListeners();
  }

  // 🛠️ SAFE PROGRESS UPDATE (CRASH-FREE FOR REAL SOCKETS)
  void updateDownloadProgress(
    String id,
    double progress,
    String speed, {
    String? filePath,
  }) {
    final index = _activeDownloads.indexWhere(
      (task) => task.id.toString() == id.toString(),
    );

    if (index == -1) {
      print("⚠️ Task not found: $id");
      return;
    }

    _activeDownloads[index].progress = progress;
    _activeDownloads[index].speed = speed;

    if (filePath != null) {
      _activeDownloads[index].filePath = filePath;
    }

    notifyListeners();
  }

  // 2. Active Downloads State (Downloader module)
  final List<DownloadTask> _activeDownloads = [
    DownloadTask(
      id: "dl_1",
      filename: "Tutorial_Unreal_Engine_Lighting.mp4",
      progress: 0.48,
      size: "150.2 MB",
      speed: "2.4 MB/s",
      isVideo: true,
    ),
    DownloadTask(
      id: "dl_2",
      filename: "Abstract_Architecture_Pack_04.zip",
      progress: 0.26,
      size: "45.8 MB",
      speed: "Paused",
      isPaused: true,
      isVideo: false,
    ),
  ];

  List<DownloadTask> get activeDownloads => _activeDownloads;

  void toggleDownloadPause(String id) {
    final index = _activeDownloads.indexWhere((t) => t.id == id);
    if (index == -1) return;

    final task = _activeDownloads[index];
    task.isPaused = !task.isPaused;

    if (task.isPaused) {
      _socket!.emit("pause-download", {"jobId": id});
      task.speed = "Paused";
    } else {
      _socket!.emit("resume-download", {"jobId": id});
      task.speed = "Resuming...";
    }

    notifyListeners();
  }

  void cancelDownload(String id) {
    _activeDownloads.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  void addNewDownload(
    String jobId,
    String filename,
    String size,
    bool isVideo, {
    String? filePath,
    String? url,
  }) {
    if (_activeDownloads.any((t) => t.id == jobId)) return;

    final task = DownloadTask(
      id: jobId,
      filename: filename,
      progress: 0.0,
      size: size,
      isVideo: isVideo,
      filePath: filePath,
    );

    _activeDownloads.insert(0, task);
    notifyListeners();

    final platform = detectPlatform(url ?? "");
    print("🌐 Platform detected: $platform");

    // 🚀 MATCH BACKEND EVENT NAME
    _socket!.emit("start-download", {
      "jobId": jobId,
      "url": url,
    });
  }

  void markCompleted(String jobId, String filePath) {
    final index = _activeDownloads.indexWhere((e) => e.id == jobId);

    if (index != -1) {
      _activeDownloads[index].progress = 1.0;
      _activeDownloads[index].filePath = filePath;
      notifyListeners();
    }
  }

  final DeviceDownloader _deviceDownloader = DeviceDownloader();

  double deviceProgress = 0.0;
  String? savedFilePath;

  Future<void> downloadToPhone(String url, String fileName) async {
    await _deviceDownloader.downloadFile(
      url: url,
      fileName: fileName,
      onProgress: (p) {
        deviceProgress = p;
        notifyListeners();
      },
    );
  }

  String detectPlatform(String url) {
    if (url.contains("youtube.com") || url.contains("youtu.be")) {
      return "youtube";
    } else if (url.contains("instagram.com")) {
      return "instagram";
    } else if (url.contains("tiktok.com")) {
      return "tiktok";
    } else if (url.endsWith(".mp4") || url.endsWith(".zip")) {
      return "direct";
    }
    return "unknown";
  }

  Map<String, dynamic> smartLinkAnalyzer(String url) {
    bool isValid = Uri.tryParse(url)?.hasAbsolutePath ?? false;

    String type = "unknown";
    String qualityHint = "standard";

    if (url.contains("youtube")) {
      type = "video";
      qualityHint = "1080p available";
    } else if (url.contains("instagram")) {
      type = "reels/image";
      qualityHint = "media extraction";
    } else if (url.endsWith(".mp4")) {
      type = "direct video";
    }

    return {
      "valid": isValid,
      "type": type,
      "hint": qualityHint,
    };
  }

  // 3. Vault Files Manager State
  final List<VaultFile> _vaultFiles = [];

  List<VaultFile> get vaultFiles => _vaultFiles;
  final Set<String> _selectedVaultFileIds = {};
  Set<String> get selectedVaultFileIds => _selectedVaultFileIds;

  void toggleVaultFileSelection(String id) {
    if (_selectedVaultFileIds.contains(id)) {
      _selectedVaultFileIds.remove(id);
    } else {
      _selectedVaultFileIds.add(id);
    }
    notifyListeners();
  }

  void clearVaultSelection() {
    _selectedVaultFileIds.clear();
    notifyListeners();
  }

  void deleteSelectedVaultFiles() {
    _vaultFiles.removeWhere((file) => _selectedVaultFileIds.contains(file.id));
    _selectedVaultFileIds.clear();
    notifyListeners();
  }

  void deleteVaultFile(String id) {
    final file = _vaultFiles.firstWhere(
      (f) => f.id == id,
      orElse: () => _vaultFiles.isNotEmpty ? _vaultFiles.first : 
        VaultFile(id: '', name: '', size: '', date: '', type: ''),
    );
    
    _vaultFiles.removeWhere((file) => file.id == id);
    _selectedVaultFileIds.remove(id);
    notifyListeners();
    
    if (file.type == 'video' && file.name.contains('.mp4')) {
      _deleteFromBackend(file.name);
    }
  }

  Future<void> _deleteFromBackend(String filename) async {
    try {
      final dio = Dio();
      await dio.delete('http://192.168.1.102:5000/api/vault-files/$filename');
      print('✅ Deleted from backend: $filename');
    } catch (e) {
      print('❌ Error deleting from backend: $e');
    }
  }

  // 🛠️ ADD VAULT FILE (DEDUPLICATED & PREVENTS MULTIPLE SAVES)
 // 🛠️ ADD VAULT FILE (Saves to Local & Firebase Cloud Vault)
  void addVaultFile(VaultFile file) async {
    // Check if the file name already exists in vault array
    bool duplicateCheck = _vaultFiles.any((vFile) => 
      vFile.name.trim().toLowerCase() == file.name.trim().toLowerCase()
    );

    if (duplicateCheck) {
      print("⚠️ Execution Blocked: '${file.name}' already exists in Vault. Skipping insertion.");
      return; // Do not insert, exit safely
    }

    // 1. Local memory mein add karna (Taaki screen par फौरन dikhe)
    _vaultFiles.insert(0, file);
    notifyListeners();

    // 2. Internet par Firebase Firestore mein permanent save karna
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('vault').add({
          'userId': user.uid,
          'id': file.id,
          'name': file.name,
          'size': file.size,
          'date': file.date,
          'type': file.type,
          'createdAt': Timestamp.now(),
        });
        print("✅ Vault file successfully saved to Firebase Firestore!");
   } else {
        print("⚠️ Firebase User is not logged in, data not saved to cloud.");
      }
    } catch (e) {
      print("❌ Error saving to Firebase Firestore: $e");
    }
  }

  // 🛠️ LOAD VAULT FILES FROM FIREBASE (When user logs in)
  Future<void> loadVaultFilesFromFirebase() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final snapshot = await FirebaseFirestore.instance
            .collection('vault')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .get();

        _vaultFiles.clear();
        
        for (var doc in snapshot.docs) {
          final data = doc.data();
          _vaultFiles.add(VaultFile(
            id: data['id'] ?? doc.id,
            name: data['name'] ?? '',
            size: data['size'] ?? '',
            date: data['date'] ?? '',
            type: data['type'] ?? 'unknown',
          ));
        }
        
        notifyListeners();
        print("✅ Loaded ${_vaultFiles.length} files from Firebase Firestore!");
      }
    } catch (e) {
      print("❌ Error loading vault files from Firebase: $e");
    }
  }

  // 4. PDF Tools Files State
  final List<PDFFile> _selectedPDFFiles = [
    PDFFile(
      id: "pdf_f1",
      name: "marketing_campaign_q4.jpg",
      size: "2.4 MB",
      isImage: true,
    ),
    PDFFile(
      id: "pdf_f2",
      name: "project_proposal_final.docx",
      size: "156 KB",
      isImage: false,
    ),
    PDFFile(
      id: "pdf_f3",
      name: "team_headshot_01.png",
      size: "5.1 MB",
      isImage: true,
    ),
  ];

  List<PDFFile> get selectedPDFFiles => _selectedPDFFiles;
  bool _pdfMergeEnabled = true;
  bool get pdfMergeEnabled => _pdfMergeEnabled;
  bool _pdfOcrEnabled = false;
  bool get pdfOcrEnabled => _pdfOcrEnabled;
  bool _pdfConverting = false;
  bool get pdfConverting => _pdfConverting;

  void setPDFMerge(bool enabled) {
    _pdfMergeEnabled = enabled;
    notifyListeners();
  }

  void setPDFOcr(bool enabled) {
    _pdfOcrEnabled = enabled;
    notifyListeners();
  }

  void removePDFFile(String id) {
    _selectedPDFFiles.removeWhere((f) => f.id == id);
    notifyListeners();
  }

  void addPDFFile(PDFFile file) {
    _selectedPDFFiles.add(file);
    notifyListeners();
  }

  void clearPDFFiles() {
    _selectedPDFFiles.clear();
    notifyListeners();
  }

  Future<void> runPDFConversion(String filename, VoidCallback onFinished) async {
    if (_selectedPDFFiles.isEmpty) return;
    _pdfConverting = true;
    notifyListeners();

    try {
      final pdf = pw.Document();
      
      if (_pdfMergeEnabled) {
        // Merge all files into one PDF
        for (var file in _selectedPDFFiles) {
          if (file.path != null) {
            final imageFile = File(file.path!);
            if (await imageFile.exists()) {
              final imageBytes = await imageFile.readAsBytes();
              final image = pw.MemoryImage(imageBytes);
              
              pdf.addPage(
                pw.Page(
                  build: (pw.Context context) {
                    return pw.Center(
                      child: pw.Image(image, fit: pw.BoxFit.contain),
                    );
                  },
                ),
              );
            }
          }
        }
      } else {
        // Convert each file to separate PDF (first file only for now)
        if (_selectedPDFFiles.isNotEmpty && _selectedPDFFiles.first.path != null) {
          final imageFile = File(_selectedPDFFiles.first.path!);
          if (await imageFile.exists()) {
            final imageBytes = await imageFile.readAsBytes();
            final image = pw.MemoryImage(imageBytes);
            
            pdf.addPage(
              pw.Page(
                build: (pw.Context context) {
                  return pw.Center(
                    child: pw.Image(image, fit: pw.BoxFit.contain),
                  );
                },
              ),
            );
          }
        }
      }

      // Save PDF
      final outputDir = await getTemporaryDirectory();
      final outputFile = File('${outputDir.path}/$filename.pdf');
      await outputFile.writeAsBytes(await pdf.save());

      // Add to vault
      addVaultFile(
        VaultFile(
          id: "vault_${DateTime.now().millisecondsSinceEpoch}",
          name: "$filename.pdf",
          size: (outputFile.lengthSync() / (1024 * 1024)).toStringAsFixed(2) + ' MB',
          date: "Today",
          type: "pdf",
        ),
      );

      _pdfConverting = false;
      notifyListeners();
      onFinished();
    } catch (e) {
      _pdfConverting = false;
      notifyListeners();
      print("PDF Conversion Error: $e");
    }
  }

  // 5. OCR Scanner State
  bool _ocrScanning = false;
  bool get ocrScanning => _ocrScanning;
  String _ocrResultText =
      "The neural engine has analyzed your document. Click \"Scan Now\" to populate this area with processed text, formatting, and tables. Our AI scanner maintains the organic structure of your original documents while providing clean, editable digital output.";
  String get ocrResultText => _ocrResultText;
  bool _isOcrExtracted = false;
  bool get isOcrExtracted => _isOcrExtracted;

  void triggerOCRScan() {
    _ocrScanning = true;
    _isOcrExtracted = false;
    _ocrResultText = "Scanning document...";
    notifyListeners();

    Timer(const Duration(milliseconds: 1800), () {
      _ocrScanning = false;
      _isOcrExtracted = true;
      _ocrResultText =
          "The quick brown fox jumps over the lazy dog. Natural workflow systems require organic design thinking. Rooted warmth is the key to human-centric digital interfaces. Precision scanning active. Formatting maintained.";
      notifyListeners();
    });
  }

  // 6. AI Caption Gen State
  String _captionTone = "Viral";
  String get captionTone => _captionTone;
  bool _captionIncludeHashtags = true;
  bool get captionIncludeHashtags => _captionIncludeHashtags;
  bool _captionGenerating = false;
  bool get captionGenerating => _captionGenerating;
  bool _captionReady = false;
  bool get captionReady => _captionReady;

  void setCaptionTone(String tone) {
    _captionTone = tone;
    notifyListeners();
  }

  void setCaptionHashtags(bool value) {
    _captionIncludeHashtags = value;
    notifyListeners();
  }

  void generateCaptions(VoidCallback onDone) {
    _captionGenerating = true;
    _captionReady = false;
    notifyListeners();

    Timer(const Duration(milliseconds: 2000), () {
      _captionGenerating = false;
      _captionReady = true;
      notifyListeners();
      onDone();
    });
  }

  // 7. NestBot Chat Assistant State
  final List<ChatMessage> _chatHistory = [];

  List<ChatMessage> get chatHistory => _chatHistory;

  void sendUserMessage(String text) async {
    chatHistory.add(ChatMessage(text: text, isBot: false));

    final processingMsg = ChatMessage(
      isBot: true,
      text: "Thinking...",
      isProcessing: true,
      progress: 0.2,
    );

    chatHistory.add(processingMsg);
    notifyListeners();

    await _getAIResponse(processingMsg, text);
  }

  Future<void> _getAIResponse(ChatMessage processingMessage, String userText) async {
    try {
      final dio = Dio();
      final response = await dio.post(
        'http://localhost:5000/api/chat',
        data: {'message': userText},
        options: Options(
          headers: {'Content-Type': 'application/json'},
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200 && response.data['success']) {
        final index = _chatHistory.indexOf(processingMessage);
        if (index != -1) {
          _chatHistory[index] = ChatMessage(
            isBot: true,
            text: response.data['response'],
          );
          notifyListeners();
        }
      } else {
        throw Exception('API returned error');
      }
    } catch (e) {
      // Fallback to local responses if API fails
      final index = _chatHistory.indexOf(processingMessage);
      if (index != -1) {
        _chatHistory[index] = ChatMessage(
          isBot: true,
          text: getBotReply(userText),
        );
        notifyListeners();
      }
    }
  }

  String getBotReply(String message) {
    final text = message.toLowerCase();

    if (text.contains("download") ||
        text.contains("instagram") ||
        text.contains("tiktok") ||
        text.contains("facebook") ||
        text.contains("link")) {
      return """
⬇️ Download Assistant:

I can help you download media easily:

Steps:
1. Copy link from Instagram/TikTok/Facebook
2. Paste it in download section
3. Tap Start Download
4. Choose quality

Your file will appear in Vault after completion.
""";
    }

    if (text.contains("pdf") || text.contains("convert")) {
      return """
📄 PDF Assistant:

You can convert files like this:

1. Open file or image
2. Select "Convert to PDF"
3. Enable merge if needed
4. Tap Generate PDF

You can also compress or merge multiple files.
""";
    }

    if (text.contains("image") ||
        text.contains("enhance") ||
        text.contains("blur")) {
      return """
🖼 Image AI Assistant:

Available features:
• Enhance clarity
• Remove blur
• Improve brightness
• Upscale resolution

Just upload image → select AI Enhance.
""";
    }

    if (text.contains("text") || text.contains("scan") || text.contains("ocr")) {
      return """
📄 OCR Scanner:

I can extract text from images:

1. Upload image
2. Tap Scan Now
3. Get editable text instantly

Supports documents, screenshots, notes.
""";
    }

    if (text.contains("hi") || text.contains("hello")) {
      return """
👋 Hello! I'm NestBot Assistant

I can help you with:
• Downloads
• PDF conversion
• Image enhancement
• Text extraction (OCR)

Just tell me what you need.
""";
    }

    return """
🤖 NestBot Assistant:

I can help you inside the app with:
• Social media downloads
• PDF tools
• Image AI tools
• OCR text extraction

Try asking something specific.
""";
  }

  void logout() {
    _currentUser = UserProfile(
      name: '',
      email: '',
      avatarUrl: '',
    );
    notifyListeners();
  }

  
void changeTheme(bool dekhoKyaDarkModeOnHai) {
  if (dekhoKyaDarkModeOnHai == true) {
    _currentTheme = ThemeMode.dark;
  } else {
    _currentTheme = ThemeMode.light;
  }
  notifyListeners(); // Yeh line poori app ko refresh karke rang badal degi
}
}