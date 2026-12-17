import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme/app_theme.dart';

/// Extracted Widget untuk mengunggah & mempratinjau banyak gambar blueprint
/// dengan garis putus-putus (dashed dropzone), validasi ukuran/jumlah file,
/// dan animasi preview grid (konversi dari image-uploader.tsx ke Flutter/Dart).
class BlueprintImageUploader extends StatefulWidget {
  final List<XFile> files;
  final ValueChanged<List<XFile>> onChanged;
  final int maxFiles;
  final int maxSizeMb;

  const BlueprintImageUploader({
    super.key,
    required this.files,
    required this.onChanged,
    this.maxFiles = 5,
    this.maxSizeMb = 4,
  });

  @override
  State<BlueprintImageUploader> createState() => _BlueprintImageUploaderState();
}

class _BlueprintImageUploaderState extends State<BlueprintImageUploader> {
  final ImagePicker _picker = ImagePicker();
  bool _isHighlighted = false;

  Future<void> _pickImages(ImageSource source) async {
    if (widget.files.length >= widget.maxFiles) {
      _showNotice('Maksimal ${widget.maxFiles} gambar sudah tercapai.');
      return;
    }

    try {
      List<XFile> picked = <XFile>[];
      if (source == ImageSource.gallery) {
        picked = await _picker.pickMultiImage(
          imageQuality: 85,
          limit: widget.maxFiles,
        );
      } else {
        final XFile? photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
        );
        if (photo != null) {
          picked = <XFile>[photo];
        }
      }

      if (picked.isEmpty) return;

      final int maxBytes = widget.maxSizeMb * 1024 * 1024;
      final List<XFile> accepted = <XFile>[];
      int oversizedCount = 0;

      for (final XFile candidate in picked) {
        final bool duplicate =
            widget.files.any((XFile f) => f.name == candidate.name);
        if (duplicate) continue;

        final int byteLength = await candidate.length();
        if (byteLength > maxBytes) {
          oversizedCount++;
          continue;
        }
        accepted.add(candidate);
      }

      if (oversizedCount > 0) {
        _showNotice(
          '$oversizedCount gambar melewati batas ukuran ${widget.maxSizeMb}MB dan dilewati.',
        );
      }

      if (accepted.isEmpty) return;

      final List<XFile> merged = <XFile>[
        ...widget.files,
        ...accepted,
      ].take(widget.maxFiles).toList();

      widget.onChanged(merged);
    } catch (_) {
      _showNotice('Tidak dapat membuka pemilih gambar di perangkat ini.');
    }
  }

  void _showSourceSheet() {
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
                  'Pilih Sumber Gambar',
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
                  title: const Text('Galeri (Pilih Banyak Gambar)'),
                  subtitle: Text(
                    'Maksimal ${widget.maxFiles} gambar, ${widget.maxSizeMb}MB per file',
                    style: const TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickImages(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_camera_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Kamera'),
                  subtitle: const Text(
                    'Ambil foto preview langsung',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickImages(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _removeFile(int index) {
    final List<XFile> updated = List<XFile>.from(widget.files)
      ..removeAt(index);
    widget.onChanged(updated);
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Dropzone Area dengan garis putus-putus (Dashed Rounded Rect)
        GestureDetector(
          onTapDown: (_) => setState(() => _isHighlighted = true),
          onTapUp: (_) => setState(() => _isHighlighted = false),
          onTapCancel: () => setState(() => _isHighlighted = false),
          onTap: _showSourceSheet,
          child: CustomPaint(
            painter: _DashedRoundedRectPainter(
              color: _isHighlighted
                  ? AppColors.primary
                  : const Color(0xFF94A3B8).withValues(alpha: 0.55),
              radius: 14,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                color: _isHighlighted
                    ? AppColors.primary.withValues(alpha: 0.08)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.upload_rounded,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pilih gambar preview blueprint',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'JPG, JPEG, PNG, WEBP. Maks ${widget.maxSizeMb}MB • ${widget.files.length}/${widget.maxFiles} gambar',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Animated Preview Grid
        if (widget.files.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.files.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (BuildContext ctx, int index) {
              final XFile file = widget.files[index];
              return TweenAnimationBuilder<double>(
                key: ValueKey<String>(file.path),
                tween: Tween<double>(begin: 0.8, end: 1.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                builder: (BuildContext _, double scale, Widget? child) {
                  return Opacity(
                    opacity: scale.clamp(0.0, 1.0),
                    child: Transform.scale(scale: scale, child: child),
                  );
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File(file.path),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFE2E8F0),
                          child: const Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => _removeFile(index),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE11D48),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

/// CustomPainter untuk menggambar border putus-putus (dashed) berbentuk rounded rect.
class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path path = Path()..addRRect(rrect);

    const double dashLength = 6.0;
    const double gapLength = 5.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
