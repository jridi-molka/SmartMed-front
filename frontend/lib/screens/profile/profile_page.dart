import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/utils/validators.dart';
import '../../providers/user_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/button_loader.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSaving = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadProfile() async {
    final provider = context.read<UserProvider>();
    await provider.loadUser();
    if (!mounted) return;
    final user = provider.user;
    if (user != null) _nameController.text = user.name;
  }

  Future<void> _onSavePressed() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final newPassword = _passwordController.text;
      await context.read<UserProvider>().updateProfile(
        name: _nameController.text.trim(),
        password: newPassword.isEmpty ? null : newPassword,
      );
      if (!mounted) return;
      _passwordController.clear();
      _showMessage('Profil mis à jour');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showMessage(e.message);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  static const _roleLabels = {
    'patient': 'Patient',
    'doctor': 'Médecin',
    'admin': 'Administrateur',
  };

  Widget _buildForm() {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _nameController,
            label: 'Nom complet',
            icon: Icons.person_outline,
            validator: Validators.name,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _passwordController,
            label: 'Mot de passe',
            helperText: 'Laissez vide pour ne pas le changer',
            icon: Icons.lock_outline,
            obscureText: _obscurePassword,
            validator: Validators.optionalPassword,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSaving ? null : _onSavePressed,
            child: _isSaving ? const ButtonLoader() : const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(UserProvider provider) {
    final user = provider.user;
    if (user == null) {
      return const HeroHeader(
        title: 'Mon profil',
        subtitle: 'Vos informations personnelles',
        illustration: HeroIcon(icon: Icons.person),
      );
    }

    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';
    return HeroHeader(
      content: Row(
        children: [
          Container(
            width: 80,
            height: 80,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: archRadius(80),
            ),
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.heroSubtitle),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _roleLabels[user.role] ?? user.role,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(UserProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final error = provider.error;
    if (error != null) {
      return StateMessage.error(error, onRetry: provider.loadUser);
    }

    final user = provider.user;
    if (user == null) return const SizedBox.shrink();

    return ContentList(
      children: [
        const SectionTitle('Mes informations'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Column(
            children: [
              InfoRow(
                icon: Icons.person_outline,
                label: 'Nom',
                value: user.name,
              ),
              InfoRow(
                icon: Icons.email_outlined,
                label: 'Email',
                value: user.email,
              ),
              InfoRow(
                icon: Icons.badge_outlined,
                label: 'Rôle',
                value: _roleLabels[user.role] ?? user.role,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle('Modifier mes informations'),
        AppCard(padding: const EdgeInsets.all(20), child: _buildForm()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<UserProvider>();

    return Scaffold(
      body: Column(
        children: [
          _buildHero(provider),
          Expanded(child: _buildContent(provider)),
        ],
      ),
    );
  }
}
