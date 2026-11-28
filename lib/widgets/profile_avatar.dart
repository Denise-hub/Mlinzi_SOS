import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Round avatar with a red-to-navy ring. Shows initials without a photo.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.bytes,
    this.size = 56,
    this.onTap,
  });

  final String name;
  final Uint8List? bytes;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final photo = bytes;
    final ring = (size * 0.05).clamp(2.0, 4.0);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(ring),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF0516B), Color(0xFF7A1536), Color(0xFF2B3B7A)],
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Fixed deep navy in both themes so white initials always read clearly.
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A3F86), Color(0xFF13234F)],
            ),
            border: Border.all(color: p.bgTop, width: ring * 0.7),
            image: photo == null
                ? null
                : DecorationImage(image: MemoryImage(photo), fit: BoxFit.cover),
          ),
          alignment: Alignment.center,
          child: photo == null
              ? Text(
                  _initials(name),
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.32,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  String _initials(String value) {
    final parts = value.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).take(2);
    final letters = parts.map((part) => part[0]).join();
    return letters.isEmpty ? 'M' : letters.toUpperCase();
  }
}
