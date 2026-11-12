import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/body_metrics.dart';

/// Coloured BMI scale (underweight → obese) with a marker at [bmi].
class BmiScaleBar extends StatelessWidget {
  final double? bmi;
  final double height;

  const BmiScaleBar({super.key, required this.bmi, this.height = 10});

  static const double _min = 15;
  static const double _max = 40;

  double _pos(double v) => ((v - _min) / (_max - _min)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: height + 12,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 6,
                  height: height,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Row(
                      children: [
                        for (final cat in BmiCategory.values)
                          Expanded(
                            flex: ((_pos(cat.max.clamp(_min, _max)) -
                                        _pos(cat.min.clamp(_min, _max))) *
                                    1000)
                                .round(),
                            child: Container(color: AppColors.bmi(cat)),
                          ),
                      ],
                    ),
                  ),
                ),
                if (bmi != null)
                  Positioned(
                    left: (w * _pos(bmi!) - 8).clamp(0.0, w - 16),
                    top: 0,
                    child: Container(
                      width: 16,
                      height: height + 12,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                            color: AppColors.bmi(BmiCategory.of(bmi!)),
                            width: 3),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 14,
            child: Stack(
              children: [
                for (final v in const [18.5, 25.0, 30.0])
                  Positioned(
                    left: (w * _pos(v) - 12).clamp(0.0, w - 24),
                    child: SizedBox(
                      width: 24,
                      child: Text(
                        v == v.roundToDouble() ? v.toInt().toString() : '$v',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: AppColors.textFaint, fontSize: 10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
