import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The italic gradient "EW" brand mark.
class EwMark extends StatelessWidget {
  const EwMark({super.key, this.size = 40, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final primary = color ?? Theme.of(context).colorScheme.primary;
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(primary, Colors.white, 0.15)!, Color.lerp(primary, Colors.black, 0.25)!],
      ).createShader(rect),
      child: Text(
        'EW',
        style: GoogleFonts.poppins(
          fontSize: size,
          height: 1,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          letterSpacing: -size * 0.06,
        ),
      ),
    );
  }
}

/// Mark + "ELECTRONIC WORLD" wordmark, stacked or side by side.
class EwLogo extends StatelessWidget {
  const EwLogo({super.key, this.markSize = 40, this.horizontal = false});

  final double markSize;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final wordSize = horizontal ? markSize * 0.3 : markSize * 0.34;
    final words = Column(
      crossAxisAlignment: horizontal ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'ELECTRONIC',
          style: GoogleFonts.poppins(
            fontSize: wordSize,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF171923),
            letterSpacing: 0.2,
          ),
        ),
        Text(
          'WORLD',
          style: GoogleFonts.poppins(
            fontSize: wordSize,
            height: 1.1,
            fontWeight: FontWeight.w800,
            color: primary,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
    if (horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [EwMark(size: markSize), SizedBox(width: markSize * 0.2), words],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [EwMark(size: markSize), SizedBox(height: markSize * 0.12), words],
    );
  }
}
