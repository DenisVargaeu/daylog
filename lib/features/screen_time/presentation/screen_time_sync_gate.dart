import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/screen_time_service.dart';

/// Invisible root gate that automatically syncs Android's local
/// [UsageStatsManager] daily screen time into SQLite on launch and every time
/// the app returns to the foreground (including right after granting Usage
/// Access in Android Settings).
class ScreenTimeSyncGate extends ConsumerStatefulWidget {
  const ScreenTimeSyncGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<ScreenTimeSyncGate> createState() => _ScreenTimeSyncGateState();
}

class _ScreenTimeSyncGateState extends ConsumerState<ScreenTimeSyncGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(screenTimeProvider.notifier).refreshAndSync();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(screenTimeProvider.notifier).refreshAndSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(screenTimeProvider);
    return widget.child;
  }
}
