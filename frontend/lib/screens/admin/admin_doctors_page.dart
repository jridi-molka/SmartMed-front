import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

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
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          icon: const Center(
            child: AvatarCircle(
              icon: Icons.remove_moderator_outlined,
              size: 64,
              color: AppColors.coral,
              background: AppColors.coralSoft,
            ),
          ),
          title: const Text(
            'Retirer la validation ?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          content: Text(
            '${doctor.name} n\'apparaîtra plus dans la recherche des patients.',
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
    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) => _buildDoctor(_items[i]),
      ),
    );
  }

  Widget _buildDoctor(AdminDoctor d) {
    final city = d.city == null ? '' : ' · ${d.city}';
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AvatarCircle(icon: Icons.person, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.specialty}$city',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                    Text(
                      d.email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const StudDivider(),
          const SizedBox(height: 12),
          if (d.isVerified)
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: AppColors.coral,
                side: const BorderSide(color: AppColors.coral),
              ),
              onPressed: () => _change(d),
              child: const Text('Retirer'),
            )
          else
            FilledButton(
              onPressed: () => _change(d),
              child: const Text('Valider'),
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
          const HeroHeader(
            title: 'Médecins',
            subtitle: 'Un médecin validé devient visible pour les patients',
            illustration: HeroIcon(icon: Icons.verified),
          ),
          MaxWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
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
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }
}