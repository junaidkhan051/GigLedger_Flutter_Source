import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import '../../models/project_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/time_provider.dart';
import '../../widgets/common/app_widgets.dart';
import 'project_detail_screen.dart';
import 'project_form_dialog.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';
  String _clientFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectProv = context.watch<ProjectProvider>();
    final clients = context.watch<ClientProvider>().clients;
    final entries = context.watch<TimeProvider>().entries;
    final dateFmt =
        context.watch<AppAuthProvider>().profile?.dateFormat ?? AppConstants.defaultDateFormat;

    final clientMap = {for (final c in clients) c.id: c};
    if (_clientFilter != 'All' && !clientMap.containsKey(_clientFilter)) {
      _clientFilter = 'All';
    }

    final filtered = projectProv.projects.where((p) {
      final q = _query.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          p.title.toLowerCase().contains(q) ||
          (clientMap[p.clientId]?.clientName.toLowerCase().contains(q) ?? false);
      final matchesStatus = _statusFilter == 'All' || p.status == _statusFilter;
      final matchesClient = _clientFilter == 'All' || p.clientId == _clientFilter;
      return matchesQuery && matchesStatus && matchesClient;
    }).toList();

    return Scaffold(
      body: Builder(
        builder: (context) {
          if (projectProv.loading && projectProv.projects.isEmpty) {
            return const LoadingWidget(message: 'Loading projects...');
          }
          if (projectProv.error != null) {
            return ErrorStateWidget(message: projectProv.error!);
          }

          return ListView(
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Projects', style: theme.textTheme.headlineMedium),
                          const SizedBox(width: 10),
                          StatusBadge(label: '${projectProv.projects.length} total'),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Track budgets, deadlines, hourly rates, and project milestones.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  PrimaryButton(
                    label: 'New Project',
                    icon: Icons.add_business_outlined,
                    onPressed: () => showProjectFormDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 680;
                  final search = AppSearchBar(
                    controller: _searchCtrl,
                    hint: 'Search projects by title or client...',
                    onChanged: (v) => setState(() => _query = v),
                  );
                  final clientDropdown = DropdownButtonFormField<String>(
                    initialValue: _clientFilter,
                    decoration: const InputDecoration(
                      labelText: 'Client',
                      prefixIcon: Icon(Icons.people_outline, size: 18),
                    ),
                    items: [
                      const DropdownMenuItem(value: 'All', child: Text('All clients')),
                      ...clients.map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.clientName, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _clientFilter = v);
                    },
                  );
                  if (wide) {
                    return Row(
                      children: [
                        Expanded(flex: 3, child: search),
                        const SizedBox(width: 12),
                        Expanded(flex: 2, child: clientDropdown),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      search,
                      if (clients.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        clientDropdown,
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ['All', ...AppConstants.projectStatuses]
                      .map(
                        (s) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(s),
                            selected: _statusFilter == s,
                            onSelected: (_) => setState(() => _statusFilter = s),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 18),
              if (filtered.isEmpty)
                EmptyStateWidget(
                  icon: Icons.work_outline_rounded,
                  title: projectProv.projects.isEmpty
                      ? 'No projects yet'
                      : 'No matching projects',
                  message: projectProv.projects.isEmpty
                      ? 'Create your first project and link it to a client.'
                      : 'Try adjusting your search or filters.',
                  actionLabel: projectProv.projects.isEmpty ? 'New Project' : null,
                  onAction: projectProv.projects.isEmpty
                      ? () => showProjectFormDialog(context)
                      : null,
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final twoCol = constraints.maxWidth >= 760;
                    if (!twoCol) {
                      return Column(
                        children: filtered.map((project) {
                          final clientName =
                              clientMap[project.clientId]?.clientName ?? 'Unknown client';
                          final trackedSeconds = entries
                              .where((e) => e.projectId == project.id)
                              .fold<int>(0, (sum, e) => sum + e.durationSeconds);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ProjectCard(
                              project: project,
                              clientName: clientName,
                              trackedSeconds: trackedSeconds,
                              dateFormat: dateFmt,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProjectDetailScreen(projectId: project.id),
                                ),
                              ),
                              onEdit: () =>
                                  showProjectFormDialog(context, project: project),
                              onDelete: () => _deleteProject(context, project),
                            ),
                          );
                        }).toList(),
                      );
                    }

                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: filtered.map((project) {
                        final clientName =
                            clientMap[project.clientId]?.clientName ?? 'Unknown client';
                        final trackedSeconds = entries
                            .where((e) => e.projectId == project.id)
                            .fold<int>(0, (sum, e) => sum + e.durationSeconds);
                        return SizedBox(
                          width: (constraints.maxWidth - 12) / 2,
                          child: ProjectCard(
                            project: project,
                            clientName: clientName,
                            trackedSeconds: trackedSeconds,
                            dateFormat: dateFmt,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProjectDetailScreen(projectId: project.id),
                              ),
                            ),
                            onEdit: () =>
                                showProjectFormDialog(context, project: project),
                            onDelete: () => _deleteProject(context, project),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteProject(BuildContext context, ProjectModel project) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete project?',
      message: 'Delete "${project.title}"? Existing time entries will remain in history.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<ProjectProvider>().deleteProject(project.id);
      if (context.mounted) showFeedback(context, 'Project deleted.');
    } catch (e) {
      if (context.mounted) showFeedback(context, e.toString(), isError: true);
    }
  }
}
