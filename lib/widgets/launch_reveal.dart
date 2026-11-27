import 'package:flutter/widgets.dart';

/// Soft fluid entrance transition played once when the root Flutter UI first
/// mounts after the native splash screen hands off.
///
/// The widget tree stays structurally stable once the animation settles at 1.0
/// so [child] is never unmounted or re-initialized mid-startup.
class LaunchReveal extends StatefulWidget {
  const LaunchReveal({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 360),
  });

  final Widget child;
  final Duration duration;

  @override
  State<LaunchReveal> createState() => _LaunchRevealState();
}

class _LaunchRevealState extends State<LaunchReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _opacity = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _scale = Tween<double>(
    begin: 0.968,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}
