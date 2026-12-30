import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/daylog_motion_widgets.dart';
import '../domain/daylog_module.dart';
import 'modules_screen.dart';

/// Invisible root gate listening for `.dlmod` files opened from Android's
/// file manager, browser downloads, or share intents via MethodChannel.
class ModuleImportGate extends ConsumerStatefulWidget {
  const ModuleImportGate({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<ModuleImportGate> createState() => _ModuleImportGateState();
}

class _ModuleImportGateState extends ConsumerState<ModuleImportGate> {
  static const MethodChannel _channel =
      MethodChannel('com.daylog.daylog/modules');

  bool _showingPreview = false;

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler(_handleNativeCall);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _consumePending();
    });
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    super.dispose();
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onModuleFileOpened') {
      final raw = call.arguments as String?;
      if (raw != null && raw.isNotEmpty) {
        _presentModuleJson(raw);
      }
    }
    return null;
  }

  Future<void> _consumePending() async {
    try {
      final raw = await _channel.invokeMethod<String>(
        'consumePendingModuleJson',
      );
      if (raw != null && raw.isNotEmpty && mounted) {
        _presentModuleJson(raw);
      }
    } on MissingPluginException {
      // Headless / test environment without Android channel.
    } on PlatformException {
      // Ignore gracefully.
    }
  }

  Future<void> _presentModuleJson(String raw) async {
    if (_showingPreview || !mounted) return;
    _showingPreview = true;
    try {
      final parsed = DaylogModuleParser.parseJsonString(raw);
      if (!mounted) return;
      await showModuleInstallPreviewSheet(context, ref, parsed);
    } on DaylogModuleFormatException catch (e) {
      if (mounted) {
        showDaylogFeedback(context, message: e.message, isError: true);
      }
    } finally {
      _showingPreview = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
