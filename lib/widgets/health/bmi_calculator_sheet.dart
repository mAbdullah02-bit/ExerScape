import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../core/app_text_styles.dart';
import '../../models/body_metrics.dart';
import '../../providers/app_provider.dart';
import '../common/app_bottom_sheet.dart';
import '../common/number_field.dart';
import '../common/pill_label.dart';
import '../common/primary_button.dart';
import 'bmi_scale_bar.dart';

/// BMI calculator: height + weight in → live BMI, category and healthy
/// weight range out. "Save" stores the height and logs the weight.
Future<void> showBmiCalculatorSheet(BuildContext context) {
  final provider = context.read<AppProvider>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => ChangeNotifierProvider.value(
      value: provider,
      child: const _BmiCalculator(),
    ),
  );
}

class _BmiCalculator extends StatefulWidget {
  const _BmiCalculator();

  @override
  State<_BmiCalculator> createState() => _BmiCalculatorState();
}

class _BmiCalculatorState extends State<_BmiCalculator> {
  final _cm = TextEditingController();
  final _ft = TextEditingController();
  final _in = TextEditingController();
  final _weight = TextEditingController();
  late final bool _imperial;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    _imperial = p.usesImperialUnits;
    final h = p.heightCm;
    if (h != null) {
      _cm.text = NumberField.format(h, decimals: 0);
      final fi = BodyUnits.cmToFeetInches(h);
      _ft.text = '${fi.feet}';
      _in.text = NumberField.format(fi.inches, decimals: 0);
    }
    final w = p.latestWeight;
    if (w != null) _weight.text = NumberField.format(p.weightValue(w.kg));
  }

  @override
  void dispose() {
    for (final c in [_cm, _ft, _in, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _heightCm {
    if (!_imperial) return NumberField.parse(_cm.text);
    final ft = NumberField.parse(_ft.text);
    if (ft == null) return null;
    return BodyUnits.feetInchesToCm(
        ft.toInt(), NumberField.parse(_in.text) ?? 0);
  }

  double? _weightKg(AppProvider p) {
    final v = NumberField.parse(_weight.text);
    return v == null ? null : p.weightToKg(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final heightCm = _heightCm;
    final weightKg = _weightKg(p);
    final bmi = Bmi.calculate(weightKg: weightKg, heightCm: heightCm);
    void refresh(String _) => setState(() {});

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SheetHeader(
          title: 'BMI calculator',
          subtitle: 'Body Mass Index = weight (kg) / height (m)²',
        ),
        if (_imperial)
          Row(children: [
            Expanded(
                child: NumberField(
                    label: 'Height',
                    unit: 'ft',
                    controller: _ft,
                    decimal: false,
                    onChanged: refresh)),
            const SizedBox(width: 12),
            Expanded(
                child: NumberField(
                    label: '',
                    unit: 'in',
                    controller: _in,
                    onChanged: refresh)),
          ])
        else
          NumberField(
              label: 'Height',
              unit: 'cm',
              controller: _cm,
              hint: '175',
              onChanged: refresh),
        const SizedBox(height: 16),
        NumberField(
            label: 'Weight',
            unit: p.weightUnit,
            controller: _weight,
            hint: _imperial ? '165' : '75',
            onChanged: refresh),
        const SizedBox(height: 24),
        _Result(bmi: bmi, heightCm: heightCm),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Save to profile',
          icon: Icons.check_rounded,
          onPressed: bmi == null
              ? null
              : () {
                  p.saveBodyMetrics(heightCm: heightCm!, weightKg: weightKg!);
                  Navigator.pop(context);
                },
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  final Bmi? bmi;
  final double? heightCm;
  const _Result({required this.bmi, required this.heightCm});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AppProvider>();
    final b = bmi;
    if (b == null) {
      return const Text('Enter your height and weight to calculate your BMI.',
          style: AppTextStyles.body);
    }
    final range = Bmi.healthyWeightRange(heightCm!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(b.value.toStringAsFixed(1), style: AppTextStyles.metricHero),
            const SizedBox(width: 12),
            PillLabel(
              text: b.category.label,
              color: AppColors.bmi(b.category),
              fontSize: 12,
            ),
          ],
        ),
        const SizedBox(height: 12),
        BmiScaleBar(bmi: b.value),
        const SizedBox(height: 8),
        Text(
          'Healthy weight for your height: '
          '${p.formatWeight(range.min, decimals: 0)} – ${p.formatWeight(range.max, decimals: 0)}',
          style: AppTextStyles.body,
        ),
      ],
    );
  }
}
