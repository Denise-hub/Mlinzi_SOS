import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HomeHeaderLogo extends StatelessWidget {
  const HomeHeaderLogo({super.key});

  static const _asset = 'assets/brand/mlinzi_header_logo.png';

  @override
  Widget build(BuildContext context) {
    final pageWidth = MediaQuery.sizeOf(context).width;
    final height = pageWidth < 360 ? 34.0 : 40.0;
    return Semantics(
      label: 'Mlinzi SOS',
      image: true,
      child: Image.asset(
        _asset,
        height: height,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => _FallbackMark(size: height),
      ),
    );
  }
}

class MlinziLogo extends StatelessWidget {
  const MlinziLogo({
    super.key,
    this.width = 240,
    this.compact = false,
  });

  final double width;
  final bool compact;

  static const _asset = 'assets/brand/mlinzi_header_logo.png';

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Mlinzi SOS',
      image: true,
      child: Image.asset(
        _asset,
        width: compact ? 176 : width,
        height: compact ? 48 : null,
        fit: BoxFit.contain,
        alignment: compact ? Alignment.centerLeft : Alignment.center,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => _FallbackMark(size: compact ? 36 : 56),
      ),
    );
  }
}

class _FallbackMark extends StatelessWidget {
  const _FallbackMark({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(Icons.shield, color: AppColors.alert, size: size);
  }
}
