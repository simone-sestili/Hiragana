import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';

/// A statistics card with a large number and label.
class StatCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color? iconColor;
  final String? subtitle;
  
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    this.iconColor,
    this.subtitle,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: iconColor ?? AppColors.primaryLight,
                  size: 20,
                ),
                const Spacer(),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTypography.labelSmall.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTypography.statNumber.copyWith(
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.statLabel.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A mini bar chart for displaying trends.
class MiniBarChart extends StatelessWidget {
  final List<double> data;
  final Color barColor;
  final double height;
  
  const MiniBarChart({
    super.key,
    required this.data,
    this.barColor = AppColors.primaryLight,
    this.height = 60,
  });
  
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(height: height);
    }
    
    final maxValue = data.reduce((a, b) => a > b ? a : b);
    
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue * 1.2,
          barTouchData: BarTouchData(enabled: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: data.asMap().entries.map((entry) {
            return BarChartGroupData(
              x: entry.key,
              barRods: [
                BarChartRodData(
                  toY: entry.value,
                  color: barColor,
                  width: 8,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        duration: const Duration(milliseconds: 300),
      ),
    );
  }
}

/// A pie chart for showing provider breakdown.
class ProviderPieChart extends StatelessWidget {
  final Map<String, double> data;
  final double size;
  
  const ProviderPieChart({
    super.key,
    required this.data,
    this.size = 100,
  });
  
  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(width: size, height: size);
    }
    
    final colors = [
      AppColors.primaryLight,
      AppColors.info,
      AppColors.success,
      AppColors.warning,
    ];
    
    return SizedBox(
      width: size,
      height: size,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: size / 4,
          sections: data.entries.toList().asMap().entries.map((entry) {
            final index = entry.key;
            final mapEntry = entry.value;
            return PieChartSectionData(
              value: mapEntry.value * 100,
              title: '',
              color: colors[index % colors.length],
              radius: size / 4,
            );
          }).toList(),
        ),
        duration: const Duration(milliseconds: 300),
      ),
    );
  }
}

/// A line chart for showing trends over time.
class TrendLineChart extends StatelessWidget {
  final List<FlSpot> spots;
  final Color lineColor;
  final double height;
  final bool showDots;
  
  const TrendLineChart({
    super.key,
    required this.spots,
    this.lineColor = AppColors.primaryLight,
    this.height = 100,
    this.showDots = false,
  });
  
  @override
  Widget build(BuildContext context) {
    if (spots.isEmpty) {
      return SizedBox(height: height);
    }
    
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: lineColor,
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: FlDotData(show: showDots),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
        duration: const Duration(milliseconds: 300),
      ),
    );
  }
}
