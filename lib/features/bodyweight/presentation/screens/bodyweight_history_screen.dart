import 'package:flutter/material.dart';

import '../../../../core/animations/animated_count.dart';
import '../../../../core/animations/fade_slide_in.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/mobile_page_container.dart';
import '../../../../core/widgets/premium_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/selectable_chip.dart';
import '../../../today/data/in_memory_bodyweight_repository.dart';
import '../../../today/domain/models/bodyweight_entry.dart';
import '../../domain/bodyweight_stats.dart';
import '../widgets/bodyweight_chart.dart';

/// Bodyweight trend over a chosen time range: current weight, change,
/// chart, summary stats, and every check-in (swipe left to delete).
class BodyweightHistoryScreen extends StatefulWidget {
  const BodyweightHistoryScreen({super.key, this.today});

  /// Reference date for the ranges; defaults to now (overridable in tests).
  final DateTime? today;

  @override
  State<BodyweightHistoryScreen> createState() =>
      _BodyweightHistoryScreenState();
}

class _BodyweightHistoryScreenState extends State<BodyweightHistoryScreen> {
  BodyweightRange _range = BodyweightRange.month;

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String _date(DateTime d) =>
      '${_weekdays[d.weekday - 1]} · ${_months[d.month - 1]} ${d.day}';

  void _delete(BodyweightEntry entry) {
    final repo = InMemoryBodyweightRepository.instance;
    repo.setBodyweight(entry.date, null);
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Deleted ${BodyweightStats.formatKg(entry.weightKg)} from ${_date(entry.date)}',
          ),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              repo.setBodyweight(entry.date, entry.weightKg);
              if (mounted) setState(() {});
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final all = InMemoryBodyweightRepository.instance.getAllEntries();
    final stats = BodyweightStats.forRange(all, _range, today: widget.today);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: BackButton(color: AppColors.textPrimary),
      ),
      body: MobilePageContainer(
        child: SingleChildScrollView(
          padding: AppTokens.responsivePagePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'BODYWEIGHT',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bodyweight History',
                style: AppTypography.headlineLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXl),
              if (all.isEmpty)
                const EmptyStateView(
                  icon: Icons.monitor_weight_outlined,
                  title: 'No bodyweight logged yet',
                  message: "Enter today's weight in the Bodyweight card on the Today tab to start your history.",
                )
              else ...[
                FadeSlideIn(
                  child: _CurrentCard(stats: stats, all: all),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: [
                    for (final range in BodyweightRange.values)
                      SelectableChip(
                        label: range.label,
                        selected: range == _range,
                        onTap: () => setState(() => _range = range),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceLg),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: stats.isEmpty
                      ? EmptyStateView(
                          key: ValueKey('empty-${_range.name}'),
                          icon: Icons.event_busy_rounded,
                          title: 'No entries in this range',
                          message:
                              'Pick a longer range to see older check-ins.',
                        )
                      : Column(
                          key: ValueKey('data-${_range.name}'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            PremiumCard(
                              hasShadow: true,
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                16,
                                16,
                                12,
                              ),
                              child: BodyweightChart(entries: stats.entries),
                            ),
                            const SizedBox(height: AppTokens.spaceLg),
                            _StatsGrid(stats: stats),
                            const SizedBox(height: AppTokens.spaceXl),
                            SectionHeader(
                              title: 'Check-ins',
                              trailingText: '${stats.entries.length} entries',
                            ),
                            for (var i = stats.entries.length - 1; i >= 0; i--)
                              FadeSlideIn(
                                key: ValueKey(
                                  '${_range.name}-${stats.entries[i].date}',
                                ),
                                index: stats.entries.length - 1 - i,
                                child: _EntryRow(
                                  entry: stats.entries[i],
                                  change: stats.changeAt(i),
                                  dateLabel: _date(stats.entries[i].date),
                                  onDelete: () => _delete(stats.entries[i]),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Center(
                              child: Text(
                                'Swipe a check-in left to delete it.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
              const SizedBox(height: AppTokens.space2xl),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero card: latest weight (counts up) and change over the selected range.
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.stats, required this.all});

  final BodyweightStats stats;
  final List<BodyweightEntry> all;

  @override
  Widget build(BuildContext context) {
    final latest = all.last;
    final change = stats.change;
    final down = change != null && change < -0.05;
    final up = change != null && change > 0.05;

    return PremiumCard(
      hasShadow: true,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            ),
            child: Icon(
              Icons.monitor_weight_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                AnimatedCount(
                  value: latest.weightKg,
                  format: (v) => '${v.toStringAsFixed(1)} kg',
                  style: AppTypography.headlineMedium.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: a,
              child: FadeTransition(opacity: a, child: child),
            ),
            child: Container(
              key: ValueKey(change),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceHighlight,
                borderRadius: BorderRadius.circular(AppTokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    down
                        ? Icons.south_east_rounded
                        : up
                        ? Icons.north_east_rounded
                        : Icons.east_rounded,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    BodyweightStats.formatChange(change),
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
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

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});

  final BodyweightStats stats;

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, double? value) => Expanded(
      child: PremiumCard(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: value == null
                  ? const Text('—')
                  : AnimatedCount(
                      value: value,
                      format: (v) => v.toStringAsFixed(1),
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );

    return Row(
      children: [
        tile('Average', stats.average),
        const SizedBox(width: AppTokens.spaceSm),
        tile('Lowest', stats.lowest),
        const SizedBox(width: AppTokens.spaceSm),
        tile('Highest', stats.highest),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({
    required this.entry,
    required this.change,
    required this.dateLabel,
    required this.onDelete,
  });

  final BodyweightEntry entry;
  final double? change;
  final String dateLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.spaceSm),
      child: Dismissible(
        key: ValueKey('bw-${entry.date}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: AppColors.errorContainer,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
          ),
          child: Icon(Icons.delete_outline_rounded, color: AppColors.error),
        ),
        child: PremiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  dateLabel,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                BodyweightStats.formatKg(entry.weightKg),
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(
                width: 72,
                child: Text(
                  change == null ? '' : BodyweightStats.formatChange(change),
                  textAlign: TextAlign.end,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
