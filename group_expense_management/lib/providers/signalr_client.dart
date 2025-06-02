import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/signalr_client.dart';

import '../services/secure_storage_service.dart';

class SignalRService {
  static HubConnection? _hubConnection;
  static bool _isConnected = false;
  final String _tokenKey = "auth_token";

  // Public getter for HubConnection
  HubConnection? get hubConnection => _hubConnection;
  bool get isConnected => _isConnected;

  // Singleton instance of SignalRService
  static SignalRService? _instance;

  SignalRService._(); // Private constructor for singleton pattern

  factory SignalRService() {
    _instance ??= SignalRService._(); // Create instance if not already created
    return _instance!;
  }

  // Initialize SignalR connection
  Future<void> startConnection() async {
    final jwt = await SecureStorageService.getKey(_tokenKey);
    if (jwt == null) {
      print("JWT token not found.");
      return;
    }

    final serverUrl = "http://14.225.254.125:5021/hubs/main";


    try {
      // If there is no existing connection, create a new one
      if (_hubConnection == null) {
        _hubConnection = HubConnectionBuilder()
            .withUrl(
          serverUrl,
          options: HttpConnectionOptions(
            accessTokenFactory: () async => jwt,
          ),
        )
            .withAutomaticReconnect()
            .build();

        // Set up connection state handlers
        _hubConnection!.onclose(({error}) {
          print("Connection closed: $error");
          _isConnected = false;
        });

        _hubConnection!.onreconnecting(({error}) {
          print("Reconnecting: $error");
          _isConnected = false;
        });

        _hubConnection!.onreconnected(({connectionId}) {
          print("Reconnected: $connectionId");
          _isConnected = true;
        });
      }

      if (!_isConnected) {
        print('Connecting to SignalR...');
        await _hubConnection!.start();
        _isConnected = true;
        print("SignalR connection successful.");

      }

    } catch (e) {
      print("Error connecting to SignalR: $e");
    }
  }

  // Close the connection if necessary
  Future<void> stopConnection() async {
    if (_hubConnection != null && _isConnected) {
      await _hubConnection!.stop();
      _isConnected = false;
      print("SignalR connection stopped.");
    }
  }
}
