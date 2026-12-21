import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';
import '../../widgets/dashboard/earnings_chart.dart';
import '../clients/add_client_screen.dart';
import '../clients/client_detail_screen.dart';
import '../invoices/invoice_detail_screen.dart';
import '../invoices/invoice_form_screen.dart';
import '../projects/project_detail_screen.dart';
import '../projects/project_form_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onSwitchTab,
  });

  final ValueChanged<int> onSwitchTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _selectedCurrency;

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AppAuthProvider>();
    final clients = context.watch<ClientProvider>().clients;
    final projects = context.watch<ProjectProvider>().projects;
    final entries = context.watch<TimeProvider>().entries;
    final invoices = context.watch<InvoiceProvider>().invoices;

    final defaultCurrency =
        auth.profile?.defaultCurrency ?? AppConstants.defaultCurrency;
    final dateFmt = auth.profile?.dateFormat ?? AppConstants.defaultDateFormat;
    final firstName = (auth.profile?.fullName.isNotEmpty == true
            ? auth.profile!.fullName
            : (auth.user?.displayName ?? 'Freelancer'))
        .split(' ')
        .first;

    final availableCurrencies = <String>{
      defaultCurrency,
      ...invoices.map((i) => i.currency),
      ...projects.map((p) => p.currency),
    }.toList();

    final activeCurrency = (_selectedCurrency != null &&
            availableCurrencies.contains(_selectedCurrency))
        ? _selectedCurrency!
        : defaultCurrency;

    final currencyInvoices =
        invoices.where((i) => i.currency == activeCurrency).toList();
    final issuedInvoices =
        currencyInvoices.where((i) => i.status != 'Draft').toList();

    final totalEarnings =
        issuedInvoices.fold<int>(0, (s, i) => s + i.totalMinor);
    final totalReceived =
        issuedInvoices.fold<int>(0, (s, i) => s + i.amountPaidMinor);
    final outstanding =
        issuedInvoices.fold<int>(0, (s, i) => s + i.balanceMinor);
    final overdueCount = issuedInvoices.where((i) => i.isOverdue).length;
    final paidCount = issuedInvoices.where((i) => i.status == 'Paid').length;

    final activeProjects =
        projects.where((p) => p.status == 'In Progress').length;
    final completedProjects =
        projects.where((p) => p.status == 'Completed').length;

    final recentInvoices = invoices.take(4).toList();
    final recentProjects = projects.take(4).toList();
    final recentClients = clients.take(4).toList();
    final recentEntries = entries.take(4).toList();
    final clientMap = {for (final c in clients) c.id: c};
    final projectMap = {for (final p in projects) p.id: p};

    return RefreshIndicator(
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!auth.isEmailVerified)
            Card(
              margin: const EdgeInsets.only(bottom: 16),
              color: AppColors.warning.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.mark_email_unread_outlined,
                        size: 20, color: AppColors.warning),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Verify your email address to secure your account.',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await auth.sendEmailVerification();
                        if (context.mounted) {
                          showFeedback(context, 'Verification email sent.');
                        }
                      },
                      child: const Text('Resend'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final ok = await auth.checkEmailVerified();
                        if (context.mounted) {
                          showFeedback(
                            context,
                            ok ? 'Email verified!' : 'Not verified yet.',
                          );
                        }
                      },
                      child: const Text('Refresh'),
                    ),
                  ],
                ),
              ),
            ),

          // Header: Greeting + Date + Quick Action
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_greeting()}, $firstName',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              PrimaryButton(
                label: 'Create Invoice',
                icon: Icons.add_rounded,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
                ),
              ),
            ],
          ),

          if (availableCurrencies.length > 1) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: availableCurrencies
                    .map(
                      (code) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(code),
                          selected: activeCurrency == code,
                          onSelected: (_) =>
                              setState(() => _selectedCurrency = code),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // 4 Financial Summary Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w >= 960 ? 4 : 2;
              final ratio = w >= 960 ? 1.55 : (w < 380 ? 1.25 : 1.48);
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: ratio,
                children: [
                  DashboardStatCard(
                    label: 'Total Earnings',
                    value: money(totalEarnings, activeCurrency),
                    subtitle: '${issuedInvoices.length} issued invoices',
                    icon: Icons.trending_up_rounded,
                    tint: AppColors.primaryNavy,
                    onTap: () => widget.onSwitchTab(4),
                  ),
                  DashboardStatCard(
                    label: 'Outstanding Balance',
                    value: money(outstanding, activeCurrency),
                    subtitle: overdueCount > 0
                        ? '$overdueCount overdue'
                        : 'All on schedule',
                    icon: Icons.pending_actions_outlined,
                    tint: overdueCount > 0 ? AppColors.danger : AppColors.warning,
                    onTap: () => widget.onSwitchTab(4),
                  ),
                  DashboardStatCard(
                    label: 'Paid Invoices',
                    value: '$paidCount',
                    subtitle: '${money(totalReceived, activeCurrency)} collected',
                    icon: Icons.check_circle_outline_rounded,
                    tint: AppColors.success,
                    onTap: () => widget.onSwitchTab(4),
                  ),
                  DashboardStatCard(
                    label: 'Active Projects',
                    value: '$activeProjects',
                    subtitle: '$completedProjects completed',
                    icon: Icons.work_outline_rounded,
                    tint: AppColors.accentTeal,
                    onTap: () => widget.onSwitchTab(2),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 20),

          // Quick Actions Row
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SecondaryButton(
                label: 'New Client',
                icon: Icons.person_add_alt_1_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddClientScreen()),
                ),
              ),
              SecondaryButton(
                label: 'New Project',
                icon: Icons.add_business_outlined,
                onPressed: () => showProjectFormDialog(context),
              ),
              SecondaryButton(
                label: 'Start Timer',
                icon: Icons.timer_outlined,
                onPressed: () => widget.onSwitchTab(3),
              ),
              SecondaryButton(
                label: 'Create Invoice',
                icon: Icons.note_add_outlined,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Charts Section
          MonthlyEarningsChart(invoices: invoices, currency: activeCurrency),
          const SizedBox(height: 14),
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

          const SizedBox(height: 24),

          // Recent Activity (2-column on wide screens, stacked on mobile)
          LayoutBuilder(
            builder: (context, constraints) {
              final left = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader(context, 'Recent Invoices', () => widget.onSwitchTab(4)),
                  if (recentInvoices.isEmpty)
                    _emptyCard(context, 'No invoices yet.')
                  else
                    ...recentInvoices.map(
                      (inv) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InvoiceCard(
                          invoice: inv,
                          dateFormat: dateFmt,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _sectionHeader(context, 'Recent Clients', () => widget.onSwitchTab(1)),
                  if (recentClients.isEmpty)
                    _emptyCard(context, 'No clients yet.')
                  else
                    ...recentClients.map(
                      (c) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                AppColors.accentTeal.withValues(alpha: 0.12),
                            foregroundColor: AppColors.accentTeal,
                            child: Text(
                              c.clientName.isNotEmpty
                                  ? c.clientName[0].toUpperCase()
                                  : 'C',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          title: Text(c.clientName, style: theme.textTheme.titleSmall),
                          subtitle: Text(
                            c.companyName.isNotEmpty ? c.companyName : c.email,
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: StatusBadge(label: c.category.label),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClientDetailScreen(clientId: c.id),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );

              final right = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader(context, 'Recent Projects', () => widget.onSwitchTab(2)),
                  if (recentProjects.isEmpty)
                    _emptyCard(context, 'No projects yet.')
                  else
                    ...recentProjects.map(
                      (p) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.work_outline, size: 18),
                          ),
                          title: Text(p.title, style: theme.textTheme.titleSmall),
                          subtitle: Text(
                            clientMap[p.clientId]?.clientName ?? 'Client',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: StatusBadge(label: p.status),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProjectDetailScreen(projectId: p.id),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _sectionHeader(context, 'Recent Time Entries', () => widget.onSwitchTab(3)),
                  if (recentEntries.isEmpty)
                    _emptyCard(context, 'No time entries yet.')
                  else
                    ...recentEntries.map(
                      (e) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.timer_outlined, size: 18),
                          ),
                          title: Text(e.description, style: theme.textTheme.titleSmall),
                          subtitle: Text(
                            projectMap[e.projectId]?.title ?? 'Project',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Text(
                            durationLabel(e.durationSeconds),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );

              if (constraints.maxWidth >= 860) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: left),
                    const SizedBox(width: 16),
                    Expanded(child: right),
                  ],
                );
              }
              return Column(
                children: [
                  left,
                  const SizedBox(height: 16),
                  right,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context, String text) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      );

  Widget _sectionHeader(
    BuildContext context,
    String title,
    VoidCallback onViewAll,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          TextButton(onPressed: onViewAll, child: const Text('View all')),
        ],
      ),
    );
  }
}
