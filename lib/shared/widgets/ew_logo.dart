import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Path of the Patel Electronic World logo (shield + car + wordmark).
const String kLogoAsset = 'assets/images/logo.png';

/// The logo image alone, [size] pixels tall.
class EwMark extends StatelessWidget {
  const EwMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kLogoAsset,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
    );
  }
}

/// Brand logo. Stacked: the full logo image. Horizontal (headers, sidebar):
/// a small logo next to a readable "PATEL / ELECTRONIC WORLD" wordmark.
class EwLogo extends StatelessWidget {
  const EwLogo({super.key, this.markSize = 40, this.horizontal = false});

  final double markSize;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    if (!horizontal) return EwMark(size: markSize * 1.9);

    final primary = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EwMark(size: markSize * 1.25),
        SizedBox(width: markSize * 0.28),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'PA'),
                TextSpan(text: 'T', style: TextStyle(color: primary)),
                const TextSpan(text: 'EL'),
              ]),
              style: GoogleFonts.poppins(
                fontSize: markSize * 0.5,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF171923),
                letterSpacing: markSize * 0.04,
              ),
            ),
            Text(
              'ELECTRONIC WORLD',
              style: GoogleFonts.poppins(
                fontSize: markSize * 0.25,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF4A5164),
                letterSpacing: markSize * 0.03,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
