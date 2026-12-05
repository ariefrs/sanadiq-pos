import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Pil status kecil (sukses/warning/error/netral), untuk tabel & kartu.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.tone});

  /// salah satu: 'success' | 'warning' | 'error' | 'info' | 'neutral'
  final String label;
  final String tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      'success' => (const Color(0xFFDCFCE7), const Color(0xFF15803D)),
      'warning' => (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
      'error' => (AppColors.errorContainer, AppColors.onErrorContainer),
      'info' => (AppColors.surfaceMuted, AppColors.onSurface),
      _ => (AppColors.surfaceMuted, AppColors.onSurfaceVariant),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}