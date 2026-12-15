import 'package:flutter/material.dart';

/// Calls [onShown] when Discover appears: when its tab is opened, and when the
/// app returns from the background.
class DeckVisibility extends StatefulWidget {
  const DeckVisibility({super.key, required this.onShown, required this.child});

  final VoidCallback onShown;
  final Widget child;

  @override
  State<DeckVisibility> createState() => _DeckVisibilityState();
}

class _DeckVisibilityState extends State<DeckVisibility> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => widget.onShown());
    // After the frame: a provider must not change while the screen is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
