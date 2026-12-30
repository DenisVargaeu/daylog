import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/section_colors.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/unit_converter.dart';
import '../../../../shared/models/user_preferences.dart';
import '../../../../shared/widgets/daylog_motion_widgets.dart';
import '../../../../shared/widgets/expressive_section.dart';
import '../../../journal/data/journal_repository.dart';
import '../../../settings/data/preferences_repository.dart';
import '../../data/weight_goal_reminder_service.dart';
import '../../domain/weight_goal_calculator.dart';

/// Formats an [hour] and [minute] as `HH:mm`.
String formatWeightGoalTime(int hour, int minute) {
  final h = hour.clamp(0, 23).toString().padLeft(2, '0');
  final m = minute.clamp(0, 59).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Calm, neutral Material 3 Expressive card displaying the user's personal
/// Weight / BMI trend projection in Analytics or inline inside Daily Journal.
class WeightGoalProjectionCard extends StatelessWidget {
  const WeightGoalProjectionCard({
    super.key,
    required this.projection,
    required this.prefs,
    this.compact = false,
    this.onConfigure,
  });

  final WeightGoalProjection projection;
  final UserPreferences prefs;
  final bool compact;
  final VoidCallback? onConfigure;

  @override
  Widget build(BuildContext context) {
    if (!projection.isActive) return const SizedBox.shrink();

    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyTone = SectionColors.body(theme.brightness);

    final targetLabel = WeightGoalReminderService.formatTargetLabel(
      projection: projection,
      prefs: prefs,
      l10n: l10n,
    );
    final summaryText = WeightGoalReminderService.buildSummaryMessage(
      projection: projection,
      prefs: prefs,
      l10n: l10n,
    );

    final IconData statusIcon = switch (projection.status) {
      WeightGoalStatus.reached => Icons.check_circle_outline_rounded,
      WeightGoalStatus.onTrack => Icons.trending_flat_rounded,
      WeightGoalStatus.notTrendingTowardGoal => Icons.timeline_rounded,
      WeightGoalStatus.missingHeight => Icons.straighten_rounded,
      WeightGoalStatus.noWeightData ||
      WeightGoalStatus.insufficientData =>
        Icons.insights_outlined,
      WeightGoalStatus.disabled => Icons.flag_outlined,
    };

    return ExpressiveSurface(
      padding: EdgeInsets.all(compact ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressiveIconBadge(
                icon: statusIcon,
                size: compact ? 36 : 40,
                iconSize: compact ? 18 : 20,
                backgroundColor: bodyTone.container,
                foregroundColor: bodyTone.onContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      compact
                          ? l10n.t('weight_goal_journal_title')
                          : l10n.t('weight_goal_card_title'),
                      style: compact
                          ? theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            )
                          : theme.textTheme.titleMedium,
                    ),
                    if (targetLabel.isNotEmpty)
                      Text(
                        l10n.tf('weight_goal_target_chip', {
                          'target': targetLabel,
                        }),
                        style: AppTypography.tabular(
                          theme.textTheme.bodySmall?.copyWith(
                            color: bodyTone.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (onConfigure != null)
                IconButton.filledTonal(
                  onPressed: onConfigure,
                  tooltip: l10n.t('weight_goal_edit_action'),
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    backgroundColor: bodyTone.container,
                    foregroundColor: bodyTone.onContainer,
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              summaryText,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface,
                height: 1.4,
              ),
            ),
          ),
          if (_hasMetricsStrip) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (projection.remainingKg != null &&
                    projection.status != WeightGoalStatus.reached)
                  _GoalMetricPill(
                    icon: Icons.compare_arrows_rounded,
                    label: l10n.tf('weight_goal_remaining_pill', {
                      'delta': _formatSignedWeight(
                        projection.remainingKg!,
                        prefs.weightUnit,
                      ),
                    }),
                  ),
                if (projection.weeklyRateKg != null)
                  _GoalMetricPill(
                    icon: Icons.speed_rounded,
                    label: l10n.tf('weight_goal_pace_pill', {
                      'pace': _formatSignedWeight(
                        projection.weeklyRateKg!,
                        prefs.weightUnit,
                      ),
                    }),
                  ),
                if (projection.estimatedDate != null &&
                    projection.status == WeightGoalStatus.onTrack)
                  _GoalMetricPill(
                    icon: Icons.event_outlined,
                    label: l10n.tf('weight_goal_eta_pill', {
                      'date': DaylogDateUtils.formatShortDate(
                        projection.estimatedDate!,
                        locale: l10n.languageCode,
                      ),
                    }),
                  ),
                if (projection.goalType == WeightGoalType.bmi &&
                    projection.resolvedHeightCm != null)
                  _GoalMetricPill(
                    icon: Icons.straighten_rounded,
                    label: l10n.tf('weight_goal_height_used', {
                      'height': UnitConverter.formatHeight(
                        projection.resolvedHeightCm!,
                        prefs.heightUnit,
                      ),
                    }),
                  ),
              ],
            ),
          ],
          if (!compact) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    prefs.weightGoalNotifyEnabled
                        ? '${l10n.t('weight_goal_disclaimer')} · ${l10n.tf('weight_goal_notify_badge', {
                                'time': formatWeightGoalTime(
                                  prefs.weightGoalNotifyHour,
                                  prefs.weightGoalNotifyMinute,
                                ),
                              })}'
                        : l10n.t('weight_goal_disclaimer'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  bool get _hasMetricsStrip =>
      (projection.remainingKg != null &&
          projection.status != WeightGoalStatus.reached) ||
      projection.weeklyRateKg != null ||
      (projection.estimatedDate != null &&
          projection.status == WeightGoalStatus.onTrack) ||
      (projection.goalType == WeightGoalType.bmi &&
          projection.resolvedHeightCm != null);

  String _formatSignedWeight(double kgDelta, WeightUnit unit) {
    final val = UnitConverter.weightFromKg(kgDelta, unit);
    final sign = val > 0.04 ? '+' : (val < -0.04 ? '' : '±');
    return '$sign${val.toStringAsFixed(1)} ${unit.symbol}';
  }
}

