import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/design_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../models/project_model.dart';
import '../../models/time_entry_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';

class TimeTrackingScreen extends StatefulWidget {
  const TimeTrackingScreen({super.key});

  @override
  State<TimeTrackingScreen> createState() => _TimeTrackingScreenState();
}

class _TimeTrackingScreenState extends State<TimeTrackingScreen>
    with WidgetsBindingObserver {
  final _descCtrl = TextEditingController();
  String? _selectedProjectId;
  bool _billable = true;
  bool _busy = false;
  Timer? _ticker;

  String _projectFilter = 'All';
  String _dateFilter = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && context.read<TimeProvider>().activeTimer != null) {
        setState(() {});
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (_selectedProjectId == null) {
      showFeedback(context, 'Select a project first.', isError: true);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<TimeProvider>().startTimer(
            projectId: _selectedProjectId!,
            description: _descCtrl.text.trim(),
            billable: _billable,
          );
      _descCtrl.clear();
    } catch (e) {
      if (mounted) {
        showFeedback(
          context,
          e.toString().replaceFirst('Bad state: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pauseOrResume(ActiveTimerModel timer) async {
    setState(() => _busy = true);
    try {
      final tp = context.read<TimeProvider>();
      if (timer.isPaused) {
        await tp.resumeTimer();
      } else {
        await tp.pauseTimer();
      }
    } catch (e) {
      if (mounted) showFeedback(context, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    try {
      await context.read<TimeProvider>().stopTimer();
      if (mounted) showFeedback(context, 'Time entry saved.');
    } catch (e) {
      if (mounted) {
        showFeedback(
          context,
          e.toString().replaceFirst('Bad state: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discard() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Discard active timer?',
      message: 'This tracked time will not be saved.',
      confirmLabel: 'Discard',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.read<TimeProvider>().discardTimer();
  }

  Future<void> _addManualEntry(List<ProjectModel> projects) async {
    if (projects.isEmpty) {
      showFeedback(context, 'Create a project before adding time.', isError: true);
      return;
    }
    final formKey = GlobalKey<FormState>();
    final descCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '1');
    final minsCtrl = TextEditingController(text: '0');
    var projectId = _selectedProjectId != null &&
            projects.any((p) => p.id == _selectedProjectId)
        ? _selectedProjectId!
        : projects.first.id;
    var entryDate = DateTime.now();
    var billable = true;
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add manual time entry'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomDropdown<String>(
                      label: 'Project *',
                      value: projectId,
                      items: projects
                          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.title)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => projectId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: descCtrl,
                      label: 'Task Description *',
                      hint: 'What did you work on?',
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Enter a task description.' : null,
                    ),
                    const SizedBox(height: 12),
                    SecondaryButton(
                      label: 'Date: ${dateLabel(entryDate)}',
                      icon: Icons.calendar_today_outlined,
                      expand: true,
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: entryDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(const Duration(days: 1)),
                        );
                        if (picked != null) {
                          setDialogState(() => entryDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: hoursCtrl,
                            label: 'Hours',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final h = int.tryParse(v ?? '');
                              return (h == null || h < 0) ? 'Invalid' : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: CustomTextField(
                            controller: minsCtrl,
                            label: 'Minutes',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final m = int.tryParse(v ?? '');
                              return (m == null || m < 0 || m > 59) ? '0–59' : null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Billable'),
                      value: billable,
                      onChanged: (v) => setDialogState(() => billable = v),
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
            PrimaryButton(
              label: 'Save entry',
              loading: saving,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final mins =
                    (int.parse(hoursCtrl.text) * 60) + int.parse(minsCtrl.text);
                if (mins <= 0) {
                  showFeedback(
                    dialogContext,
                    'Duration must be greater than zero.',
                    isError: true,
                  );
                  return;
                }
                setDialogState(() => saving = true);
                final endAt = DateTime(
                  entryDate.year,
                  entryDate.month,
                  entryDate.day,
                  DateTime.now().hour,
                  DateTime.now().minute,
                );
                final startAt = endAt.subtract(Duration(minutes: mins));
                try {
                  await context.read<TimeProvider>().addManualTimeEntry(
                        projectId: projectId,
                        description: descCtrl.text.trim(),
                        startAt: startAt,
                        endAt: endAt,
                        billable: billable,
                      );
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  if (context.mounted) showFeedback(context, 'Time entry added.');
                } catch (e) {
                  setDialogState(() => saving = false);
                  if (dialogContext.mounted) {
                    showFeedback(dialogContext, e.toString(), isError: true);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    descCtrl.dispose();
    hoursCtrl.dispose();
    minsCtrl.dispose();
  }

  List<TimeEntryModel> _applyFilters(List<TimeEntryModel> entries) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    return entries.where((e) {
      if (_projectFilter != 'All' && e.projectId != _projectFilter) return false;
      if (_dateFilter == 'Today' && e.startAt.isBefore(todayStart)) return false;
      if (_dateFilter == 'This Week' && e.startAt.isBefore(weekStart)) return false;
      if (_dateFilter == 'This Month' && e.startAt.isBefore(monthStart)) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeProv = context.watch<TimeProvider>();
    final projects = context.watch<ProjectProvider>().projects;
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;

    final projectMap = {for (final p in projects) p.id: p};
    if (_selectedProjectId == null && projects.isNotEmpty) {
      _selectedProjectId = projects.first.id;
    } else if (_selectedProjectId != null && !projectMap.containsKey(_selectedProjectId)) {
      _selectedProjectId = projects.isNotEmpty ? projects.first.id : null;
    }
    if (_projectFilter != 'All' && !projectMap.containsKey(_projectFilter)) {
      _projectFilter = 'All';
    }

    final activeTimer = timeProv.activeTimer;
    final allEntries = timeProv.entries;
    final filteredEntries = _applyFilters(allEntries);

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    final todaySeconds = allEntries
        .where((e) => !e.startAt.isBefore(todayStart))
        .fold<int>(0, (s, e) => s + e.durationSeconds);
    final weekSeconds = allEntries
        .where((e) => !e.startAt.isBefore(weekStart))
        .fold<int>(0, (s, e) => s + e.durationSeconds);
    final monthBillableSeconds = allEntries
        .where((e) => e.billable && !e.startAt.isBefore(monthStart))
        .fold<int>(0, (s, e) => s + e.durationSeconds);

    final billableByCurrency = <String, int>{};
    for (final e in filteredEntries.where((e) => e.billable)) {
      final curr = projectMap[e.projectId]?.currency ?? e.currency;
      billableByCurrency[curr] = (billableByCurrency[curr] ?? 0) + e.amountMinor;
    }
    final earningsLabel = billableByCurrency.isEmpty
        ? '0.00'
        : billableByCurrency.entries
            .map((e) => money(e.value, e.key))
            .join(' · ');

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 12,
            spacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Time Tracker', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Track billable sessions in real time or log manual hours.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              SecondaryButton(
                label: 'Manual Entry',
                icon: Icons.add_alarm_outlined,
                onPressed: () => _addManualEntry(projects),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Prominent Timer Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: activeTimer != null
                  ? _buildActiveTimerCard(
                      context,
                      activeTimer,
                      projectMap[activeTimer.projectId],
                    )
                  : _buildStartTimerCard(context, projects),
            ),
          ),
          const SizedBox(height: 16),

          // 4 Summary Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 900 ? 4 : 2;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: constraints.maxWidth >= 900 ? 1.7 : 1.5,
                children: [
                  DashboardStatCard(
                    label: 'Today',
                    value: durationLabel(todaySeconds),
                    icon: Icons.today_outlined,
                    tint: AppColors.primaryNavy,
                  ),
                  DashboardStatCard(
                    label: 'This Week',
                    value: durationLabel(weekSeconds),
                    icon: Icons.date_range_outlined,
                    tint: AppColors.info,
                  ),
                  DashboardStatCard(
                    label: 'Month Billable',
                    value: durationLabel(monthBillableSeconds),
                    icon: Icons.timer_outlined,
                    tint: AppColors.accentTeal,
                  ),
                  DashboardStatCard(
                    label: 'Tracked Earnings',
                    value: earningsLabel,
                    icon: Icons.attach_money_rounded,
                    tint: AppColors.success,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Filters
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _projectFilter,
                  decoration: const InputDecoration(
                    labelText: 'Filter by project',
                  ),
                  items: [
                    const DropdownMenuItem(value: 'All', child: Text('All projects')),
                    ...projects.map(
                      (p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.title, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _projectFilter = v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _dateFilter,
                  decoration: const InputDecoration(
                    labelText: 'Date range',
                  ),
                  items: const ['All', 'Today', 'This Week', 'This Month']
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _dateFilter = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          Text('Time History', style: theme.textTheme.titleMedium),
          const SizedBox(height: 10),

          if (timeProv.loading && timeProv.entries.isEmpty)
            const LoadingWidget(message: 'Loading time entries...')
          else if (filteredEntries.isEmpty)
            const EmptyStateWidget(
              icon: Icons.timer_outlined,
              title: 'No time entries',
              message: 'Start the timer above or add a manual time entry.',
            )
          else
            ...filteredEntries.map((entry) {
              final project = projectMap[entry.projectId];
              final curr = project?.currency ?? entry.currency;
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: entry.billable
                        ? AppColors.accentTeal.withValues(alpha: 0.12)
                        : theme.dividerColor.withValues(alpha: 0.4),
                    child: Icon(
                      entry.billable ? Icons.attach_money_rounded : Icons.schedule,
                      color: entry.billable
                          ? AppColors.accentTeal
                          : theme.textTheme.bodySmall?.color,
                    ),
                  ),
                  title: Text(entry.description, style: theme.textTheme.titleSmall),
                  subtitle: Text(
                    '${project?.title ?? 'Project'} · ${dateTimeLabel(entry.startAt, dateFmt)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            durationLabel(entry.durationSeconds),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (entry.billable)
                            Text(
                              money(entry.amountMinor, curr),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.accentTeal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          if (entry.isInvoiced) const StatusBadge(label: 'Billed'),
                        ],
                      ),
                      if (!entry.isInvoiced)
                        IconButton(
                          tooltip: 'Delete entry',
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () async {
                            final ok = await showConfirmDialog(
                              context,
                              title: 'Delete time entry?',
                              message: 'Remove "${entry.description}"?',
                              confirmLabel: 'Delete',
                              destructive: true,
                            );
                            if (ok && context.mounted) {
                              await context.read<TimeProvider>().deleteTimeEntry(entry);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildActiveTimerCard(
    BuildContext context,
    ActiveTimerModel timer,
    ProjectModel? project,
  ) {
    final elapsed = timer.elapsedSeconds();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            StatusBadge(label: timer.isPaused ? 'On Hold' : 'In Progress'),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                project?.title ?? 'Active Project',
                style: theme.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: _busy ? null : _discard,
              child: const Text('Discard'),
            ),
          ],
        ),
        if (timer.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(timer.description, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 18),
        Center(
          child: Text(
            hmsLabel(elapsed),
            style: theme.textTheme.headlineLarge?.copyWith(
              fontSize: 44,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: SecondaryButton(
                label: timer.isPaused ? 'Resume' : 'Pause',
                icon: timer.isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                onPressed: _busy ? null : () => _pauseOrResume(timer),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton(
                label: 'Stop & Save',
                icon: Icons.stop_rounded,
                backgroundColor: AppColors.danger,
                loading: _busy,
                onPressed: _stop,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStartTimerCard(BuildContext context, List<ProjectModel> projects) {
    final theme = Theme.of(context);
    if (projects.isEmpty) {
      return Text(
        'Create a project first to start tracking time.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 680;
        final projectField = CustomDropdown<String>(
          label: 'Project',
          value: _selectedProjectId,
          prefixIcon: Icons.work_outline_rounded,
          items: projects
              .map((p) => DropdownMenuItem(value: p.id, child: Text(p.title)))
              .toList(),
          onChanged: (v) => setState(() => _selectedProjectId = v),
        );
        final descField = CustomTextField(
          controller: _descCtrl,
          label: 'Task Description',
          hint: 'What are you working on?',
          prefixIcon: Icons.edit_note_rounded,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Start New Session', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(
                  '00:00:00',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.textTheme.bodySmall?.color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: projectField),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: descField),
                ],
              )
            else ...[
              projectField,
              const SizedBox(height: 12),
              descField,
            ],
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: _billable,
                      onChanged: (v) => setState(() => _billable = v),
                    ),
                    const SizedBox(width: 6),
                    Text('Billable time', style: theme.textTheme.bodyMedium),
                  ],
                ),
                PrimaryButton(
                  label: 'Start Timer',
                  icon: Icons.play_arrow_rounded,
                  loading: _busy,
                  onPressed: _start,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
