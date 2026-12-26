import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../models/doctor.dart';
import '../services/doctor_service.dart';

class DoctorProvider extends ChangeNotifier {
  final DoctorService _service = DoctorService();

  List<Doctor> _items = [];
  int _total = 0;
  bool _isLoading = false;
  String? _error;

  List<String> _specialties = [];

  String _name = '';
  String? _specialty;
  String? _city;
  double? _minRating; // Sprint 4 : null = toutes les notes
  String _sort = 'name'; // 'name' = A→Z, '-name' = Z→A, 'rating' = mieux notés

  // Numéro de la dernière recherche : sert à ignorer les réponses "en retard".
  int _requestId = 0;

  List<Doctor> get items => _items;
  int get total => _total;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<String> get specialties => _specialties;
  String get name => _name;
  String? get specialty => _specialty;
  String? get city => _city;
  double? get minRating => _minRating;
  String get sort => _sort;
  bool get hasFilters =>
      _name.isNotEmpty ||
      _specialty != null ||
      _city != null ||
      _minRating != null ||
      _sort != 'name';
  bool get hasMore => _items.length < _total;

  Future<void> loadSpecialties() async {
    try {
      _specialties = await _service.getSpecialties();
      notifyListeners();
    } catch (_) {
      // Les puces de spécialités sont un confort : on ignore l'erreur.
    }
  }

  void setName(String value) => _name = value;

  Future<void> setSpecialty(String? value) {
    _specialty = value;
    return search();
  }

  Future<void> setCity(String? value) {
    _city = value;
    return search();
  }

  /// Sprint 4 : note minimale (null = toutes les notes).
  Future<void> setMinRating(double? value) {
    _minRating = value;
    return search();
  }

  Future<void> setSort(String value) {
    _sort = value;
    return search();
  }

  Future<void> clearFilters() {
    _specialty = null;
    _city = null;
    _minRating = null;
    _sort = 'name';
    _name = '';
    return search();
  }
    /// Vide tout à la déconnexion : le compte suivant repart de zéro.
  void clear() {
    _requestId++; // ignore une réponse encore en route
    _items = [];
    _total = 0;
    _name = '';
    _specialty = null;
    _city = null;
    _minRating = null;
    _sort = 'name';
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
  /// Nouvelle recherche depuis le début (page 1).
  Future<void> search() async {
    final id = ++_requestId;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final page = await _service.getDoctors(
        name: _name,
        specialty: _specialty,
        city: _city,
        minRating: _minRating,
        sort: _sort,
      );
      if (id != _requestId) return; // une recherche plus récente a pris le relais
      _items = page.items;
      _total = page.total;
    } on ApiException catch (e) {
      if (id != _requestId) return;
      _error = e.message;
    } catch (_) {
      if (id != _requestId) return;
      _error = 'Impossible de joindre le serveur';
    } finally {
      if (id == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Page suivante, ajoutée à la fin de la liste.
  Future<void> loadMore() async {
    if (_isLoading || !hasMore) return;
    final id = _requestId;
    _isLoading = true;
    notifyListeners();

    try {
      final page = await _service.getDoctors(
        name: _name,
        specialty: _specialty,
        city: _city,
        minRating: _minRating,
        sort: _sort,
        skip: _items.length,
      );
      if (id != _requestId) return;
      _items = [..._items, ...page.items];
      _total = page.total;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Impossible de joindre le serveur';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
