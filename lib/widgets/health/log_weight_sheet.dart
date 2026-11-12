import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../core/formatters.dart';
import '../../providers/app_provider.dart';
import '../common/app_bottom_sheet.dart';
import '../common/number_field.dart';
import '../common/primary_button.dart';

/// Log a weigh-in (today by default, or a past date).
Future<void> showLogWeightSheet(BuildContext context) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: const _LogWeight(),
    ),
  );
}

class _LogWeight extends StatefulWidget {
  const _LogWeight();

  @override
  State<_LogWeight> createState() => _LogWeightState();
}

class _LogWeightState extends State<_LogWeight> {
  final _form = GlobalKey<FormState>();
  final _weight = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    final last = p.latestWeight;
    if (last != null) _weight.text = NumberField.format(p.weightValue(last.kg));
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
              primary: AppColors.accent, surface: AppColors.cardSurface),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final minV = p.weightValue(20), maxV = p.weightValue(400);
    final isToday = DateUtils.isSameDay(_date, DateTime.now());

    return Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SheetHeader(title: 'Log weight'),
          NumberField(
            label: 'Weight',
            unit: p.weightUnit,
            controller: _weight,
            autofocus: true,
            validator: (v) {
              final n = NumberField.parse(v ?? '');
              if (n == null) return 'Enter your weight';
              if (n < minV || n > maxV) return 'Enter a realistic weight';
              return null;
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 16, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Text(isToday ? 'Today' : Formatters.date(_date),
                      style: AppTextStyles.bodyPrimary),
                  const Spacer(),
                  const Text('Change date', style: AppTextStyles.link),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Save',
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              p.logWeight(p.weightToKg(NumberField.parse(_weight.text)!),
                  at: _date);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}
