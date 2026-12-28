import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/cleaning_session.dart';
import '../providers/history_provider.dart';

enum _HistoryFilter { all, week, month }

class CleaningHistoryScreen extends ConsumerStatefulWidget {
  const CleaningHistoryScreen({super.key});

  @override
  ConsumerState<CleaningHistoryScreen> createState() =>
      _CleaningHistoryScreenState();
}

class _CleaningHistoryScreenState extends ConsumerState<CleaningHistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  List<CleaningSession> _applyFilter(List<CleaningSession> sessions) {
    final now = DateTime.now();
    switch (_filter) {
      case _HistoryFilter.all:
        return sessions;
      case _HistoryFilter.week:
        final cutoff = now.subtract(const Duration(days: 7));
        return sessions.where((s) => s.startedAt.isAfter(cutoff)).toList();
      case _HistoryFilter.month:
        final cutoff = now.subtract(const Duration(days: 30));
        return sessions.where((s) => s.startedAt.isAfter(cutoff)).toList();
    }
  }

  String _formatDuration(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    if (mins == 0) return '${secs}s';
    return '${mins}m ${secs}s';
  }

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(historyProvider);
    final filtered = _applyFilter(historyState.sessions);
    final dateFmt = DateFormat('MMM d, h:mm a');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cleaning History'),
        actions: [
          IconButton(
            tooltip: 'Sync with Supabase',
            icon: historyState.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.cloud_sync_outlined),
            onPressed: historyState.isSyncing
                ? null
                : () => ref.read(historyProvider.notifier).syncWithCloud(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              children: [
                _FilterChipButton(
                  label: 'All',
                  selected: _filter == _HistoryFilter.all,
                  onTap: () => setState(() => _filter = _HistoryFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'This Week',
                  selected: _filter == _HistoryFilter.week,
                  onTap: () => setState(() => _filter = _HistoryFilter.week),
                ),
                const SizedBox(width: 8),
                _FilterChipButton(
                  label: 'This Month',
                  selected: _filter == _HistoryFilter.month,
                  onTap: () => setState(() => _filter = _HistoryFilter.month),
                ),
              ],
            ),
          ),
          if (historyState.lastSyncError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  historyState.lastSyncError!,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                ),
              ),
            ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.history_toggle_off_rounded,
                            size: 54,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'No Cleaning Sessions Yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Completed or stopped cleaning runs will appear here automatically.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final s = filtered[index];
                      final isCompleted = s.status == SessionStatus.completed;
                      final isDanger =
                          s.status == SessionStatus.interruptedEstop ||
                              s.status == SessionStatus.interruptedFault;

                      final IconData statusIcon = isCompleted
                          ? Icons.check_circle_rounded
                          : (isDanger
                              ? Icons.error_rounded
                              : Icons.pause_circle_filled_rounded);
                      final Color statusColor = isCompleted
                          ? AppColors.success
                          : (isDanger ? AppColors.danger : AppColors.warning);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Icon(statusIcon, color: statusColor, size: 30),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dateFmt.format(s.startedAt),
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.mode.label} • ${_formatDuration(s.durationSeconds)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.status.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: statusColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                s.synced
                                    ? Icons.cloud_done_outlined
                                    : Icons.cloud_off_outlined,
                                size: 18,
                                color: s.synced
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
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
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      backgroundColor: AppColors.surface,
      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
    );
  }
}
