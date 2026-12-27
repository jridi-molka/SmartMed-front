import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/appointment.dart';
import '../services/appointment_service.dart';

class AppointmentProvider extends ChangeNotifier {
  final AppointmentService _service;

  AppointmentProvider({AppointmentService? service})
      : _service = service ?? AppointmentService();

  List<Appointment> _upcoming = [];
  List<Appointment> _past = [];
  String? _error;
  int _session = 0;
  bool _isLoading = false;

  List<Appointment> get upcoming => _upcoming;
  List<Appointment> get past => _past;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    final session = _session;
    _isLoading = true;
    _error = null;

    try {
      final results = await Future.wait([
        _service.getMyAppointments('upcoming'),
        _service.getMyAppointments('past'),
      ]);
      if (session != _session) return;
      _upcoming = results[0];
      _past = results[1];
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

  /// Lance l'exception au lieu de la garder : c'est l'écran qui affiche le message.
  Future<void> cancel(int appointmentId) async {
    final session = _session;
    await _service.cancel(appointmentId);
    if (session != _session) return;
    await load();
  }

  void clear() {
    _session++;
    _upcoming = [];
    _past = [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}