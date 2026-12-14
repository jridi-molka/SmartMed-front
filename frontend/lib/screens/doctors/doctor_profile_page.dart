import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../services/doctor_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/button_loader.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

class DoctorProfilePage extends StatefulWidget {
  const DoctorProfilePage({super.key});

  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage> {
  final DoctorService _service = DoctorService();
  final _formKey = GlobalKey<FormState>();

  final _specialty = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _bio = TextEditingController();
  final _duration = TextEditingController(text: '20');

  bool _loading = true;
  bool _saving = false;
  bool _exists = false; // le médecin a-t-il déjà un profil ?
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _specialty.dispose();
    _city.dispose();
    _address.dispose();
    _bio.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _loading = true;
    _error = null;
    try {
      final d = await _service.getMyProfile();
      if (d != null) {
        _exists = true;
        _specialty.text = d.specialty;
        _city.text = d.city ?? '';
        _address.text = d.address ?? '';
        _bio.text = d.bio ?? '';
        _duration.text = '${d.consultationDurationMin}';
      }
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    String? message;
    try {
      await _service.saveMyProfile(
        exists: _exists,
        specialty: _specialty.text.trim(),
        durationMin: int.parse(_duration.text.trim()),
        city: _city.text.trim(),
        address: _address.text.trim(),
        bio: _bio.text.trim(),
      );
      _exists = true;
      message = 'Profil enregistré';
    } on ApiException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Impossible de joindre le serveur';
    }

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const HeroHeader(
            title: 'Mon profil médecin',
            subtitle: 'Ce que les patients voient de vous',
            illustration: HeroIcon(icon: Icons.badge),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return StateMessage.error(
        _error!,
        onRetry: () {
          setState(() {});
          _load();
        },
      );
    }

    return Form(
      key: _formKey,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              if (!_exists) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.teal),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Tu n'as pas encore de profil : remplis-le pour "
                          'apparaître dans la recherche des patients.',
                          style: TextStyle(color: AppColors.tealDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              const SectionTitle('Cabinet'),
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _specialty,
                      decoration: const InputDecoration(
                        labelText: 'Spécialité *',
                        hintText: 'Ex : Cardiologue',
                        prefixIcon: Icon(Icons.medical_services_outlined),
                      ),
                      validator: (v) {
                        final s = (v ?? '').trim();
                        if (s.length < 2) return 'Au moins 2 caractères';
                        if (s.length > 100) return '100 caractères maximum';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _city,
                      decoration: const InputDecoration(
                        labelText: 'Ville',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _address,
                      decoration: const InputDecoration(
                        labelText: 'Adresse du cabinet',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _duration,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Durée d'une consultation (minutes) *",
                        prefixIcon: Icon(Icons.timer_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null) return 'Entre un nombre';
                        if (n < 5 || n > 120) return 'Entre 5 et 120 minutes';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const SectionTitle('Présentation'),
              AppCard(
                padding: const EdgeInsets.all(20),
                child: TextFormField(
                  controller: _bio,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    hintText: 'Parcours, approche, langues parlées…',
                    alignLabelWithHint: true,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const ButtonLoader()
                    : const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
