import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/goal.dart';
import '../../providers/app_provider.dart';
import '../common/app_bottom_sheet.dart';
import '../common/confirm_dialog.dart';
import '../common/primary_button.dart';
import '../common/segmented_tabs.dart';

/// Create a goal (pass no [goal]) or edit / delete an existing one.
Future<void> showGoalEditorSheet(BuildContext context, {Goal? goal}) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: _GoalEditor(goal: goal),
    ),
  );
}

class _GoalEditor extends StatefulWidget {
  final Goal? goal;
  const _GoalEditor({this.goal});

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late GoalType _type;
  late GoalPeriod _period;
  late double _target;

  bool get _isNew => widget.goal == null;

  @override
  void initState() {
    super.initState();
    final g = widget.goal;
    if (g != null) {
      _type = g.type;
      _period = g.period;
      _target = g.target;
    } else {
      final provider = context.read<AppProvider>();
      // Default to the first type/period combination that isn't used yet.
      final free = [
        for (final p in GoalPeriod.values)
          for (final t in GoalType.values)
            if (!provider.hasGoal(t, p)) (t, p)
      ];
      final (type, period) =
          free.isNotEmpty ? free.first : (GoalType.distance, GoalPeriod.weekly);
      _type = type;
      _period = period;
      _target = _type.defaultTarget(_period);
    }
  }

  void _select(GoalType type, GoalPeriod period) => setState(() {
        _type = type;
        _period = period;
        final r = type.sliderRange(period);
        _target = type.defaultTarget(period).clamp(r.min, r.max);
      });

  String _targetText(AppProvider p) => switch (_type) {
        GoalType.distance => p.formatDistance(_target, decimals: 0),
        GoalType.rides => '${_target.round()} sessions',
        GoalType.activeTime =>
          Goal(id: '', type: _type, period: _period, target: _target)
              .targetFormatted,
      };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final range = _type.sliderRange(_period);
    final exists = provider.hasGoal(_type, _period);
    final replacing = _isNew && exists;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SheetHeader(
          title:
              _isNew ? 'New goal' : 'Edit ${widget.goal!.label.toLowerCase()}',
          subtitle: _isNew ? 'Pick what to track and set a target.' : null,
        ),
        if (_isNew) ...[
          SegmentedTabs(
            tabs: GoalPeriod.values.map((p) => p.label).toList(),
            selected: _period.label,
            onChanged: (l) => _select(
                _type, GoalPeriod.values.firstWhere((p) => p.label == l)),
          ),
          const SizedBox(height: 12),
          SegmentedTabs(
            tabs: GoalType.values.map((t) => t.label).toList(),
            selected: _type.label,
            onChanged: (l) => _select(
                GoalType.values.firstWhere((t) => t.label == l), _period),
          ),
          const SizedBox(height: 20),
        ],
        Text(
          'Target: ${_targetText(provider)}',
          style: const TextStyle(
            color: AppColors.accent,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Slider(
          value: _target.clamp(range.min, range.max),
          min: range.min,
          max: range.max,
          divisions: range.divisions,
          activeColor: AppColors.accent,
          inactiveColor: AppColors.chartTrack,
          onChanged: (v) => setState(() => _target = v),
        ),
        if (replacing)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'You already have this goal. Saving will update its target.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: _isNew && !exists ? 'Create goal' : 'Save goal',
          onPressed: () {
            provider.saveGoal(_type, _period, _target);
            Navigator.pop(context);
          },
        ),
        if (!_isNew) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () async {
                final ok = await showConfirmDialog(
                  context,
                  title: 'Delete goal?',
                  message: 'Remove "${widget.goal!.label}"?',
                );
                if (!ok || !context.mounted) return;
                provider.deleteGoal(widget.goal!.id);
                Navigator.pop(context);
              },
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.intensityHigh),
              label: const Text('Delete goal',
                  style: TextStyle(color: AppColors.intensityHigh)),
            ),
          ),
        ],
      ],
    );
  }
}
