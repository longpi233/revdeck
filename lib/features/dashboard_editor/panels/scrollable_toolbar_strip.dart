import 'package:flutter/material.dart';

/// Horizontal scroll container that displays subtle edge fades and tappable
/// chevron cues whenever its content overflows the available width.
class ScrollableToolbarStrip extends StatefulWidget {
  const ScrollableToolbarStrip({required this.child, super.key});

  final Widget child;

  @override
  State<ScrollableToolbarStrip> createState() => _ScrollableToolbarStripState();
}

class _ScrollableToolbarStripState extends State<ScrollableToolbarStrip> {
  final ScrollController _controller = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncExtent);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncExtent());
  }

  @override
  void didUpdateWidget(covariant ScrollableToolbarStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncExtent());
  }

  @override
  void dispose() {
    _controller.removeListener(_syncExtent);
    _controller.dispose();
    super.dispose();
  }

  void _syncExtent() {
    if (!mounted || !_controller.hasClients) return;
    final position = _controller.position;
    final left = position.pixels > 2.0;
    final right = position.pixels < position.maxScrollExtent - 2.0;
    if (left != _canScrollLeft || right != _canScrollRight) {
      setState(() {
        _canScrollLeft = left;
        _canScrollRight = right;
      });
    }
  }

  void _nudge(double delta) {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final target = (position.pixels + delta).clamp(
      0.0,
      position.maxScrollExtent,
    );
    _controller.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chevronColor = theme.colorScheme.primary;
    final fadeBase = theme.colorScheme.surfaceContainerHigh;

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _syncExtent();
        return false;
      },
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            child: widget.child,
          ),
          if (_canScrollLeft)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: _EdgeCue(
                alignment: Alignment.centerLeft,
                gradientColors: <Color>[fadeBase, fadeBase.withAlpha(0)],
                icon: Icons.chevron_left,
                color: chevronColor,
                onTap: () => _nudge(-140),
              ),
            ),
          if (_canScrollRight)
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              child: _EdgeCue(
                alignment: Alignment.centerRight,
                gradientColors: <Color>[fadeBase.withAlpha(0), fadeBase],
                icon: Icons.chevron_right,
                color: chevronColor,
                onTap: () => _nudge(140),
              ),
            ),
        ],
      ),
    );
  }
}

class _EdgeCue extends StatelessWidget {
  const _EdgeCue({
    required this.alignment,
    required this.gradientColors,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final Alignment alignment;
  final List<Color> gradientColors;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: alignment,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}
