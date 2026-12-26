import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

class AdminUsersPage extends StatefulWidget {
  final AdminService? service;

  const AdminUsersPage({super.key, this.service});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  late final _service = widget.service ?? AdminService();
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

  String _bookingWarning(AdminUser user) {
    final count = user.upcomingAppointments;
    if (user.role != 'doctor' || count == 0) return '';
    final message = count == 1
        ? '1 rendez-vous à venir sera conservé.'
        : '$count rendez-vous à venir seront conservés.';
    return '\n\n$message Pensez à prévenir les patients concernés.';
  }

  Future<void> _toggle(AdminUser user, bool value) async {
    // On demande confirmation seulement pour désactiver.
    if (!value) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          icon: const Center(
            child: AvatarCircle(
              icon: Icons.person_off_outlined,
              size: 64,
              color: AppColors.coral,
              background: AppColors.coralSoft,
            ),
          ),
          title: const Text(
            'Désactiver ce compte ?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          content: Text(
            '${user.name} ne pourra plus se connecter ni utiliser l’application.'
            '${_bookingWarning(user)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, height: 1.5),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 22),
                backgroundColor: AppColors.coral,
              ),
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

  IconData _roleIcon(String role) => switch (role) {
        'doctor' => Icons.medical_services_outlined,
        'admin' => Icons.admin_panel_settings_outlined,
        _ => Icons.person,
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
    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _buildUser(_items[i]),
      ),
    );
  }

  Widget _buildUser(AdminUser u) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // En rose quand le compte est désactivé
          AvatarCircle(
            icon: _roleIcon(u.role),
            color: u.isActive ? AppColors.primary : AppColors.coral,
            background:
                u.isActive ? AppColors.primarySoft : AppColors.coralSoft,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _roleLabel(u.role),
                  style: const TextStyle(color: AppColors.muted),
                ),
                Text(
                  u.email,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: u.isActive,
            onChanged: (v) => _toggle(u, v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          HeroHeader(
            title: 'Utilisateurs',
            subtitle: '$_total utilisateur(s)',
            illustration: const HeroIcon(icon: Icons.people),
            bottom: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Rechercher par nom ou email',
                prefixIcon: Icon(Icons.search, color: AppColors.primary),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(16)),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          MaxWidth(
            child: Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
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
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}