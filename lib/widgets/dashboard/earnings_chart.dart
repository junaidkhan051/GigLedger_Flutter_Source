import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../models/invoice_model.dart';
import '../../models/project_model.dart';
import '../../models/time_entry_model.dart';

class MonthlyEarningsChart extends StatelessWidget {
  const MonthlyEarningsChart({
    super.key,
    required this.invoices,
    required this.currency,
  });

  final List<InvoiceModel> invoices;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final months = List.generate(6, (i) {
      final offset = 5 - i;
      return DateTime(now.year, now.month - offset, 1);
    });

    final totals = <int>[];
    for (final m in months) {
      var sum = 0;
      for (final inv in invoices) {
        if (inv.currency == currency &&
            inv.status != 'Draft' &&
            inv.issueDate.year == m.year &&
            inv.issueDate.month == m.month) {
          sum += inv.amountPaidMinor > 0 ? inv.amountPaidMinor : inv.totalMinor;
        }
      }
      totals.add(sum);
    }

    final maxVal = totals.fold<int>(0, (a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Monthly Earnings ($currency)', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text('Last 6 months', style: theme.textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 164,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(months.length, (index) {
                  final month = months[index];
                  final val = totals[index];
                  final ratio = maxVal > 0 ? (val / maxVal).clamp(0.0, 1.0) : 0.0;
                  final isCurrent = index == months.length - 1;
                  final barHeight = val > 0 ? (96 * ratio).clamp(10.0, 96.0) : 6.0;

                  return Expanded(
                    child: Tooltip(
                      message: '${DateFormat('MMM yyyy').format(month)}: ${money(val, currency)}',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (val > 0)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _compactMoney(val),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              height: barHeight,
                              decoration: BoxDecoration(
                                color: val == 0
                                    ? theme.dividerColor.withValues(alpha: 0.6)
                                    : (isCurrent
                                        ? AppColors.accentTeal
                                        : AppColors.primaryNavy.withValues(alpha: 0.8)),
                                borderRadius: BorderRadius.circular(AppRadii.sm),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              DateFormat('MMM').format(month),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                                color: isCurrent ? AppColors.accentTeal : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _compactMoney(int minor) {
    final val = minor / 100;
    if (val >= 1000) {
      return '${(val / 1000).toStringAsFixed(1)}k';
    }
    return NumberFormat('#,##0').format(val.round());
  }
}

class ProjectPerformanceChart extends StatelessWidget {
  const ProjectPerformanceChart({super.key, required this.projects});

  final List<ProjectModel> projects;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = projects.length;

    final segments = [
      ('In Progress', AppColors.info, projects.where((p) => p.status == 'In Progress').length),
      ('Completed', AppColors.success, projects.where((p) => p.status == 'Completed').length),
      ('Planned', AppColors.lightSecondaryText, projects.where((p) => p.status == 'Planned').length),
      ('On Hold', AppColors.warning, projects.where((p) => p.status == 'On Hold').length),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Project Performance', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text('$total total', style: theme.textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 16),
            ...segments.map((seg) {
              final ratio = total > 0 ? seg.$3 / total : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Tooltip(
                  message: '${seg.$1}: ${seg.$3} (${(ratio * 100).round()}%)',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(seg.$1, style: theme.textTheme.labelMedium),
                          Text('${seg.$3}', style: theme.textTheme.labelMedium),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: theme.dividerColor.withValues(alpha: 0.45),
                          valueColor: AlwaysStoppedAnimation<Color>(seg.$2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class BillableHoursChart extends StatelessWidget {
  const BillableHoursChart({super.key, required this.entries});

  final List<TimeEntryModel> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final billableSec =
        entries.where((e) => e.billable).fold<int>(0, (s, e) => s + e.durationSeconds);
    final nonBillableSec =
        entries.where((e) => !e.billable).fold<int>(0, (s, e) => s + e.durationSeconds);
    final totalSec = billableSec + nonBillableSec;
    final billablePct = totalSec > 0 ? (billableSec / totalSec * 100).round() : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Billable vs Non-Billable', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(
                  '$billablePct% billable',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.accentTeal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    if (totalSec == 0)
                      Expanded(
                        child: Container(color: theme.dividerColor.withValues(alpha: 0.5)),
                      )
                    else ...[
                      if (billableSec > 0)
                        Expanded(
                          flex: billableSec,
                          child: Tooltip(
                            message: 'Billable: ${durationLabel(billableSec)}',
                            child: Container(color: AppColors.accentTeal),
                          ),
                        ),
                      if (nonBillableSec > 0)
                        Expanded(
                          flex: nonBillableSec,
                          child: Tooltip(
                            message: 'Non-Billable: ${durationLabel(nonBillableSec)}',
                            child: Container(color: AppColors.warning),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _legendDot(context, AppColors.accentTeal, 'Billable', durationLabel(billableSec)),
                const SizedBox(width: 20),
                _legendDot(context, AppColors.warning, 'Non-Billable', durationLabel(nonBillableSec)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(BuildContext context, Color color, String label, String value) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            Text(value, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      ],
    );
  }
}
