import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';

/// Extracted Widget untuk upload & preview foto profil berbentuk lingkaran
/// dengan animated circular progress ring, tombol Upload/Change photo & Remove,
/// serta validasi ukuran file (konversi dari avatar-upload.tsx ke Flutter/Dart).
class AvatarUploadWidget extends StatefulWidget {
  final String? avatarPath;
  final ValueChanged<String?> onChanged;
  final int maxSizeMb;

  const AvatarUploadWidget({
    super.key,
    required this.avatarPath,
    required this.onChanged,
    this.maxSizeMb = 10,
  });

  @override
  State<AvatarUploadWidget> createState() => _AvatarUploadWidgetState();
}

class _AvatarUploadWidgetState extends State<AvatarUploadWidget>
    with SingleTickerProviderStateMixin {
  final ImagePicker _picker = ImagePicker();
  late final AnimationController _progressController;
  bool _isUploading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar(ImageSource source) async {
    setState(() => _errorMessage = null);
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 90,
      );
      if (picked == null) return;

      final int maxBytes = widget.maxSizeMb * 1024 * 1024;
      final int byteLength = await picked.length();
      if (byteLength > maxBytes) {
        setState(() {
          _errorMessage = 'Ukuran file melebihi ${widget.maxSizeMb}MB.';
        });
        return;
      }

      setState(() => _isUploading = true);
      await _progressController.forward(from: 0.0);
      if (!mounted) return;
      setState(() => _isUploading = false);
      widget.onChanged(picked.path);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _errorMessage = 'Gagal membuka pemilih gambar.';
      });
    }
  }

  void _showSourcePicker() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Text(
                  'Pilih Foto Profil',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Pilih dari Galeri'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickAvatar(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Ambil Foto dengan Kamera'),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickAvatar(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _removeAvatar() {
    setState(() => _errorMessage = null);
    widget.onChanged(null);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasPhoto =
        widget.avatarPath != null && widget.avatarPath!.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        // Avatar circular preview (size 80x80) + animated progress ring
        GestureDetector(
          onTap: _showSourcePicker,
          child: SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ClipOval(
                    child: Container(
                      width: 72,
                      height: 72,
                      color: const Color(0xFFF1F5F9),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          if (hasPhoto)
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              child: Image.file(
                                File(widget.avatarPath!),
                                key: ValueKey<String>(widget.avatarPath!),
                                fit: BoxFit.cover,
                                width: 72,
                                height: 72,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.person_outline_rounded,
                                  size: 32,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            )
                          else
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 32,
                              color: Color(0xFF64748B),
                            ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              height: 22,
                              color: Colors.black.withValues(alpha: 0.42),
                              child: const Center(
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Circular SVG-like Progress Ring saat upload
                if (_isUploading)
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _progressController,
                      builder: (_, __) => CustomPaint(
                        painter: _AvatarProgressRingPainter(
                          progress: _progressController.value,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),

        // Tombol Upload/Change photo, Remove, & Hint
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _isUploading ? null : _showSourcePicker,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, size: 15),
                    label: Text(
                      hasPhoto ? 'Change photo' : 'Upload photo',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (hasPhoto)
                    TextButton(
                      onPressed: _isUploading ? null : _removeAvatar,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFE11D48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'Remove',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (_errorMessage != null)
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 13,
                      color: Color(0xFFE11D48),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFE11D48),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                )
              else
                const Text(
                  'JPG, PNG atau WebP. Rasio kotak 1:1.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvatarProgressRingPainter extends CustomPainter {
  final double progress;

  const _AvatarProgressRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = (size.width / 2) - 2.0;

    final Paint trackPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    canvas.drawCircle(center, radius, trackPaint);

    final Paint arcPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AvatarProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
