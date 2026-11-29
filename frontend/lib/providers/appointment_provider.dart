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
  bool _isLoading = false;

  List<Appointment> get upcoming => _upcoming;
  List<Appointment> get past => _past;
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _isLoading = true;
    _error = null;

    try {
      final results = await Future.wait([
        _service.getMyAppointments('upcoming'),
        _service.getMyAppointments('past'),
      ]);
      _upcoming = results[0];
      _past = results[1];
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Lance l'exception au lieu de la garder : c'est l'écran qui affiche le message.
  Future<void> cancel(int appointmentId) async {
    await _service.cancel(appointmentId);
    await load();
  }

  void clear() {
    _upcoming = [];
    _past = [];
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}