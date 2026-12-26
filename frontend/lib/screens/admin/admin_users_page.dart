import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/state_message.dart';

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _service = AdminService();
  final _search = TextEditingController();
  Timer? _debounce;

  List<AdminUser> _items = [];
  int _total = 0;
  bool _loading = true;
  String? _error;
  String? _role; // null = tous
  int _requestId = 0; // ignore les réponses devenues trop anciennes

  static const _roles = {
    null: 'Tous',
    'patient': 'Patients',
    'doctor': 'Médecins',
    'admin': 'Admins',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _service.getUsers(
        q: _search.text.trim(),
        role: _role,
        limit: 50,
      );
      if (!mounted || id != _requestId) return;
      setState(() {
        _items = page.items;
        _total = page.total;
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

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _load);
  }

  Future<void> _toggle(AdminUser user, bool value) async {
    // On demande confirmation seulement pour désactiver.
    if (!value) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Désactiver ce compte ?'),
          content: Text(
              '${user.name} ne pourra plus se connecter ni utiliser l\'application.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Désactiver'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    try {
      final updated = await _service.setUserActive(user.id, value);
      if (!mounted) return;
      setState(() {
        final i = _items.indexWhere((u) => u.id == user.id);
        if (i != -1) _items[i] = updated;
      });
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

  String _roleLabel(String role) => switch (role) {
        'patient' => 'Patient',
        'doctor' => 'Médecin',
        'admin' => 'Admin',
        _ => role,
      };

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return StateMessage.error(_error!, onRetry: _load);
    }
    if (_items.isEmpty) {
      return const StateMessage(
        icon: Icons.person_search_outlined,
        title: 'Aucun utilisateur trouvé',
        subtitle: 'Essayez un autre nom ou un autre filtre.',
      );
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final u = _items[i];
        return ListTile(
          title: Text(u.name),
          subtitle: Text('${u.email} · ${_roleLabel(u.role)}'),
          trailing: Switch(
            value: u.isActive,
            onChanged: (v) => _toggle(u, v),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Rechercher par nom ou email',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final e in _roles.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _role == e.key,
                      onSelected: (_) {
                        setState(() => _role = e.key);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('$_total utilisateur(s)'),
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}