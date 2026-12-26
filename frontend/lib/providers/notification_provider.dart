import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _service;

  NotificationProvider({NotificationService? service})
      : _service = service ?? NotificationService();
  static const _pollInterval = Duration(seconds: 30);

  List<AppNotification> _items = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _error;
  Timer? _timer;
  int _session = 0; // change à chaque clear() : ignore les réponses trop tardives

  List<AppNotification> get items => _items;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Lance le rafraîchissement automatique du badge (sans effet s'il tourne déjà).
  void startPolling() {
    if (_timer != null) return;
    refreshCount();
    _timer = Timer.periodic(_pollInterval, (_) => refreshCount());
  }

  Future<void> refreshCount() async {
    final session = _session;
    try {
      final count = await _service.getUnreadCount();
      if (session != _session) return;
      if (count != _unreadCount) {
        _unreadCount = count;
        notifyListeners();
      }
    } catch (_) {
      // Le badge n'est pas critique : on garde l'ancienne valeur.
    }
  }

  Future<void> load() async {
    final session = _session;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await _service.getNotifications();
      final count = await _service.getUnreadCount();
      if (session != _session) return;
      _items = page.items;
      _unreadCount = count;
    } on ApiException catch (e) {
      if (session != _session) return;
      _error = e.message;
    } catch (_) {
      if (session != _session) return;
      _error = 'Impossible de joindre le serveur';
    } finally {
      if (session == _session) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> markRead(AppNotification notification) async {
    if (notification.isRead) return;
    final session = _session;
    try {
      final updated = await _service.markRead(notification.id);
      if (session != _session) return;
      final i = _items.indexWhere((n) => n.id == notification.id);
      if (i != -1) _items[i] = updated;
      if (_unreadCount > 0) _unreadCount--;
      notifyListeners();
    } catch (_) {
      // Pas grave : l'avis restera "non lu" jusqu'au prochain rafraîchissement.
    }
  }

  Future<void> markAllRead() async {
    try {
      await _service.markAllRead();
      await load();
    } on ApiException catch (e) {
      _error = e.message;
      notifyListeners();
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
      notifyListeners();
    }
  }

  /// À appeler à la déconnexion : le compteur d'un utilisateur ne doit
  /// jamais s'afficher chez le suivant.
  void clear() {
    _timer?.cancel();
    _timer = null;
    _session++;
    _items = [];
    _unreadCount = 0;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}