import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../models/body_metrics.dart';
import '../../providers/app_provider.dart';
import '../common/app_bottom_sheet.dart';
import '../common/confirm_dialog.dart';
import '../common/number_field.dart';
import '../common/primary_button.dart';

/// Set, edit, restart or remove the weight goal.
Future<void> showWeightGoalSheet(BuildContext context) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: const _WeightGoalEditor(),
    ),
  );
}

class _WeightGoalEditor extends StatefulWidget {
  const _WeightGoalEditor();

  @override
  State<_WeightGoalEditor> createState() => _WeightGoalEditorState();
}

class _WeightGoalEditorState extends State<_WeightGoalEditor> {
  final _form = GlobalKey<FormState>();
  final _target = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    final g = p.weightGoal;
    if (g != null) _target.text = NumberField.format(p.weightValue(g.targetKg));
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final goal = p.weightGoal;
    final current = p.latestWeight;
    final height = p.heightCm;
    final achieved =
        goal != null && current != null && goal.isAchieved(current.kg);

    void save({bool restart = false}) {
      if (!_form.currentState!.validate()) return;
      p.setWeightGoal(p.weightToKg(NumberField.parse(_target.text)!),
          restart: restart);
      Navigator.pop(context);
    }

    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetHeader(
            title: goal == null ? 'Set a weight goal' : 'Edit weight goal',
            subtitle: current == null
                ? null
                : 'Current weight: ${p.formatWeight(current.kg)}',
          ),
          NumberField(
            label: 'Target weight',
            unit: p.weightUnit,
            controller: _target,
            autofocus: goal == null,
            validator: (v) {
              final n = NumberField.parse(v ?? '');
              if (n == null) return 'Enter a target weight';
              final kg = p.weightToKg(n);
              if (kg < 30 || kg > 300) return 'Enter a realistic target';
              if (goal == null &&
                  current != null &&
                  (kg - current.kg).abs() < 0.5) {
                return 'Target is the same as your current weight';
              }
              return null;
            },
          ),
          if (height != null) ...[
            const SizedBox(height: 8),
            Builder(builder: (_) {
              final r = Bmi.healthyWeightRange(height);
              return Text(
                'Healthy range for your height: '
                '${p.formatWeight(r.min, decimals: 0)} – ${p.formatWeight(r.max, decimals: 0)}',
                style: AppTextStyles.caption,
              );
            }),
          ],
          if (goal != null) ...[
            const SizedBox(height: 8),
            Text(
              'Started at ${p.formatWeight(goal.startKg)}. '
              '${achieved ? 'Goal reached — start a new one from your current weight.' : ''}',
              style: AppTextStyles.caption,
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: goal == null ? 'Set goal' : 'Save',
            onPressed: () => save(),
          ),
          if (goal != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => save(restart: true),
                    child: const Text('Restart from today'),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final ok = await showConfirmDialog(context,
                          title: 'Remove weight goal?',
                          message: 'Your weight history is kept.',
                          confirmLabel: 'Remove');
                      if (!ok || !context.mounted) return;
                      p.clearWeightGoal();
                      Navigator.pop(context);
                    },
                    child: const Text('Remove goal',
                        style: TextStyle(color: AppColors.intensityHigh)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
