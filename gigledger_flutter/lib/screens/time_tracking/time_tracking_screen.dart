import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';
import '../../models/records.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class TimeTrackingScreen extends StatefulWidget {
  const TimeTrackingScreen({super.key});

  @override
  State<TimeTrackingScreen> createState() => _TimeTrackingScreenState();
}

class _TimeTrackingScreenState extends State<TimeTrackingScreen> {
  final _db = FirestoreService();
  String? _selectedProject;
  final _description = TextEditingController();
  bool _working = false;

  @override
  void dispose() { _description.dispose(); super.dispose(); }

  Future<void> _start() async {
    if (_selectedProject == null) return;
    setState(() => _working = true);
    try {
      await _db.startTimer(projectId: _selectedProject!, description: _description.text.trim());
      _description.clear();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _stop() async {
    setState(() => _working = true);
    try {
      await _db.stopTimer();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Time entry saved.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString().replaceFirst('Bad state: ', ''))));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _manualEntry(List<ProjectRecord> projects) async {
    if (projects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create a project before adding time.')));
      return;
    }
    final formKey = GlobalKey<FormState>();
    final description = TextEditingController();
    final hours = TextEditingController(text: '1');
    final minutes = TextEditingController(text: '0');
    final selectedProject = ValueNotifier<String>(projects.first.id);
    final billable = ValueNotifier<bool>(true);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add manual time'),
        content: SizedBox(
          width: 430,
          child: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ValueListenableBuilder<String>(
                valueListenable: selectedProject,
                builder: (context, value, _) => DropdownButtonFormField<String>(
                  initialValue: value,
                  decoration: const InputDecoration(labelText: 'Project'),
                  items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
                  onChanged: (v) { if (v != null) selectedProject.value = v; },
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(controller: description, decoration: const InputDecoration(labelText: 'What did you work on?')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextFormField(controller: hours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hours'), validator: (v) => int.tryParse(v ?? '') == null ? 'Enter hours' : null)),
                const SizedBox(width: 10),
                Expanded(child: TextFormField(controller: minutes, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes'), validator: (v) { final n = int.tryParse(v ?? ''); return n == null || n < 0 || n > 59 ? '0 to 59' : null; })),
              ]),
              const SizedBox(height: 8),
              ValueListenableBuilder<bool>(valueListenable: billable, builder: (context, value, _) => SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Billable time'), value: value, onChanged: (v) => billable.value = v)),
            ]),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final durationMinutes = (int.tryParse(hours.text) ?? 0) * 60 + (int.tryParse(minutes.text) ?? 0);
              if (durationMinutes <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(const SnackBar(content: Text('Duration must be greater than zero.')));
                return;
              }
              try {
                final end = DateTime.now();
                await _db.addManualTimeEntry(
                  projectId: selectedProject.value,
                  description: description.text,
                  startAt: end.subtract(Duration(minutes: durationMinutes)),
                  endAt: end,
                  billable: billable.value,
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Save entry'),
          ),
        ],
      ),
    );
    description.dispose(); hours.dispose(); minutes.dispose(); selectedProject.dispose(); billable.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ProjectRecord>>(
      stream: _db.watchProjects(),
      builder: (context, projectSnapshot) {
        final projects = projectSnapshot.data ?? [];
        final names = {for (final p in projects) p.id: p.title};
        final projectRecords = {for (final p in projects) p.id: p};
        return StreamBuilder<Map<String, dynamic>?>(
          stream: _db.watchActiveTimer(),
          builder: (context, timerSnapshot) {
            final timer = timerSnapshot.data;
            final isRunning = timer != null;
            if (isRunning && _selectedProject == null) _selectedProject = timer['projectId'] as String?;
            return StreamBuilder<List<TimeEntryRecord>>(
              stream: _db.watchTimeEntries(),
              builder: (context, entrySnapshot) {
                final entries = entrySnapshot.data ?? [];
                final unbilled = entries.where((e) => e.billable && e.invoiceId == null).length;
                final totalSeconds = entries.fold<int>(0, (sum, e) => sum + e.durationSeconds);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Expanded(child: Text('Timer', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                            StatusChip(label: isRunning ? 'In Progress' : 'Ready'),
                          ]),
                          const SizedBox(height: 18),
                          if (isRunning) ...[
                            Text(names[timer['projectId']] ?? 'Selected project', style: const TextStyle(color: Colors.black54)),
                            const SizedBox(height: 8),
                            if ((timer['description'] as String? ?? '').isNotEmpty) Text(timer['description'] as String),
                            const SizedBox(height: 8),
                            _ElapsedClock(startedAt: readDate(timer['startedAt']) ?? DateTime.now()),
                            const SizedBox(height: 16),
                            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _working ? null : _stop, icon: const Icon(Icons.stop), label: Text(_working ? 'Saving...' : 'Stop and save'))),
                          ] else ...[
                            DropdownButtonFormField<String>(
                              initialValue: projects.any((p) => p.id == _selectedProject) ? _selectedProject : null,
                              decoration: const InputDecoration(labelText: 'Choose project'),
                              items: projects.map((p) => DropdownMenuItem(value: p.id, child: Text(p.title))).toList(),
                              onChanged: (value) => setState(() => _selectedProject = value),
                            ),
                            const SizedBox(height: 10),
                            TextField(controller: _description, decoration: const InputDecoration(labelText: 'What are you working on?')),
                            const SizedBox(height: 14),
                            SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _working || _selectedProject == null ? null : _start, icon: const Icon(Icons.play_arrow), label: Text(_working ? 'Starting...' : 'Start timer'))),
                          ],
                        ]),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      const Expanded(child: Text('Time entries', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17))),
                      OutlinedButton.icon(onPressed: projectSnapshot.hasData ? () => _manualEntry(projects) : null, icon: const Icon(Icons.add, size: 17), label: const Text('Manual entry')),
                    ]),
                    const SizedBox(height: 6),
                    Text('$unbilled unbilled billable entries · ${durationLabel(totalSeconds)} total tracked', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    const SizedBox(height: 10),
                    Expanded(
                      child: entrySnapshot.connectionState == ConnectionState.waiting
                          ? const Center(child: CircularProgressIndicator())
                          : entries.isEmpty
                              ? const EmptyState(icon: Icons.timer_outlined, title: 'No time logged', message: 'Start a timer or add a manual entry to record your work.')
                              : ListView.separated(
                                  itemCount: entries.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final entry = entries[index];
                                    return Card(
                                      child: ListTile(
                                        leading: const CircleAvatar(child: Icon(Icons.access_time)),
                                        title: Text(names[entry.projectId] ?? 'Project', style: const TextStyle(fontWeight: FontWeight.w800)),
                                        subtitle: Text('${entry.description.isEmpty ? 'Work session' : entry.description}\n${dateLabel(entry.startAt)} · ${entry.invoiceId == null ? 'Not invoiced' : 'Invoiced'}'),
                                        isThreeLine: true,
                                        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                                          Text(durationLabel(entry.durationSeconds), style: const TextStyle(fontWeight: FontWeight.w800)),
                                          const SizedBox(height: 3),
                                          if (entry.billable) Text(money(entry.amountMinor, projectRecords[entry.projectId]?.currency ?? 'USD'), style: const TextStyle(fontSize: 10, color: Colors.black54)),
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
      },
    );
  }
}

class _ElapsedClock extends StatefulWidget {
  const _ElapsedClock({required this.startedAt});
  final DateTime startedAt;

  @override
  State<_ElapsedClock> createState() => _ElapsedClockState();
}

class _ElapsedClockState extends State<_ElapsedClock> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() { super.initState(); _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now())); }
  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final seconds = _now.difference(widget.startedAt).inSeconds.clamp(0, 100000000);
    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return Text('$hours:$minutes:$secs', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 2));
  }
}
