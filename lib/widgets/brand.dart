import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HomeHeaderLogo extends StatelessWidget {
  const HomeHeaderLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const MlinziLogo(height: 40, alignment: Alignment.centerLeft);
  }
}

/// Mlinzi SOS wordmark. The artwork is white "Mlinzi" with a red "SOS"; on a
/// light background the white is turned into brand navy and the red is kept.
class MlinziLogo extends StatelessWidget {
  const MlinziLogo({
    super.key,
    this.height = 48,
    this.alignment = Alignment.center,
  });

  final double height;
  final Alignment alignment;

  static const _asset = 'assets/brand/mlinzi_header_logo.png';

  /// Subtracts a share of the green channel from each channel. White (green
  /// high) becomes navy #12244F; red (green near zero) stays red.
  static const _onLight = ColorFilter.matrix(<double>[
    1, -0.93, 0, 0, 0, //
    0, 0.14, 0, 0, 0, //
    0, -0.69, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      _asset,
      height: height,
      fit: BoxFit.contain,
      alignment: alignment,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => _FallbackMark(size: height),
    );
    return Semantics(
      label: 'Mlinzi SOS',
      image: true,
      child: context.palette.isDark ? image : ColorFiltered(colorFilter: _onLight, child: image),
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
