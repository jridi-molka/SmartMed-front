import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class UserProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  int _session = 0;
  User? _user;
  String? _error;
  bool _isLoading = false;

  User? get user => _user;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> loadUser() async {
    if (_user != null) return;

    final session = _session;
    _isLoading = true;
    _error = null;

    try {
      final user = await _authService.getMe();
      if (session != _session) return;
      _user = user;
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

  Future<void> updateProfile({String? name, String? password}) async {
    final session = _session;
    final user = await _authService.updateMe(name: name, password: password);
    if (session != _session) return;
    _user = user;
    notifyListeners();
  }

  void clear() {
    _session++;
    _user = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}