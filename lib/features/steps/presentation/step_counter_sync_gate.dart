import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/step_counter_service.dart';

/// Invisible root gate that automatically synchronizes hardware-counted daily
/// steps from Android's `StepCounterManager` into Daylog's SQLite journal on
/// launch and every time the app returns to the foreground.
class StepCounterSyncGate extends ConsumerStatefulWidget {
  const StepCounterSyncGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<StepCounterSyncGate> createState() =>
      _StepCounterSyncGateState();
}

class _StepCounterSyncGateState extends ConsumerState<StepCounterSyncGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(stepCounterProvider.notifier).refreshAndSync();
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
      ref.read(stepCounterProvider.notifier).refreshAndSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep the notifier alive for live foreground sensor updates.
    ref.watch(stepCounterProvider);
    return widget.child;
  }
}
