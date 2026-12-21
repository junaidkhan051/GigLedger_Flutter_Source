import 'package:flutter/material.dart';
import '../../models/records.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final _db = FirestoreService();
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _form([ClientRecord? client]) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: client?.name ?? '');
    final company = TextEditingController(text: client?.company ?? '');
    final email = TextEditingController(text: client?.email ?? '');
    final phone = TextEditingController(text: client?.phone ?? '');
    final address = TextEditingController(text: client?.address ?? '');
    final country = TextEditingController(text: client?.country ?? '');
    final notes = TextEditingController(text: client?.notes ?? '');
    final currency = ValueNotifier<String>(client?.currency ?? 'USD');
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(client == null ? 'Add client' : 'Edit client'),
        content: SizedBox(
          width: 460,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'Client name *'), validator: (v) => v == null || v.trim().isEmpty ? 'Name is required.' : null),
                const SizedBox(height: 10),
                TextField(controller: company, decoration: const InputDecoration(labelText: 'Company name')),
                const SizedBox(height: 10),
                TextField(controller: email, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 10),
                TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone'), keyboardType: TextInputType.phone),
                const SizedBox(height: 10),
                TextField(controller: address, decoration: const InputDecoration(labelText: 'Address'), maxLines: 2),
                const SizedBox(height: 10),
                TextField(controller: country, decoration: const InputDecoration(labelText: 'Country')),
                const SizedBox(height: 10),
                ValueListenableBuilder<String>(
                  valueListenable: currency,
                  builder: (context, value, _) => DropdownButtonFormField<String>(
                    initialValue: value,
                    decoration: const InputDecoration(labelText: 'Preferred currency'),
                    items: const ['USD', 'PKR', 'EUR', 'GBP', 'SAR', 'AED', 'CAD', 'AUD'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) { if (v != null) currency.value = v; },
                  ),
                ),
                const SizedBox(height: 10),
                TextField(controller: notes, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 2),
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
                await _db.saveClient(ClientRecord(
                  id: client?.id ?? '', name: name.text.trim(), company: company.text.trim(),
                  email: email.text.trim(), phone: phone.text.trim(), address: address.text.trim(),
                  country: country.text.trim(), currency: currency.value, notes: notes.text.trim(),
                  createdAt: client?.createdAt,
                ));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (error) {
                if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text(error.toString())));
              }
            },
            child: const Text('Save client'),
          ),
        ],
      ),
    );
    name.dispose(); company.dispose(); email.dispose(); phone.dispose(); address.dispose(); country.dispose(); notes.dispose(); currency.dispose();
  }

  Future<void> _delete(ClientRecord client) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete client?'),
        content: Text('Delete ${client.name}? Existing projects and invoices will not be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try { await _db.deleteClient(client.id); }
      catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString()))); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClientRecord>>(
      stream: _db.watchClients(),
      builder: (context, snapshot) {
        final all = snapshot.data ?? [];
        final clients = all.where((c) => '${c.name} ${c.company} ${c.email}'.toLowerCase().contains(_query)).toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
          child: Column(children: [
            TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search clients'),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('${clients.length} ${clients.length == 1 ? 'client' : 'clients'}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              FilledButton.icon(onPressed: () => _form(), icon: const Icon(Icons.add, size: 18), label: const Text('Add client')),
            ]),
            const SizedBox(height: 12),
            Expanded(
              child: snapshot.connectionState == ConnectionState.waiting
                  ? const Center(child: CircularProgressIndicator())
                  : clients.isEmpty
                      ? const EmptyState(icon: Icons.people_outline, title: 'No clients found', message: 'Add a client to keep contact details, projects and invoices together.')
                      : ListView.separated(
                          itemCount: clients.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 9),
                          itemBuilder: (context, index) {
                            final client = clients[index];
                            return Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                                leading: CircleAvatar(backgroundColor: const Color(0xFFEAF6F4), child: Text(client.name.isEmpty ? '?' : client.name[0].toUpperCase(), style: const TextStyle(color: Color(0xFF0F806F), fontWeight: FontWeight.w800))),
                                title: Text(client.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                subtitle: Text([if (client.company.isNotEmpty) client.company, if (client.email.isNotEmpty) client.email, client.currency].join(' · '), maxLines: 2),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) { if (value == 'edit') _form(client); if (value == 'delete') _delete(client); },
                                  itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                                ),
                                onTap: () => _form(client),
                              ),
                            );
                          },
                        ),
            ),
          ]),
        );
      },
    );
  }
}
