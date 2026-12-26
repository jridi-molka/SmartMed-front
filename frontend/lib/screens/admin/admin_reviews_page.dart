import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../widgets/state_message.dart';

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
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= r.rating ? Icons.star : Icons.star_border,
                  size: 18,
                  color: Colors.amber,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.patientName,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(_date(r.createdAt), style: textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          Text('Médecin n°${r.doctorId}', style: textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(r.comment ?? 'Aucun commentaire'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Chip(
                label: Text('IA : ${_sentimentLabel(r.sentiment)}'),
                visualDensity: VisualDensity.compact,
              ),
              if (r.contradiction)
                const Chip(
                  avatar: Icon(Icons.warning_amber_rounded, size: 18),
                  label: Text('À vérifier : l\'IA contredit la note'),
                  visualDensity: VisualDensity.compact,
                ),
              for (final t in r.themes)
                Chip(label: Text(t), visualDensity: VisualDensity.compact),
            ],
          ),
          if (r.hidden && r.hiddenReason != null) ...[
            const SizedBox(height: 8),
            Text('Masqué : ${r.hiddenReason}', style: textTheme.bodySmall),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: r.hidden
                ? TextButton(
                    onPressed: () => _apply(r, false, null),
                    child: const Text('Réafficher'),
                  )
                : TextButton(
                    onPressed: () => _hide(r),
                    child: const Text('Masquer'),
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
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) => _buildItem(_items[i]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Avis')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('$_total avis'),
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
      title: const Text('Masquer cet avis ?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Le patient sera prévenu. Le motif est obligatoire.'),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        TextButton(
          onPressed:
              _valid ? () => Navigator.pop(context, _controller.text.trim()) : null,
          child: const Text('Masquer'),
        ),
      ],
    );
  }
}