class _GoalMetricPill extends StatelessWidget {
  const _GoalMetricPill({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.tabular(
              theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle prompt card displayed in Analytics when weight entries exist but no
/// personal weight / BMI trend goal has been enabled yet.
class WeightGoalPromptCard extends StatelessWidget {
  const WeightGoalPromptCard({
    super.key,
    required this.onConfigure,
  });

  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final bodyTone = SectionColors.body(theme.brightness);

    return ExpressiveSurface(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ExpressiveIconBadge(
            icon: Icons.flag_outlined,
            backgroundColor: bodyTone.container,
            foregroundColor: bodyTone.onContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('weight_goal_prompt_title'),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.t('weight_goal_prompt_sub'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonal(
            onPressed: onConfigure,
            style: FilledButton.styleFrom(
              backgroundColor: bodyTone.container,
              foregroundColor: bodyTone.onContainer,
            ),
            child: Text(l10n.t('weight_goal_set_action')),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet allowing the user to configure an optional personal weight or
/// adult BMI trend goal and its offline daily summary notification time.
class WeightGoalSheet extends ConsumerStatefulWidget {
  const WeightGoalSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const WeightGoalSheet(),
    );
  }

  @override
  ConsumerState<WeightGoalSheet> createState() => _WeightGoalSheetState();
}

class _WeightGoalSheetState extends ConsumerState<WeightGoalSheet> {
  late bool _enabled;
  late WeightGoalType _goalType;
  late bool _notifyEnabled;
  late int _notifyHour;
  late int _notifyMinute;
  late final TextEditingController _weightController;
  late final TextEditingController _bmiController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userPreferencesProvider);
    _enabled = prefs.weightGoalEnabled;
    _goalType = prefs.weightGoalType;
    _notifyEnabled = prefs.weightGoalNotifyEnabled;
    _notifyHour = prefs.weightGoalNotifyHour;
    _notifyMinute = prefs.weightGoalNotifyMinute;

    final initialWeight = prefs.targetWeightKg;
    _weightController = TextEditingController(
      text: initialWeight != null
          ? UnitConverter.weightFromKg(initialWeight, prefs.weightUnit)
              .toStringAsFixed(1)
          : '',
    );
    _bmiController = TextEditingController(
      text: prefs.targetBmi != null ? prefs.targetBmi!.toStringAsFixed(1) : '',
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    _bmiController.dispose();
    super.dispose();
  }

  Future<void> _pickNotificationTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _notifyHour, minute: _notifyMinute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _notifyHour = picked.hour;
      _notifyMinute = picked.minute;
    });
  }

  Future<void> _toggleNotify(bool value) async {
    if (value) {
      final service = ref.read(weightGoalReminderServiceProvider);
      final granted = await service.requestNotificationPermission();
      if (!mounted) return;
      if (!granted) {
        showDaylogFeedback(
          context,
          message: context.l10n.t('weight_goal_notif_permission_denied'),
          isError: true,
        );
        return;
      }
    }
    setState(() => _notifyEnabled = value);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final prefs = ref.read(userPreferencesProvider);

    double? parsedWeightKg = prefs.targetWeightKg;
    double? parsedBmi = prefs.targetBmi;

    final rawWeightText = _weightController.text.trim().replaceAll(',', '.');
    if (rawWeightText.isNotEmpty) {
      final val = double.tryParse(rawWeightText);
      if (val != null) {
        parsedWeightKg = UnitConverter.weightToKg(val, prefs.weightUnit);
      } else if (_enabled && _goalType == WeightGoalType.weight) {
        setState(() => _validationError = l10n.t('weight_goal_invalid_weight'));
        return;
      }
    } else if (_goalType == WeightGoalType.weight && _enabled) {
      setState(() => _validationError = l10n.t('weight_goal_invalid_weight'));
      return;
    }

    final rawBmiText = _bmiController.text.trim().replaceAll(',', '.');
    if (rawBmiText.isNotEmpty) {
      final val = double.tryParse(rawBmiText);
      if (val != null) {
        parsedBmi = val;
      } else if (_enabled && _goalType == WeightGoalType.bmi) {
        setState(() => _validationError = l10n.t('weight_goal_invalid_bmi'));
        return;
      }
    } else if (_goalType == WeightGoalType.bmi && _enabled) {
      setState(() => _validationError = l10n.t('weight_goal_invalid_bmi'));
      return;
    }

    if (_enabled && _goalType == WeightGoalType.weight) {
      if (parsedWeightKg == null ||
          parsedWeightKg < WeightGoalCalculator.minTargetWeightKg ||
          parsedWeightKg > WeightGoalCalculator.maxTargetWeightKg) {
        setState(() => _validationError = l10n.t('weight_goal_invalid_weight'));
        return;
      }
    }

    if (_enabled && _goalType == WeightGoalType.bmi) {
      if (parsedBmi == null ||
          parsedBmi < WeightGoalCalculator.minTargetBmi ||
          parsedBmi > WeightGoalCalculator.maxTargetBmi) {
        setState(() => _validationError = l10n.t('weight_goal_invalid_bmi'));
        return;
      }
    }

    await ref.read(userPreferencesProvider.notifier).setWeightGoalConfig(
          enabled: _enabled,
          goalType: _goalType,
          targetWeightKg: parsedWeightKg != null &&
                  parsedWeightKg >= WeightGoalCalculator.minTargetWeightKg &&
                  parsedWeightKg <= WeightGoalCalculator.maxTargetWeightKg
              ? double.parse(parsedWeightKg.toStringAsFixed(1))
              : null,
          targetBmi: parsedBmi != null &&
                  parsedBmi >= WeightGoalCalculator.minTargetBmi &&
                  parsedBmi <= WeightGoalCalculator.maxTargetBmi
              ? double.parse(parsedBmi.toStringAsFixed(1))
              : null,
          notifyEnabled: _enabled && _notifyEnabled,
          notifyHour: _notifyHour,
          notifyMinute: _notifyMinute,
        );

    if (!mounted) return;
    Navigator.of(context).pop();
    showDaylogFeedback(
      context,
      message: l10n.t('weight_goal_saved_msg'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final prefs = ref.watch(userPreferencesProvider);
    final latestHeight = ref.watch(latestHeightProvider).valueOrNull;
    final bodyTone = SectionColors.body(theme.brightness);

    double? previewBmiWeightKg;
    if (_goalType == WeightGoalType.bmi && latestHeight != null) {
      final parsed =
          double.tryParse(_bmiController.text.trim().replaceAll(',', '.'));
      if (parsed != null &&
          parsed >= WeightGoalCalculator.minTargetBmi &&
          parsed <= WeightGoalCalculator.maxTargetBmi) {
        final hM = latestHeight.heightCm / 100.0;
        previewBmiWeightKg = parsed * hM * hM;
      }
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExpressiveIconBadge(
                  icon: Icons.flag_rounded,
                  backgroundColor: bodyTone.container,
                  foregroundColor: bodyTone.onContainer,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('weight_goal_sheet_title'),
                        style: theme.textTheme.titleLarge,
                      ),
                      Text(
                        l10n.t('weight_goal_sheet_sub'),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.t('weight_goal_enable_label')),
              subtitle: Text(l10n.t('weight_goal_enable_sub')),
              value: _enabled,
              onChanged: (v) => setState(() {
                _enabled = v;
                _validationError = null;
              }),
            ),
            if (_enabled) ...[
              const SizedBox(height: 8),
              SegmentedButton<WeightGoalType>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: WeightGoalType.weight,
                    icon: const Icon(Icons.monitor_weight_outlined, size: 18),
                    label: Text(l10n.t('weight_goal_mode_weight')),
                  ),
                  ButtonSegment(
                    value: WeightGoalType.bmi,
                    icon: const Icon(Icons.analytics_outlined, size: 18),
                    label: Text(l10n.t('weight_goal_mode_bmi')),
                  ),
                ],
                selected: {_goalType},
                onSelectionChanged: (selection) => setState(() {
                  _goalType = selection.first;
                  _validationError = null;
                }),
              ),
              const SizedBox(height: 14),
              if (_goalType == WeightGoalType.weight)
                TextField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.tf('weight_goal_weight_input_label', {
                      'unit': prefs.weightUnit.symbol,
                    }),
                    hintText:
                        prefs.weightUnit == WeightUnit.kg ? '72.0' : '160',
                    suffixText: prefs.weightUnit.symbol,
                    errorText: _validationError,
                  ),
                  onChanged: (_) {
                    if (_validationError != null) {
                      setState(() => _validationError = null);
                    }
                  },
                )
              else ...[
                TextField(
                  controller: _bmiController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: l10n.t('weight_goal_bmi_input_label'),
                    hintText: '22.5',
                    helperText: previewBmiWeightKg != null
                        ? l10n.tf('weight_goal_bmi_preview', {
                            'weight': UnitConverter.formatWeight(
                              previewBmiWeightKg,
                              prefs.weightUnit,
                            ),
                            'height': UnitConverter.formatHeight(
                              latestHeight!.heightCm,
                              prefs.heightUnit,
                            ),
                          })
                        : l10n.t('weight_goal_bmi_range_hint'),
                    errorText: _validationError,
                  ),
                  onChanged: (_) => setState(() => _validationError = null),
                ),
              ],
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: ExpressiveIconBadge(
                  icon: Icons.notifications_active_outlined,
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                ),
                title: Text(l10n.t('weight_goal_notify_title')),
                subtitle: Text(l10n.t('weight_goal_notify_sub')),
                value: _notifyEnabled,
                onChanged: _toggleNotify,
              ),
              if (_notifyEnabled) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: _pickNotificationTime,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest
                          .withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.t('weight_goal_notify_time_label'),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          formatWeightGoalTime(_notifyHour, _notifyMinute),
                          style: AppTypography.tabular(
                            theme.textTheme.titleMedium?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final preset in const [(8, 0), (20, 0), (21, 0)])
                      ChoiceChip(
                        label: Text(formatWeightGoalTime(preset.$1, preset.$2)),
                        selected: _notifyHour == preset.$1 &&
                            _notifyMinute == preset.$2,
                        showCheckmark: false,
                        onSelected: (_) => setState(() {
                          _notifyHour = preset.$1;
                          _notifyMinute = preset.$2;
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.t('weight_goal_disclaimer'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _save,
              child: Text(l10n.t('common_save')),
            ),
          ],
        ),
      ),
    );
  }
}
