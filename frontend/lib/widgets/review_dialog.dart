import 'package:flutter/material.dart';
import '../models/appointment.dart';
import '../services/review_service.dart';
import 'star_rating.dart';
import '../core/network/api_exception.dart';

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
    setState(() { _isSaving = true; _error = null; });
    try {
      final text = _comment.text.trim();
      await _service.create(widget.appointment.id, _rating, text.isEmpty ? null : text);
      if (mounted) Navigator.pop(context, true);   // true = avis publié
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Noter ${widget.appointment.doctor.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StarRating(value: _rating, size: 36,
              onChanged: (v) => setState(() => _rating = v)),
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
            Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          // désactivé tant qu'aucune étoile n'est choisie, ou pendant l'envoi
          onPressed: _rating == 0 || _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Publier'),
        ),
      ],
    );
  }
}