import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/queue_status.dart';
import '../services/queue_service.dart';

class QueueProvider extends ChangeNotifier {
  final QueueService _service;

  QueueProvider({QueueService? service}) : _service = service ?? QueueService();

  QueueStatus? _status;
  String? _error;
  int _session = 0;
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _hasLoaded = false;

  QueueStatus? get status => _status;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> refresh() async {
    if (_isRefreshing) return;
    final session = _session;
    _isRefreshing = true;
    // Le spinner plein écran n'apparaît qu'au tout premier chargement :
    // les rafraîchissements automatiques ne doivent pas faire clignoter l'écran.
    if (!_hasLoaded) _isLoading = true;
    _error = null;

    try {
      final value = await _service.getMyQueue();
      if (session != _session) return;
      _status = value;
      _hasLoaded = true;
    } on ApiException catch (e) {
      if (session != _session) return;
      _error = e.message;
    } catch (_) {
      if (session != _session) return;
      _error = 'Impossible de joindre le serveur';
    } finally {
      if (session == _session) {
        _isLoading = false;
        _isRefreshing = false;
        notifyListeners();
      }
    }
  }

  /// Lance l'exception : c'est l'écran qui affiche le message.
  Future<void> checkIn(int appointmentId) async {
    final session = _session;
    final status = await _service.checkIn(appointmentId);
    if (session != _session) return;
    _status = status;
    _hasLoaded = true;
    _error = null;
    notifyListeners();
  }

  void clear() {
    _session++;
    _status = null;
    _error = null;
    _isLoading = false;
    _isRefreshing = false;
    _hasLoaded = false;
    notifyListeners();
  }
}