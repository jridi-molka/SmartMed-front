import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/star_rating.dart';
import '../../widgets/state_message.dart';
import '../../widgets/tunisian_motifs.dart';

class AdminReviewsPage extends StatefulWidget {
  const AdminReviewsPage({super.key});

  @override
  State<AdminReviewsPage> createState() => _AdminReviewsPageState();
}

class _AdminReviewsPageState extends State<AdminReviewsPage> {
  final _service = AdminService();

  List<AdminReview> _items = [];
  int _total = 0;
  bool _loading = true;
  String? _error;
  bool? _hidden = false; // false = visibles, true = masqués, null = tous
  int _requestId = 0; // ignore les réponses devenues trop anciennes

  static const _filters = {false: 'Visibles', true: 'Masqués', null: 'Tous'};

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
      final page = await _service.getReviews(hidden: _hidden, limit: 50);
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

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _hide(AdminReview review) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReasonDialog(),
    );
    if (reason == null) return;
    await _apply(review, true, reason);
  }

  Future<void> _apply(AdminReview review, bool hidden, String? reason) async {
    try {
      final updated =
          await _service.setReviewHidden(review.id, hidden, reason: reason);
      if (!mounted) return;
      setState(() {
        final i = _items.indexWhere((r) => r.id == review.id);
        if (i == -1) return;
        if (_hidden == null) {
          _items[i] = updated; // filtre "Tous" : l'avis reste dans la liste
        } else {
          _items.removeAt(i); // sinon il change de liste
          _total--;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      _snack(e.message);
    } catch (_) {
      if (!mounted) return;
      _snack('Impossible de joindre le serveur');
    }
  }

  String _sentimentLabel(String? s) => switch (s) {
        'positive' => 'Positif',
        'negative' => 'Négatif',
        'neutral' => 'Neutre',
        _ => 'Non analysé',
      };

  String _date(DateTime d) {
    final local = d.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  Widget _buildItem(AdminReview r) {
    const small = TextStyle(fontSize: 12, color: AppColors.muted);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AvatarCircle(icon: Icons.person, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.patientName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text('Médecin n°${r.doctorId}', style: small),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(_date(r.createdAt), style: small),
            ],
          ),
          const SizedBox(height: 12),
          StarRating(value: r.rating, size: 20),
          const SizedBox(height: 8),
          Text(r.comment ?? 'Aucun commentaire'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _tag('IA : ${_sentimentLabel(r.sentiment)}'),
              if (r.contradiction)
                _tag(
                  'À vérifier : l\'IA contredit la note',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.amber,
                  background: AppColors.amberSoft,
                ),
              for (final t in r.themes) _tag(t),
            ],
          ),
          if (r.hidden && r.hiddenReason != null) ...[
            const SizedBox(height: 10),
            Text(
              'Masqué : ${r.hiddenReason}',
              style: const TextStyle(fontSize: 12, color: AppColors.coral),
            ),
          ],
          const SizedBox(height: 12),
          const StudDivider(),
          Align(
            alignment: Alignment.centerRight,
            child: r.hidden
                ? TextButton(
                    onPressed: () => _apply(r, false, null),
                    child: const Text('Réafficher'),
                  )
                : TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.coral,
                    ),
                    onPressed: () => _hide(r),
                    child: const Text('Masquer'),
                  ),
          ),
        ],
      ),
    );
  }

  /// Petite étiquette arrondie ; un texte long passe à la ligne.
  Widget _tag(
    String text, {
    IconData? icon,
    Color color = AppColors.primary,
    Color background = AppColors.primarySoft,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return StateMessage.error(_error!, onRetry: _load);
    }
    if (_items.isEmpty) {
      return const StateMessage(
        icon: Icons.rate_review_outlined,
        title: 'Aucun avis',
        subtitle: 'Aucun avis ne correspond à ce filtre.',
      );
    }
    return MaxWidth(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (context, i) => _buildItem(_items[i]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          HeroHeader(
            title: 'Avis',
            subtitle: '$_total avis',
            illustration: const HeroIcon(icon: Icons.rate_review),
          ),
          MaxWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
              child: Row(
                children: [
                  for (final e in _filters.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _hidden == e.key,
                        onSelected: (_) {
                          setState(() => _hidden = e.key);
                          _load();
                        },
                      ),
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

/// Boîte de dialogue : le motif est obligatoire pour masquer un avis.
class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog();

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _valid => _controller.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true, // évite un débordement quand le clavier est ouvert
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      icon: const Center(
        child: AvatarCircle(
          icon: Icons.visibility_off_outlined,
          size: 64,
          color: AppColors.coral,
          background: AppColors.coralSoft,
        ),
      ),
      title: const Text(
        'Masquer cet avis ?',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Le patient sera prévenu. Le motif est obligatoire.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 255,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Motif'),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            backgroundColor: AppColors.coral,
          ),
          onPressed:
              _valid ? () => Navigator.pop(context, _controller.text.trim()) : null,
          child: const Text('Masquer'),
        ),
      ],
    );
  }
}