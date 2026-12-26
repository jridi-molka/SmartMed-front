import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/state_message.dart';

class AdminDoctorsPage extends StatefulWidget {
  const AdminDoctorsPage({super.key});

  @override
  State<AdminDoctorsPage> createState() => _AdminDoctorsPageState();
}

class _AdminDoctorsPageState extends State<AdminDoctorsPage> {
  final _service = AdminService();

  List<AdminDoctor> _items = [];
  bool _loading = true;
  String? _error;
  bool _verified = false; // false = « En attente », true = « Validés »
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _service.getDoctors(verified: _verified);
      if (!mounted || id != _requestId) return;
      setState(() {
        _items = page.items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = 'Impossible de joindre le serveur';
        _loading = false;
      });
    }
  }

  Future<void> _change(AdminDoctor doctor) async {
    final target = !doctor.isVerified;

    // Confirmation seulement pour retirer une validation.
    if (!target) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Retirer la validation ?'),
          content: Text(
              '${doctor.name} n\'apparaîtra plus dans la recherche des patients.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Retirer'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    try {
      await _service.setDoctorVerified(doctor.id, target);
      if (!mounted) return;
      // Le médecin change de liste : on le retire de celle-ci.
      setState(() => _items.removeWhere((d) => d.id == doctor.id));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(target ? 'Médecin validé' : 'Validation retirée'),
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de joindre le serveur')),
      );
    }
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return StateMessage.error(_error!, onRetry: _load);
    }
    if (_items.isEmpty) {
      return StateMessage(
        icon: Icons.verified_outlined,
        title: _verified ? 'Aucun médecin validé' : 'Aucun médecin en attente',
      );
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final d = _items[i];
        final city = d.city == null ? '' : ' · ${d.city}';
        return ListTile(
          title: Text(d.name),
          subtitle: Text('${d.specialty}$city\n${d.email}'),
          isThreeLine: true,
          trailing: TextButton(
            onPressed: () => _change(d),
            child: Text(d.isVerified ? 'Retirer' : 'Valider'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Médecins')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('En attente'),
                  selected: !_verified,
                  onSelected: (_) {
                    setState(() => _verified = false);
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Validés'),
                  selected: _verified,
                  onSelected: (_) {
                    setState(() => _verified = true);
                    _load();
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}