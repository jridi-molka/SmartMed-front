import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../services/doctor_service.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mon profil médecin')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                setState(() {});
                _load();
              },
              child: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (!_exists)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'Tu n\'as pas encore de profil : remplis-le pour apparaître '
                'dans la recherche des patients.',
              ),
            ),
          TextFormField(
            controller: _specialty,
            decoration: const InputDecoration(
              labelText: 'Spécialité *',
              hintText: 'Ex : Cardiologue',
              border: OutlineInputBorder(),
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
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _address,
            decoration: const InputDecoration(
              labelText: 'Adresse du cabinet',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _duration,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Durée d\'une consultation (minutes) *',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              if (n == null) return 'Entre un nombre';
              if (n < 5 || n > 120) return 'Entre 5 et 120 minutes';
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _bio,
            maxLines: 4,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'Présentation',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}