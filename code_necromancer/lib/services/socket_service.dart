import 'dart:developer';
import 'dart:ui';
import 'package:socket_io_client/socket_io_client.dart' as io;

typedef AnnouncementHandler = void Function(Map<String, dynamic> data);
typedef HistoryHandler = void Function(List<Map<String, dynamic>> history);

/// Singleton service untuk mengelola koneksi realtime Socket.IO (Modul 15 hal. 12–15).
class SocketService {
  SocketService._internal();
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  io.Socket? _socket;
  String? _serverUrl;

  AnnouncementHandler? _onAnnouncementReceived;
  HistoryHandler? _onHistoryReceived;
  VoidCallback? _onConnected;
  VoidCallback? _onDisconnected;

  bool get isConnected => _socket?.connected ?? false;
  String? get serverUrl => _serverUrl;

  void connect({
    required String serverUrl,
    required AnnouncementHandler onAnnouncementReceived,
    HistoryHandler? onHistoryReceived,
    VoidCallback? onConnected,
    VoidCallback? onDisconnected,
  }) {
    connectIfNeeded(
      serverUrl: serverUrl,
      onAnnouncementReceived: onAnnouncementReceived,
      onHistoryReceived: onHistoryReceived,
      onConnected: onConnected,
      onDisconnected: onDisconnected,
    );
  }

  /// Global atau session-scope connection (Modul 15 hal. 13).
  void connectIfNeeded({
    required String serverUrl,
    required AnnouncementHandler onAnnouncementReceived,
    HistoryHandler? onHistoryReceived,
    VoidCallback? onConnected,
    VoidCallback? onDisconnected,
  }) {
    final urlChanged = _serverUrl != null && _serverUrl != serverUrl;
    _serverUrl = serverUrl;
    _onAnnouncementReceived = onAnnouncementReceived;
    _onHistoryReceived = onHistoryReceived;
    _onConnected = onConnected;
    _onDisconnected = onDisconnected;

    // Jika socket sudah ada, connected, dan URL sama: cukup panggil onConnected
    if (!urlChanged && _socket != null && _socket!.connected) {
      _onConnected?.call();
      return;
    }

    // Jika socket ada tapi tidak connected atau URL berubah, reset dulu
    if (_socket != null) {
      try {
        _socket!.disconnect();
        _socket!.dispose();
      } catch (_) {}
      _socket = null;
    }

    _socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(100)
          .setReconnectionDelay(1000)
          .build(),
    );

    _bindCoreListeners();
    _bindBusinessListeners();
    _socket!.connect();
  }

  void _bindCoreListeners() {
    final s = _socket;
    if (s == null) return;

    s.off('connect');
    s.off('disconnect');
    s.off('connect_error');
    s.off('error');

    s.onConnect((_) {
      log('Socket connected: ${s.id}');
      _onConnected?.call();
    });

    s.onDisconnect((_) {
      log('Socket disconnected');
      _onDisconnected?.call();
    });

    s.onConnectError((data) {
      log('Connect error: $data');
      _onDisconnected?.call();
    });

    s.onError((data) {
      log('Socket error: $data');
    });
  }

  void _bindBusinessListeners() {
    final s = _socket;
    if (s == null) return;

    s.off('announcement:received');
    s.off('announcement:history');

    s.on('announcement:received', (data) {
      if (data is Map) {
        _onAnnouncementReceived?.call(Map<String, dynamic>.from(data));
      }
    });

    s.on('announcement:history', (data) {
      if (data is List) {
        final parsed = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _onHistoryReceived?.call(parsed);
      }
    });
  }

  void sendAnnouncement({
    required String senderName,
    required String message,
  }) {
    final s = _socket;
    if (s == null || !s.connected) {
      log('sendAnnouncement ignored: socket not connected');
      return;
    }

    final payload = {
      'senderName': senderName,
      'message': message,
      'timestamp': DateTime.now().toIso8601String(),
    };

    s.emit('announcement:send', payload);
  }

  void disconnect() {
    final s = _socket;
    if (s == null) return;
    try {
      s.disconnect();
      s.dispose();
    } catch (e) {
      log('disconnect error: $e');
    } finally {
      _socket = null;
    }
  }

  void reconnect() {
    if (_serverUrl == null || _onAnnouncementReceived == null) return;
    connectIfNeeded(
      serverUrl: _serverUrl!,
      onAnnouncementReceived: _onAnnouncementReceived!,
      onHistoryReceived: _onHistoryReceived,
      onConnected: _onConnected,
      onDisconnected: _onDisconnected,
    );
  }
}
