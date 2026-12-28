import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/robot_telemetry.dart';
import '../providers/history_provider.dart';

enum AnalyticsRange { days7, days30, year1 }

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsRange _range = AnalyticsRange.days7;

  int get _rangeDays {
    switch (_range) {
      case AnalyticsRange.days7:
        return 7;
      case AnalyticsRange.days30:
        return 30;
      case AnalyticsRange.year1:
        return 365;
    }
  }

  String _formatTotalTime(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;
    if (hours > 0) return '${hours}h ${mins}m';
    if (mins > 0) return '${mins}m';
    return '${totalSeconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final allSessions = ref.watch(historyProvider).sessions;
    final now = DateTime.now();
    final cutoff = now.subtract(Duration(days: _rangeDays));
    final sessions =
        allSessions.where((s) => s.startedAt.isAfter(cutoff)).toList();

    final totalSeconds =
        sessions.fold<int>(0, (sum, s) => sum + s.durationSeconds);
    final avgMinutes = sessions.isEmpty
        ? 0
        : (totalSeconds / sessions.length / 60).round();

    // Daily buckets for last 7 days bar chart
    final dailyMinutes = List<double>.filled(7, 0);
    final dayLabels = List<String>.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      return DateFormat('E').format(day);
    });
    for (final s in sessions) {
      final diffDays = DateTime(now.year, now.month, now.day)
          .difference(DateTime(s.startedAt.year, s.startedAt.month, s.startedAt.day))
          .inDays;
      if (diffDays >= 0 && diffDays < 7) {
        final idx = 6 - diffDays;
        dailyMinutes[idx] += s.durationSeconds / 60.0;
      }
    }

    final autoCount =
        sessions.where((s) => s.mode == CleaningMode.auto).length;
    final manualCount =
        sessions.where((s) => s.mode == CleaningMode.manual).length;
    final spotCount =
        sessions.where((s) => s.mode == CleaningMode.spot).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              _RangeChip(
                label: '7D',
                selected: _range == AnalyticsRange.days7,
                onTap: () => setState(() => _range = AnalyticsRange.days7),
              ),
              const SizedBox(width: 8),
              _RangeChip(
                label: '30D',
                selected: _range == AnalyticsRange.days30,
                onTap: () => setState(() => _range = AnalyticsRange.days30),
              ),
              const SizedBox(width: 8),
              _RangeChip(
                label: '1Y',
                selected: _range == AnalyticsRange.year1,
                onTap: () => setState(() => _range = AnalyticsRange.year1),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Summary & Bar Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Cleaning Time',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTotalTime(totalSeconds),
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 170,
                    child: BarChart(
                      BarChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, _) {
                                final i = val.toInt();
                                if (i < 0 || i >= dayLabels.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    dayLabels[i],
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(7, (i) {
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: dailyMinutes[i] == 0
                                    ? 0.2
                                    : dailyMinutes[i],
                                width: 16,
                                borderRadius: BorderRadius.circular(6),
                                color: dailyMinutes[i] == 0
                                    ? AppColors.border
                                    : AppColors.primary,
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Sessions',
                  value: '${sessions.length}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Avg Duration',
                  value: '$avgMinutes min',
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Mode Distribution',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (sessions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'Complete a cleaning session to view mode breakdown.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        SizedBox(
                          width: 120,
                          height: 120,
                          child: PieChart(
                            PieChartData(
                              centerSpaceRadius: 30,
                              sectionsSpace: 2,
                              sections: [
                                if (autoCount > 0)
                                  PieChartSectionData(
                                    value: autoCount.toDouble(),
                                    color: AppColors.primary,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                if (manualCount > 0)
                                  PieChartSectionData(
                                    value: manualCount.toDouble(),
                                    color: AppColors.info,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                                if (spotCount > 0)
                                  PieChartSectionData(
                                    value: spotCount.toDouble(),
                                    color: AppColors.warning,
                                    radius: 22,
                                    showTitle: false,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Column(
                            children: [
                              _LegendRow(
                                color: AppColors.primary,
                                label: 'Automatic',
                                count: autoCount,
                                total: sessions.length,
                              ),
                              const SizedBox(height: 8),
                              _LegendRow(
                                color: AppColors.info,
                                label: 'Manual',
                                count: manualCount,
                                total: sessions.length,
                              ),
                              const SizedBox(height: 8),
                              _LegendRow(
                                color: AppColors.warning,
                                label: 'Spot',
                                count: spotCount,
                                total: sessions.length,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontWeight: FontWeight.w700,
      ),
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  final Color color;
  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final pct = total == 0 ? 0 : ((count / total) * 100).round();
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Text(
          '$pct%',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
