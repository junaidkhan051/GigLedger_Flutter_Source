import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/project_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';
import '../invoices/invoice_form_screen.dart';
import 'project_form_dialog.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.projectId});
  final String projectId;

  @override
  Widget build(BuildContext context) {
    final project = context.watch<ProjectProvider>().byId(projectId);
    if (project == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Project')),
        body: const EmptyState(
          icon: Icons.work_off_outlined,
          title: 'Project not found',
          message: 'This project may have been deleted.',
        ),
      );
    }

    final client = context.watch<ClientProvider>().byId(project.clientId);
    final entries = context.watch<TimeProvider>().forProject(project.id);
    final invoices = context.watch<InvoiceProvider>().forProject(project.id);
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;

    final totalSeconds = entries.fold<int>(0, (s, e) => s + e.durationSeconds);
    final billableSeconds =
        entries.where((e) => e.billable).fold<int>(0, (s, e) => s + e.durationSeconds);
    final estimatedEarnings =
        entries.where((e) => e.billable).fold<int>(0, (s, e) => s + e.amountMinor);
    final invoicedMinor = invoices
        .where((i) => i.status != 'Draft' && i.currency == project.currency)
        .fold<int>(0, (s, i) => s + i.totalMinor);
    final outstandingMinor = invoices
        .where((i) => i.status != 'Draft' && i.currency == project.currency)
        .fold<int>(0, (s, i) => s + i.balanceMinor);

    final double progress = project.budgetMinor > 0
        ? (estimatedEarnings / project.budgetMinor).clamp(0.0, 1.0)
        : (project.status == 'Completed' ? 1.0 : 0.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(project.title),
        actions: [
          IconButton(
            tooltip: 'Edit project',
            onPressed: () => showProjectFormDialog(context, project: project),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete project',
            onPressed: () => _delete(context, project),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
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
                              project.title,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              client?.name ?? 'Unknown client',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (s) => context
                            .read<ProjectProvider>()
                            .updateStatus(project.id, s),
                        itemBuilder: (_) => AppConstants.projectStatuses
                            .map((s) => PopupMenuItem(value: s, child: Text(s)))
                            .toList(),
                        child: StatusBadge(label: project.status),
                      ),
                    ],
                  ),
                  if (project.description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(project.description),
                  ],
                  const Divider(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _metaItem('Hourly Rate',
                            '${money(project.hourlyRateMinor, project.currency)}/hr'),
                      ),
                      Expanded(
                        child: _metaItem(
                          'Budget',
                          project.budgetMinor > 0
                              ? money(project.budgetMinor, project.currency)
                              : 'Not set',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _metaItem('Start Date', dateLabel(project.startDate, dateFmt)),
                      ),
                      Expanded(
                        child: _metaItem('Deadline', dateLabel(project.deadline, dateFmt)),
                      ),
                    ],
                  ),
                  if (project.budgetMinor > 0) ...[
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Budget Progress', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        Text('${(progress * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: progress, minHeight: 8),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              SummaryMetricCard(
                label: 'Tracked Time',
                value: durationLabel(totalSeconds),
                subtitle: '${durationLabel(billableSeconds)} billable',
                icon: Icons.timer_outlined,
              ),
              SummaryMetricCard(
                label: 'Est. Earnings',
                value: money(estimatedEarnings, project.currency),
                icon: Icons.trending_up_rounded,
              ),
              SummaryMetricCard(
                label: 'Invoiced',
                value: money(invoicedMinor, project.currency),
                icon: Icons.receipt_long_outlined,
              ),
              SummaryMetricCard(
                label: 'Outstanding',
                value: money(outstandingMinor, project.currency),
                icon: Icons.pending_actions_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await context.read<TimeProvider>().startTimer(
                            projectId: project.id,
                            description: 'Work on ${project.title}',
                          );
                      if (context.mounted) {
                        showFeedback(context, 'Timer started for ${project.title}.');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        showFeedback(
                          context,
                          e.toString().replaceFirst('Bad state: ', ''),
                          isError: true,
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start timer'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvoiceFormScreen(
                        initialClientId: project.clientId,
                        initialProjectId: project.id,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.note_add_outlined),
                  label: const Text('Create invoice'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Time Entries',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No time entries recorded for this project yet.'),
              ),
            )
          else
            ...entries.map(
              (e) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(e.description, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${dateTimeLabel(e.startAt, dateFmt)} · ${e.billable ? 'Billable' : 'Non-billable'}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        durationLabel(e.durationSeconds),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if (e.isInvoiced)
                        const Text(
                          'Billed',
                          style: TextStyle(fontSize: 11, color: Color(0xFF0F9D8A)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metaItem(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      );

  Future<void> _delete(BuildContext context, ProjectModel project) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete project?',
      message: 'Delete "${project.title}"?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<ProjectProvider>().deleteProject(project.id);
      if (context.mounted) {
        Navigator.pop(context);
        showFeedback(context, 'Project deleted.');
      }
    } catch (e) {
      if (context.mounted) showFeedback(context, e.toString(), isError: true);
    }
  }
}

