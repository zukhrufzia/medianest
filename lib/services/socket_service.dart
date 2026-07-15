import 'package:medianest/config/app-config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  late IO.Socket socket;

  Function(Map<String, dynamic>)? onProgress;

  void connect(String serverIP) {
    socket = IO.io(
       AppConfig.baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      print("Connected to server");
    });

    socket.on("download-progress", (data) {
      if (onProgress != null) {
        onProgress!(Map<String, dynamic>.from(data));
      }
    });

    socket.onDisconnect((_) {
      print("Disconnected");
    });
  }

  void dispose() {
    socket.dispose();
  }
}