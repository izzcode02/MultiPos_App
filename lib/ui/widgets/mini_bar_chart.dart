import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class BarPoint {
  const BarPoint(this.label, this.value);

  final String label;
  final double value;
}

class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    super.key,
    required this.points,
    this.height = 140,
    this.color,
  });

  final List<BarPoint> points;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final barColor = color ?? scheme.primary;
    final maxValue = points.fold<double>(
      0,
      (current, point) => math.max(current, point.value),
    );

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var index = 0; index < points.length; index++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == points.length - 1 ? 0 : 8,
                ),
                child: _Bar(
                  point: points[index],
                  ratio: maxValue == 0 ? 0 : points[index].value / maxValue,
                  color: barColor,
                  isLast: index == points.length - 1,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.point,
    required this.ratio,
    required this.color,
    required this.isLast,
  });

  final BarPoint point;
  final double ratio;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Tooltip(
      message: '${point.label}: ${point.value.toStringAsFixed(2)}',
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: math.max(ratio, 0.03),
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isLast
                        ? color
                        : color.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            point.label,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isLast ? scheme.onSurface : scheme.onSurfaceVariant,
              fontWeight: isLast ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
