import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';
import '../../models/records.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _db = FirestoreService();
  String _filter = 'All';
  final _statuses = const ['Planned', 'In Progress', 'On Hold', 'Completed', 'Cancelled'];

  Future<void> _form(List<ClientRecord> clients, [ProjectRecord? project]) async {
    if (clients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add a client before creating a project.')));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final title = TextEditingController(text: project?.title ?? '');
    final description = TextEditingController(text: project?.description ?? '');
    final budget = TextEditingController(text: project == null ? '' : (project.budgetMinor / 100).toStringAsFixed(2));
    final rate = TextEditingController(text: project == null ? '' : (project.hourlyRateMinor / 100).toStringAsFixed(2));
    final selectedClient = ValueNotifier<String>(
      clients.any((c) => c.id == project?.clientId) ? project!.clientId : clients.first.id,
    );
    final status = ValueNotifier<String>(project?.status ?? 'Planned');
    final currency = ValueNotifier<String>(project?.currency ?? clients.first.currency);
    DateTime? startDate = project?.startDate;
    DateTime? deadline = project?.deadline;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(project == null ? 'New project' : 'Edit project'),
          content: SizedBox(
            width: 470,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Project title *'), validator: (v) => v == null || v.trim().isEmpty ? 'Enter a project title.' : null),
                  const SizedBox(height: 10),
                  ValueListenableBuilder<String>(
                    valueListenable: selectedClient,
                    builder: (context, value, _) => DropdownButtonFormField<String>(
                      initialValue: value,
                      decoration: const InputDecoration(labelText: 'Client *'),
                      items: clients.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (v) { if (v != null) { selectedClient.value = v; final client = clients.firstWhere((c) => c.id == v); currency.value = client.currency; } },
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: description, decoration: const InputDecoration(labelText: 'Description'), maxLines: 2),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(controller: budget, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Budget'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Hourly rate'))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: ValueListenableBuilder<String>(
                      valueListenable: currency,
                      builder: (context, value, _) => DropdownButtonFormField<String>(
                        initialValue: value,
                        decoration: const InputDecoration(labelText: 'Currency'),
                        items: const ['USD', 'PKR', 'EUR', 'GBP', 'SAR', 'AED', 'CAD', 'AUD'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                        onChanged: (v) { if (v != null) currency.value = v; },
                      ),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: ValueListenableBuilder<String>(
                      valueListenable: status,
                      builder: (context, value, _) => DropdownButtonFormField<String>(
                        initialValue: value,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: _statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                        onChanged: (v) { if (v != null) status.value = v; },
                      ),
                    )),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(context: context, initialDate: startDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                        if (picked != null) setDialogState(() => startDate = picked);
                      },
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text(startDate == null ? 'Start date' : dateLabel(startDate)),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(context: context, initialDate: deadline ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2100));
                        if (picked != null) setDialogState(() => deadline = picked);
                      },
                      icon: const Icon(Icons.event_outlined, size: 16),
                      label: Text(deadline == null ? 'Deadline' : dateLabel(deadline)),
                    )),
                  ]),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await _db.saveProject(ProjectRecord(
                    id: project?.id ?? '', title: title.text.trim(), clientId: selectedClient.value,
                    description: description.text.trim(), budgetMinor: moneyToMinor(budget.text),
                    hourlyRateMinor: moneyToMinor(rate.text), currency: currency.value,
                    status: status.value, startDate: startDate, deadline: deadline, createdAt: project?.createdAt,
                  ));
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                } catch (error) {
                  if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(error.toString())));
                }
              },
              child: const Text('Save project'),
            ),
          ],
        ),
      ),
    );
    title.dispose(); description.dispose(); budget.dispose(); rate.dispose(); selectedClient.dispose(); status.dispose(); currency.dispose();
  }

  Future<void> _delete(ProjectRecord project) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('Delete ${project.title}? Time entries linked to this project will remain in your account.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try { await _db.deleteProject(project.id); }
      catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClientRecord>>(
      stream: _db.watchClients(),
      builder: (context, clientSnapshot) {
        final clients = clientSnapshot.data ?? [];
        final clientNames = {for (final client in clients) client.id: client.name};
        return StreamBuilder<List<ProjectRecord>>(
          stream: _db.watchProjects(),
          builder: (context, snapshot) {
            final all = snapshot.data ?? [];
            final projects = _filter == 'All' ? all : all.where((p) => p.status == _filter).toList();
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: ['All', ..._statuses].map((status) => Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(label: Text(status), selected: _filter == status, onSelected: (_) => setState(() => _filter = status)),
                  )).toList()),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: Text('${projects.length} projects', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                  FilledButton.icon(onPressed: clientSnapshot.hasData ? () => _form(clients) : null, icon: const Icon(Icons.add, size: 18), label: const Text('New project')),
                ]),
                const SizedBox(height: 12),
                Expanded(
                  child: snapshot.connectionState == ConnectionState.waiting
                      ? const Center(child: CircularProgressIndicator())
                      : projects.isEmpty
                          ? const EmptyState(icon: Icons.work_outline, title: 'No projects yet', message: 'Create a project and connect it to one of your clients.')
                          : ListView.separated(
                              itemCount: projects.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 9),
                              itemBuilder: (context, index) {
                                final project = projects[index];
                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(15, 13, 8, 13),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Row(children: [
                                        Expanded(child: Text(project.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                                        PopupMenuButton<String>(
                                          onSelected: (value) { if (value == 'edit') _form(clients, project); if (value == 'delete') _delete(project); },
                                          itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                                        ),
                                      ]),
                                      Text(clientNames[project.clientId] ?? 'Client not found', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                                      const SizedBox(height: 12),
                                      Row(children: [
                                        StatusChip(label: project.status),
                                        const Spacer(),
                                        Text('Rate ${money(project.hourlyRateMinor, project.currency)}/hr', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                      ]),
                                      if (project.deadline != null) ...[
                                        const SizedBox(height: 8),
                                        Text('Due ${dateLabel(project.deadline)}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                      ],
                                    ]),
                                  ),
                                );
                              },
                            ),
                ),
              ]),
            );
          },
        );
      },
    );
  }
}
