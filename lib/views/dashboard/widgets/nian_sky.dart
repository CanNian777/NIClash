import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

class NianSky extends StatefulWidget {
  const NianSky({
    super.key,
    required this.active,
    required this.wide,
    required this.builder,
  });

  final bool active;
  final bool wide;
  final Widget Function(Animation<double> motion) builder;

  @override
  State<NianSky> createState() => _NianSkyState();
}

class _NianSkyState extends State<NianSky> with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  late final _listener = ImageStreamListener(_receive);
  ImageStream? _stream;
  ImageInfo? _atlas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
    _sync();
  }

  @override
  void didUpdateWidget(NianSky oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wide != widget.wide) _resolve();
    if (oldWidget.active != widget.active) _sync();
  }

  void _resolve() {
    final light = context.colorScheme.brightness == Brightness.light;
    final kind = widget.wide ? 'wide' : 'mobile';
    final variant = light ? 'day' : 'night';
    final stream = AssetImage(
      'assets/images/nian/$kind-$variant.webp',
    ).resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _atlas?.dispose();
    _atlas = null;
    _stream = stream..addListener(_listener);
  }

  void _receive(ImageInfo frame, bool synchronous) {
    _atlas?.dispose();
    _atlas = frame;
    if (!synchronous) setState(() {});
  }

  void _sync() {
    final visible =
        TickerMode.valuesOf(context).enabled &&
        PageActivityScope.isActiveOf(context) &&
        (ModalRoute.isCurrentOf(context) ?? true);
    if (widget.active && visible && !context.disableAnimations) {
      if (!_motion.isAnimating) _motion.repeat();
    } else {
      _motion.stop();
      if (!widget.active || context.disableAnimations) _motion.reset();
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _atlas?.dispose();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.colorScheme.brightness == Brightness.dark;
    final backdrop = dark ? const Color(0xFF0D1B3C) : const Color(0xFFE1F3FF);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_atlas case final frame?)
          RepaintBoundary(
            child: CustomPaint(
              painter: _ScenePainter(frame.image, widget.wide, _motion),
            ),
          ),
        IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  backdrop.withValues(alpha: 0.74),
                  backdrop.withValues(alpha: 0.40),
                  backdrop.withValues(alpha: 0),
                ],
                stops: const [0, 0.29, 0.58],
              ),
            ),
          ),
        ),
        widget.builder(_motion),
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.atlas, this.wide, this.motion) : super(repaint: motion);

  final ui.Image atlas;
  final bool wide;
  final Animation<double> motion;
  final Paint _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    final width = wide ? 2128.0 : 1536.0;
    final height = wide ? 739.0 : 1024.0;
    final sx = atlas.width / width;
    final sy = atlas.height / (2 * height);
    final t = motion.value * math.pi * 2;
    final bob = math.sin(t * 3);
    final lift = math.sin(t * 2);

    // The sky occupies the top half. The lower half packs the actor,
    // blink frame, and (on mobile) the hinged legs and paper plane.
    void draw(Rect dst, {Offset? source}) {
      final origin = source ?? dst.topLeft;
      canvas.drawImageRect(
        atlas,
        Rect.fromLTWH(
          origin.dx * sx,
          (height + origin.dy) * sy,
          dst.width * sx,
          dst.height * sy,
        ),
        dst,
        _paint,
      );
    }

    void turn(Offset pivot, double angle) {
      canvas
        ..translate(pivot.dx, pivot.dy)
        ..rotate(angle)
        ..translate(-pivot.dx, -pivot.dy);
    }

    final sky = Rect.fromLTWH(
      0,
      0,
      atlas.width.toDouble(),
      atlas.height / 2 - 1,
    );
    final skyScale =
        math.max(size.width / sky.width, size.height / sky.height) * 1.025;
    final skyWidth = sky.width * skyScale;
    final skyHeight = sky.height * skyScale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawImageRect(
      atlas,
      sky,
      Rect.fromLTWH(
        (size.width - skyWidth) * .5 + .009 * size.width * math.sin(t),
        (size.height - skyHeight) * (wide ? .1 : .5),
        skyWidth,
        skyHeight,
      ),
      _paint,
    );
    final scale = math.min(
      size.height * .96 / height,
      size.width * (wide ? 1.03 : 1.05) / width,
    );
    canvas
      ..translate(
        (size.width - width * scale) * (wide ? .75 : .70),
        (size.height - height * scale) * .5,
      )
      ..scale(scale);
    if (!wide) {
      canvas.save();
      canvas.translate(-34 * lift, -22 * math.sin(t * 4));
      turn(const Offset(730, 272), .09 * math.sin(t * 4));
      draw(
        const Rect.fromLTWH(648, 212, 164, 120),
        source: const Offset(12, 438),
      );
      canvas.restore();
    }
    canvas.translate(wide ? -16 * lift : -4 * lift, (wide ? -15 : -13) * bob);
    turn(
      wide ? const Offset(1660, 414) : const Offset(1100, 605),
      (wide ? .021 : .009) * math.sin(t * 3),
    );
    draw(Rect.fromLTRB(wide ? 1040 : 568, 0, width, height));
    if (!wide) {
      canvas.save();
      turn(const Offset(932, 643), .082 * math.sin(t * 6));
      draw(const Rect.fromLTWH(728, 596, 252, 412), source: const Offset(8, 8));
      canvas.restore();
      canvas.save();
      turn(const Offset(1015, 655), .069 * math.sin(t * 6 - .65));
      draw(
        const Rect.fromLTWH(896, 610, 248, 412),
        source: const Offset(284, 8),
      );
      canvas.restore();
    }
    final seconds = motion.value * 12;
    if ((seconds - 2.2).abs() < .085 ||
        (seconds - 6.65).abs() < .08 ||
        (seconds - 10.3).abs() < .09) {
      draw(
        wide
            ? const Rect.fromLTWH(1550, 184, 210, 120)
            : const Rect.fromLTWH(998, 236, 268, 158),
        source: wide ? const Offset(12, 12) : const Offset(12, 620),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.atlas != atlas || old.wide != wide;
}

class NianPowerGlow extends CustomPainter {
  NianPowerGlow(this.motion, this.color) : super(repaint: motion);

  final Animation<double> motion;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pulse = .5 - .5 * math.cos(motion.value * 8 * math.pi);
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color.withValues(alpha: .16 + .33 * pulse);
    canvas.drawCircle(center, radius + 3 + 4 * pulse, ring);
    ring
      ..strokeWidth = 4 + 4 * pulse
      ..color = color.withValues(alpha: .09 + .1 * pulse);
    canvas.drawCircle(center, radius + 2 + 2 * pulse, ring);
  }

  @override
  bool shouldRepaint(NianPowerGlow old) =>
      old.color != color || old.motion != motion;
}
