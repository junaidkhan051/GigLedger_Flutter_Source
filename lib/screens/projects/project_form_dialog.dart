import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../models/project_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/project_provider.dart';
import '../../widgets/common/app_widgets.dart';

Future<void> showProjectFormDialog(
  BuildContext context, {
  ProjectModel? project,
  String? initialClientId,
}) async {
  final clients = context.read<ClientProvider>().clients;
  if (clients.isEmpty) {
    showFeedback(context, 'Add a client before creating a project.', isError: true);
    return;
  }

  final dateFmt =
      context.read<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;
  final formKey = GlobalKey<FormState>();
  final title = TextEditingController(text: project?.title ?? '');
  final description = TextEditingController(text: project?.description ?? '');
  final notes = TextEditingController(text: project?.notes ?? '');
  final budget = TextEditingController(
    text: project != null && project.budgetMinor > 0
        ? minorToDecimalString(project.budgetMinor)
        : '',
  );
  final rate = TextEditingController(
    text: project != null && project.hourlyRateMinor > 0
        ? minorToDecimalString(project.hourlyRateMinor)
        : '',
  );

  var selectedClientId = clients.any((c) => c.id == (project?.clientId ?? initialClientId))
      ? (project?.clientId ?? initialClientId)!
      : clients.first.id;
  var status = project?.status ?? 'Planned';
  var currency = project?.currency ??
      clients.firstWhere((c) => c.id == selectedClientId).currency;
  if (!AppConstants.supportedCurrencies.contains(currency)) {
    currency = AppConstants.defaultCurrency;
  }
  DateTime? startDate = project?.startDate;
  DateTime? deadline = project?.deadline;
  var saving = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(project == null ? 'New project' : 'Edit project'),
        content: SizedBox(
          width: 480,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Project title *'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Project title is required.' : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedClientId,
                    decoration: const InputDecoration(labelText: 'Client *'),
                    items: clients
                        .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        final client = clients.firstWhere((c) => c.id == v);
                        setDialogState(() {
                          selectedClientId = v;
                          if (project == null) currency = client.currency;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: description,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: budget,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Budget'),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            if (double.tryParse(v.replaceAll(',', '')) == null) {
                              return 'Invalid number';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: rate,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Hourly rate'),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            if (double.tryParse(v.replaceAll(',', '')) == null) {
                              return 'Invalid number';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: currency,
                          decoration: const InputDecoration(labelText: 'Currency'),
                          items: AppConstants.supportedCurrencies
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => currency = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: AppConstants.projectStatuses
                              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => status = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: startDate ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setDialogState(() => startDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: Text(
                            startDate == null ? 'Start date' : dateLabel(startDate, dateFmt),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: deadline ?? startDate ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setDialogState(() => deadline = picked);
                            }
                          },
                          icon: const Icon(Icons.event_outlined, size: 16),
                          label: Text(
                            deadline == null ? 'Deadline' : dateLabel(deadline, dateFmt),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notes,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Notes'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    if (startDate != null &&
                        deadline != null &&
                        deadline!.isBefore(startDate!)) {
                      showFeedback(
                        dialogContext,
                        'Deadline cannot be before start date.',
                        isError: true,
                      );
                      return;
                    }
                    setDialogState(() => saving = true);
                    try {
                      await context.read<ProjectProvider>().saveProject(
                            ProjectModel(
                              id: project?.id ?? '',
                              title: title.text.trim(),
                              clientId: selectedClientId,
                              description: description.text.trim(),
                              budgetMinor: moneyToMinor(budget.text),
                              hourlyRateMinor: moneyToMinor(rate.text),
                              currency: currency,
                              status: status,
                              notes: notes.text.trim(),
                              startDate: startDate,
                              deadline: deadline,
                              createdAt: project?.createdAt,
                            ),
                          );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (context.mounted) {
                        showFeedback(
                          context,
                          project == null ? 'Project created.' : 'Project updated.',
                        );
                      }
                    } catch (e) {
                      setDialogState(() => saving = false);
                      if (dialogContext.mounted) {
                        showFeedback(dialogContext, e.toString(), isError: true);
                      }
                    }
                  },
            child: Text(saving ? 'Saving...' : 'Save project'),
          ),
        ],
      ),
    ),
  );

  title.dispose();
  description.dispose();
  notes.dispose();
  budget.dispose();
  rate.dispose();
}

