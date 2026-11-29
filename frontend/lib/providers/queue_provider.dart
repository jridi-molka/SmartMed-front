import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/queue_status.dart';
import '../services/queue_service.dart';

class QueueProvider extends ChangeNotifier {
  final QueueService _service;

  QueueProvider({QueueService? service}) : _service = service ?? QueueService();

  QueueStatus? _status;
  String? _error;
  bool _isLoading = false;
  bool _isRefreshing = false;
  bool _hasLoaded = false;

  QueueStatus? get status => _status;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> refresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    // Le spinner plein écran n'apparaît qu'au tout premier chargement :
    // les rafraîchissements automatiques ne doivent pas faire clignoter l'écran.
    if (!_hasLoaded) _isLoading = true;
    _error = null;

    try {
      _status = await _service.getMyQueue();
      _hasLoaded = true;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
    } finally {
      _isLoading = false;
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// Lance l'exception : c'est l'écran qui affiche le message.
  Future<void> checkIn(int appointmentId) async {
    _status = await _service.checkIn(appointmentId);
    _hasLoaded = true;
    _error = null;
    notifyListeners();
  }

  void clear() {
    _status = null;
    _error = null;
    _isLoading = false;
    _isRefreshing = false;
    _hasLoaded = false;
    notifyListeners();
  }
}