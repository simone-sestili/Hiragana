import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../providers/statistics_providers.dart';
import '../widgets/statistics_widgets.dart';

/// Statistics screen showing usage analytics.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statisticsProvider);
    final providerBreakdown = ref.watch(providerBreakdownProvider);
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () {
              // Show date range picker
            },
            tooltip: 'Select date range',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Overview section
          Text(
            'Overview',
            style: AppTypography.titleMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildOverviewGrid(stats),
          
          const SizedBox(height: 24),
          
          // Token usage section
          Text(
            'Token Usage',
            style: AppTypography.titleMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildTokenUsageCard(stats, providerBreakdown, theme),
          
          const SizedBox(height: 24),
          
          // Trends section
          Text(
            'Trends',
            style: AppTypography.titleMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildTrendsCard(stats, theme),
          
          const SizedBox(height: 24),
          
          // Cost breakdown
          Text(
            'Cost Breakdown',
            style: AppTypography.titleMedium.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          _buildCostCard(stats, theme),
        ],
      ),
    );
  }
  
  Widget _buildOverviewGrid(stats) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.3,
      children: [
        StatCard(
          value: stats.formattedTotalTime,
          label: 'Recording Time',
          icon: Icons.timer_outlined,
          iconColor: AppColors.primaryLight,
        ),
        StatCard(
          value: '${stats.totalSessions}',
          label: 'Sessions',
          icon: Icons.mic_rounded,
          iconColor: AppColors.info,
        ),
        StatCard(
          value: '${stats.totalBlocks}',
          label: 'Blocks',
          icon: Icons.layers_outlined,
          iconColor: AppColors.success,
        ),
        StatCard(
          value: _formatNumber(stats.totalWords),
          label: 'Words',
          icon: Icons.text_fields,
          iconColor: AppColors.warning,
        ),
      ],
    );
  }
  
  Widget _buildTokenUsageCard(stats, Map<String, double> breakdown, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatNumber(stats.totalTokens),
                        style: AppTypography.statNumber.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'Total Tokens',
                        style: AppTypography.statLabel.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                ProviderPieChart(data: breakdown, size: 80),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            // Provider breakdown
            Row(
              children: [
                _ProviderStat(
                  name: 'Azure',
                  tokens: stats.azureTokens,
                  color: AppColors.primaryLight,
                ),
                const SizedBox(width: 24),
                _ProviderStat(
                  name: 'Gemini',
                  tokens: stats.geminiTokens,
                  color: AppColors.info,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Average tokens per minute
            Row(
              children: [
                Icon(
                  Icons.trending_up,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${stats.averageTokensPerMinute.toStringAsFixed(1)} tokens/min',
                    style: AppTypography.labelMedium.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildTrendsCard(stats, ThemeData theme) {
    // Generate sample data for chart
    final spots = stats.dailyStats.asMap().entries.map((entry) {
      return FlSpot(entry.key.toDouble(), entry.value.tokens.toDouble());
    }).toList();
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Daily Activity',
                  style: AppTypography.titleSmall.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {},
                  child: const Text('Last 7 days'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            spots.isEmpty
                ? SizedBox(
                    height: 100,
                    child: Center(
                      child: Text(
                        'No data yet',
                        style: AppTypography.bodyMedium.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : TrendLineChart(spots: spots),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCostCard(stats, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.attach_money,
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                Text(
                  'Estimated Cost',
                  style: AppTypography.titleSmall.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              stats.formattedTotalCost,
              style: AppTypography.statNumber.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            // Provider cost breakdown
            _CostRow(
              label: 'Azure OpenAI',
              value: '\$${stats.azureEstimatedCost.toStringAsFixed(3)}',
              color: AppColors.primaryLight,
            ),
            const SizedBox(height: 8),
            _CostRow(
              label: 'Google Gemini',
              value: '\$${stats.geminiEstimatedCost.toStringAsFixed(3)}',
              color: AppColors.info,
            ),
          ],
        ),
      ),
    );
  }
  
  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }
}

class _ProviderStat extends StatelessWidget {
  final String name;
  final int tokens;
  final Color color;
  
  const _ProviderStat({
    required this.name,
    required this.tokens,
    required this.color,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: AppTypography.labelSmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              '$tokens',
              style: AppTypography.labelMedium.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CostRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  
  const _CostRow({
    required this.label,
    required this.value,
    required this.color,
  });
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: AppTypography.labelMedium.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
