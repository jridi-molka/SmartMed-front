import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../models/appointment.dart';
import '../services/review_service.dart';
import 'star_rating.dart';
import 'tunisian_motifs.dart';

/// Fenêtre pour noter une consultation : étoiles + commentaire.
class ReviewDialog extends StatefulWidget {
  final Appointment appointment;
  const ReviewDialog({super.key, required this.appointment});

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  final _service = ReviewService();
  final _comment = TextEditingController();
  int _rating = 0;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final text = _comment.text.trim();
      await _service.create(
        widget.appointment.id,
        _rating,
        text.isEmpty ? null : text,
      );
      if (mounted) Navigator.pop(context, true); // true = avis publié
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossible de joindre le serveur');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true, // évite un débordement sur les petits écrans
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: _buildTitle(),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarRating(
            value: _rating,
            size: 36,
            onChanged: (v) => setState(() => _rating = v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Votre commentaire (facultatif)',
            ),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.coral)),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 22),
          ),
          // désactivé tant qu'aucune étoile n'est choisie, ou pendant l'envoi
          onPressed: _rating == 0 || _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Publier'),
        ),
      ],
    );
  }

  /// La porte, le petit mot tunisien et le nom du médecin.
  Widget _buildTitle() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 110,
          alignment: Alignment.bottomCenter,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const TunisianDoor(width: 74),
        ),
        const SizedBox(height: 14),
        const Text(
          'بالشفاء',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, color: AppColors.primary),
        ),
        const SizedBox(height: 2),
        Text(
          'Noter ${widget.appointment.doctor.name}',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ],
    );
  }
}
