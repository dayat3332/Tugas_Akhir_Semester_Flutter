import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../providers/auth_provider.dart';
import '../services/notification_service.dart';
import '../services/socket_service.dart';
import '../theme/app_theme.dart';

/// Peran pengguna pada fitur Pengumuman Realtime (Modul 15 hal. 19).
enum AnnouncementRole { sender, receiver }

/// Halaman Pengumuman & Notifikasi Realtime via Socket.IO + Local Notification
/// (Modul 15 hal. 15–20), disesuaikan dengan tema CodeNecromancer.
class RealtimeAnnouncementScreen extends StatefulWidget {
  const RealtimeAnnouncementScreen({super.key});

  @override
  State<RealtimeAnnouncementScreen> createState() =>
      _RealtimeAnnouncementScreenState();
}

class _RealtimeAnnouncementScreenState
    extends State<RealtimeAnnouncementScreen> {
  final SocketService _socketService = SocketService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  final List<Map<String, dynamic>> _announcements = [];

  AnnouncementRole _role = AnnouncementRole.sender;
  bool _isConnected = false;
  late String _serverUrl;

  @override
  void initState() {
    super.initState();
    _serverUrl = ApiConfig.socketServerUrl;
    _prefillUserName();
    _connectSocket();
  }

  void _prefillUserName() {
    String defaultName = 'Developer';
    try {
      final authProvider = Provider.of<AuthProvider?>(context, listen: false);
      final user = authProvider?.user ?? FirebaseAuth.instance.currentUser;
      if (user?.displayName != null && user!.displayName!.trim().isNotEmpty) {
        defaultName = user.displayName!.trim();
      } else if (authProvider?.savedEmail != null &&
          authProvider!.savedEmail!.contains('@')) {
        defaultName = authProvider.savedEmail!.split('@').first;
      }
    } catch (_) {}
    _nameController.text = defaultName;
  }

  void _connectSocket() {
    setState(() => _isConnected = _socketService.isConnected);

    _socketService.connect(
      serverUrl: _serverUrl,
      onAnnouncementReceived: (data) async {
        if (!mounted) return;
        setState(() {
          _announcements.insert(0, data);
        });

        final senderName = data['senderName']?.toString() ?? 'Unknown';
        final message = data['message']?.toString() ?? '';

        await NotificationService().showNotification(
          title: 'Pengumuman dari $senderName',
          body: message,
        );
      },
      onHistoryReceived: (history) {
        if (!mounted) return;
        setState(() {
          _announcements
            ..clear()
            ..addAll(history.reversed);
        });
      },
      onConnected: () {
        if (!mounted) return;
        setState(() => _isConnected = true);
      },
      onDisconnected: () {
        if (!mounted) return;
        setState(() => _isConnected = false);
      },
    );
  }

  void _sendAnnouncement() {
    final senderName = _nameController.text.trim().isEmpty
        ? 'Developer'
        : _nameController.text.trim();
    final message = _messageController.text.trim();

    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesan pengumuman tidak boleh kosong'),
        ),
      );
      return;
    }

    _socketService.sendAnnouncement(
      senderName: senderName,
      message: message,
    );

    setState(() {
      _announcements.insert(0, {
        'senderName': senderName,
        'message': message,
        'timestamp': DateTime.now().toIso8601String(),
      });
    });

    _messageController.clear();
  }

  void _showConfigureSocketDialog() {
    final controller = TextEditingController(text: _serverUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Konfigurasi Server Socket.IO',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Isi URL server Node.js Socket.IO (misal http://10.0.2.2:3000 untuk Emulator atau http://<IP-LAN>:3000 untuk HP fisik).',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Socket.IO Server URL',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final nextUrl = controller.text.trim();
              Navigator.pop(ctx);
              if (nextUrl.isNotEmpty) {
                setState(() => _serverUrl = nextUrl);
                _connectSocket();
              }
            },
            child: const Text('Hubungkan'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSender = _role == AnnouncementRole.sender;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pengumuman Realtime',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Mode: ${isSender ? 'Pengirim (Publisher)' : 'Penerima (Buyer)'}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Atur URL Server Socket.IO',
            icon: const Icon(Icons.settings_ethernet_rounded,
                color: AppColors.primary),
            onPressed: _showConfigureSocketDialog,
          ),
          IconButton(
            tooltip: 'Hubungkan Ulang',
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: _socketService.reconnect,
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner Status Koneksi Server Socket.IO (Modul 15 hal. 17)
          Container(
            color: _isConnected ? Colors.green.shade100 : Colors.red.shade100,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            width: double.infinity,
            child: Row(
              children: [
                Icon(
                  _isConnected ? Icons.check_circle : Icons.error,
                  color: _isConnected ? Colors.green : Colors.red,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isConnected
                        ? 'Terhubung ke server ($_serverUrl)'
                        : 'Tidak terhubung ke server ($_serverUrl)',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Pilihan Nama & Mode (Pengirim / Penerima) sesuai Modul 15 hal. 19–20
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Anda',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  RadioGroup<AnnouncementRole>(
                    groupValue: _role,
                    onChanged: (AnnouncementRole? value) {
                      if (value == null) return;
                      setState(() => _role = value);
                    },
                    child: const Row(
                      children: [
                        Expanded(
                          child: RadioListTile<AnnouncementRole>(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Pengirim',
                              style: TextStyle(fontSize: 12.5),
                            ),
                            value: AnnouncementRole.sender,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<AnnouncementRole>(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Penerima',
                              style: TextStyle(fontSize: 12.5),
                            ),
                            value: AnnouncementRole.receiver,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Area Input Pengumuman (khusus mode Pengirim)
          if (isSender)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Kirim Pengumuman Blueprint:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      labelText: 'Tulis pengumuman...',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    minLines: 1,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isConnected ? _sendAnnouncement : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.send),
                      label: const Text('Kirim Pengumuman'),
                    ),
                  ),
                ],
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text(
                'Mode Penerima: Anda akan menerima notifikasi lokal ketika ada pengumuman baru dari perangkat lain.',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          const Divider(height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Riwayat Pengumuman:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),

          // Daftar Riwayat Pengumuman
          Expanded(
            child: _announcements.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada pengumuman.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _announcements.length,
                    itemBuilder: (context, index) {
                      final item = _announcements[index];
                      final senderName = item['senderName']?.toString() ?? '';
                      final message = item['message']?.toString() ?? '';
                      final timestamp = item['timestamp']?.toString() ?? '';
                      return Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.notifications_active_outlined,
                            color: AppColors.primary,
                          ),
                          title: Text(
                            message,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Dari: $senderName\n$timestamp',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
