import 'package:flutter/material.dart';

/// Placeholder ber shimmer untuk gambar yang belum dimuat.
///
/// Animasi gradient lembut bergerak horizontal, berhenti otomatis
/// setelah widget dilepas dari tree.
class ShimmerPlaceholder extends StatefulWidget {
  const ShimmerPlaceholder({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 16,
  });

  final double? width;
  final double? height;
  final double borderRadius;

  @override
  State<ShimmerPlaceholder> createState() => _ShimmerPlaceholderState();
}

class _ShimmerPlaceholderState extends State<ShimmerPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surfaceContainerLow;
    final highlight = Theme.of(context).colorScheme.surfaceContainerHigh;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (bounds) {
                return LinearGradient(
                  begin: Alignment(-1 + 2 * _controller.value, 0),
                  end: Alignment(2 * _controller.value, 0),
                  colors: [base, highlight, base],
                ).createShader(bounds);
              },
              child: ColoredBox(color: base),
            );
          },
        ),
      ),
    );
  }
}
