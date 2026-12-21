import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';
import '../../widgets/dashboard/earnings_chart.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final invoices = context.watch<InvoiceProvider>().invoices;
    final projects = context.watch<ProjectProvider>().projects;
    final entries = context.watch<TimeProvider>().entries;
    final defaultCurrency =
        auth.profile?.defaultCurrency ?? AppConstants.defaultCurrency;

    final currencies = <String>{
      defaultCurrency,
      ...invoices.map((i) => i.currency),
    }.toList();

    final totalSeconds = entries.fold<int>(0, (s, e) => s + e.durationSeconds);
    final billableSeconds =
        entries.where((e) => e.billable).fold<int>(0, (s, e) => s + e.durationSeconds);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Financial & Time Reports',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Live analytics calculated from your Firestore invoices, projects, and time entries.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900
                  ? 3
                  : (constraints.maxWidth >= 560 ? 2 : 1);
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.9,
                children: [
                  DashboardStatCard(
                    label: 'Total Tracked Time',
                    value: durationLabel(totalSeconds),
                    subtitle: '${entries.length} logged sessions',
                    icon: Icons.timer_outlined,
                    tint: AppColors.primaryNavy,
                  ),
                  DashboardStatCard(
                    label: 'Billable Utilization',
                    value: totalSeconds > 0
                        ? '${(billableSeconds / totalSeconds * 100).round()}%'
                        : '0%',
                    subtitle: '${durationLabel(billableSeconds)} billable',
                    icon: Icons.trending_up_rounded,
                    tint: AppColors.accentTeal,
                  ),
                  DashboardStatCard(
                    label: 'Completion Rate',
                    value: projects.isNotEmpty
                        ? '${(projects.where((p) => p.status == 'Completed').length / projects.length * 100).round()}%'
                        : '0%',
                    subtitle: '${projects.length} total projects',
                    icon: Icons.check_circle_outline,
                    tint: AppColors.success,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          ...currencies.map((curr) {
            final currInvoices =
                invoices.where((i) => i.currency == curr && i.status != 'Draft').toList();
            final invoiced = currInvoices.fold<int>(0, (s, i) => s + i.totalMinor);
            final collected = currInvoices.fold<int>(0, (s, i) => s + i.amountPaidMinor);
            final outstanding = currInvoices.fold<int>(0, (s, i) => s + i.balanceMinor);
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MonthlyEarningsChart(invoices: invoices, currency: curr),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(child: _currStat(context, 'Invoiced ($curr)', money(invoiced, curr))),
                          Expanded(child: _currStat(context, 'Collected ($curr)', money(collected, curr))),
                          Expanded(child: _currStat(context, 'Outstanding ($curr)', money(outstanding, curr))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 780) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ProjectPerformanceChart(projects: projects)),
                    const SizedBox(width: 14),
                    Expanded(child: BillableHoursChart(entries: entries)),
                  ],
                );
              }
              return Column(
                children: [
                  ProjectPerformanceChart(projects: projects),
                  const SizedBox(height: 14),
                  BillableHoursChart(entries: entries),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _currStat(BuildContext context, String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      );
}

