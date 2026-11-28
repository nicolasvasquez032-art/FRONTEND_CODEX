import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_client.dart';
import '../../../data/models/vacante_model.dart';
import '../../../domain/entities/vacante.dart';
import '../../../domain/entities/company_vacancies.dart';
import '../../../domain/repositories/vacante_repository.dart';

enum VacantesStatus { initial, loading, loaded, error }

class VacantesProvider extends ChangeNotifier {
  final VacanteRepository _repo;

  VacantesProvider(this._repo);

  static const _pageSize = 20;
  int _requestId = 0;
  int _nextOffset = 0;
  bool _hasMore = false;
  Timer? _searchDebounce;
  bool loadingMore = false;
  bool get hasMore => _hasMore;

  static const _cacheKey = 'offline_vacantes_cache';

  VacantesStatus status = VacantesStatus.initial;
  List<Vacante> vacantes = [];
  String? error;
  bool loadingPub = false;
  bool isOffline = false;

  // Filtros activos
  String? _ubicacion;
  String? _categoria;
  String _query = '';
  String _loadedQuery = '';

  // Filtros locales interactivos
  String? _filtroCategoria;
  double? _filtroSalarioMin;

  String? get filtroCategoria => _filtroCategoria;
  double? get filtroSalarioMin => _filtroSalarioMin;

  List<Vacante> get filtered {
    var lista = vacantes;

    if (_filtroCategoria != null && _filtroCategoria!.trim().isNotEmpty) {
      final cat = _filtroCategoria!.trim().toLowerCase();
      lista = lista.where((v) => v.categoria?.toLowerCase() == cat).toList();
    }

    if (_filtroSalarioMin != null) {
      lista = lista.where((v) => (v.salarioMin ?? 0) >= _filtroSalarioMin!).toList();
    }

    if (_query.isNotEmpty && _loadedQuery != _query) {
      final q = _query.toLowerCase();
      lista = lista.where((v) {
        return v.titulo.toLowerCase().contains(q) ||
            v.ubicacion.toLowerCase().contains(q) ||
            (v.categoria?.toLowerCase().contains(q) ?? false) ||
            v.descripcion.toLowerCase().contains(q);
      }).toList();
    }
    return lista;
  }

  void setCategoriaFiltro(String? cat) {
    if (cat == null || cat.trim().isEmpty || _filtroCategoria == cat.trim()) {
      _filtroCategoria = null;
    } else {
      _filtroCategoria = cat.trim();
    }
    notifyListeners();
  }

  void setSalarioFiltro(double? min) {
    if (_filtroSalarioMin == min) {
      _filtroSalarioMin = null;
    } else {
      _filtroSalarioMin = min;
    }
    notifyListeners();
  }

  // ─────────────────────────────────────────────
  // Carga Offline-First y Persistencia de Caché
  // ─────────────────────────────────────────────

  Future<void> _loadCache(int requestId) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final cachedJson = sp.getString(_cacheKey);
      if (requestId == _requestId && cachedJson != null && cachedJson.isNotEmpty) {
        final decoded = jsonDecode(cachedJson) as List<dynamic>;
        final cachedVacantes = decoded
            .map((item) => VacanteModel.fromJson(item as Map<String, dynamic>).toEntity())
            .toList();
        if (cachedVacantes.isNotEmpty && vacantes.isEmpty) {
          vacantes = cachedVacantes;
          status = VacantesStatus.loaded;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> _saveCache(List<Vacante> list) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final listMap = list.map((v) => VacanteModel.fromEntity(v).toJson()).toList();
      await sp.setString(_cacheKey, jsonEncode(listMap));
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // Cargar vacantes (Offline-First)
  // ─────────────────────────────────────────────

  Future<void> cargar({String? ubicacion, String? categoria, String? query}) async {
    _searchDebounce?.cancel();
    final requestId = ++_requestId;
    _hasMore = false;
    loadingMore = false;
    _ubicacion = ubicacion;
    _categoria = categoria;
    if (query != null) _query = query;

    // 1. Carga inmediata desde caché si no hay filtros activos y la lista está vacía (0ms UI)
    if (_ubicacion == null && _categoria == null && _query.isEmpty && vacantes.isEmpty) {
      await _loadCache(requestId);
      if (requestId != _requestId) return;
    }

    if (vacantes.isEmpty) {
      status = VacantesStatus.loading;
      error = null;
      notifyListeners();
    }

    try {
      final fresh = await _repo.listarVacantes(
        ubicacion: _ubicacion,
        categoria: _categoria,
        query: _query.isNotEmpty ? _query : null,
      );
      if (requestId != _requestId) return;
      vacantes = fresh;
      _loadedQuery = _query;
      _nextOffset = fresh.length;
      _hasMore = fresh.length == _pageSize;
      status = VacantesStatus.loaded;
      error = null;
      isOffline = false;
      if (_ubicacion == null && _categoria == null && _query.isEmpty) {
        _saveCache(fresh);
      }
    } on ApiException catch (e) {
      if (requestId != _requestId) return;
      if (vacantes.isEmpty) {
        error = e.message;
        status = VacantesStatus.error;
      } else {
        isOffline = true;
      }
    } catch (_) {
      if (requestId != _requestId) return;
      if (vacantes.isEmpty) {
        error = 'Sin conexión. Verifica tu red.';
        status = VacantesStatus.error;
      } else {
        isOffline = true;
      }
    }
    notifyListeners();
  }

  Future<void> cargarMas() async {
    if (!hasMore || loadingMore) return;

    final requestId = _requestId;
    loadingMore = true;
    error = null;
    notifyListeners();
    try {
      final page = await _repo.listarVacantes(
        ubicacion: _ubicacion,
        categoria: _categoria,
        query: _query.isEmpty ? null : _query,
        offset: _nextOffset,
        limit: _pageSize,
      );
      if (requestId != _requestId) return;
      final ids = vacantes.map((v) => v.id).toSet();
      vacantes = [...vacantes, ...page.where((v) => ids.add(v.id))];
      _nextOffset += page.length;
      _hasMore = page.length == _pageSize;
      isOffline = false;
      if (_ubicacion == null && _categoria == null && _query.isEmpty) {
        _saveCache(vacantes);
      }
    } catch (e) {
      if (requestId != _requestId) return;
      error = e is ApiException ? e.message : 'Sin conexión. Verifica tu red.';
    } finally {
      if (requestId == _requestId) {
        loadingMore = false;
        notifyListeners();
      }
    }
  }

  CompanyVacancies? companySummary;
  List<Vacante> companyJobs = [];
  VacanteEstado? companyFilter;
  String? companyError;
  bool companyLoading = false;
  int _companyOffset = 0;
  int _companyRequest = 0;

  bool get companyHasMore {
    final summary = companySummary;
    if (summary == null) return false;
    final total = companyFilter == null ? summary.total : summary.counts[companyFilter] ?? 0;
    return _companyOffset < total;
  }

  void resetCompanyJobs() {
    ++_companyRequest;
    companySummary = null;
    companyJobs = [];
    companyFilter = null;
    companyError = null;
    companyLoading = false;
    _companyOffset = 0;
    notifyListeners();
  }

  Future<void> filterCompanyJobs(VacanteEstado? state) {
    if (state != companyFilter) {
      companyFilter = state;
      companyJobs = [];
      _companyOffset = 0;
    }
    return loadCompanyJobs();
  }

  Future<void> loadCompanyJobs({bool more = false}) async {
    if (more && (companyLoading || !companyHasMore)) return;
    final request = ++_companyRequest;
    final offset = more ? _companyOffset : 0;
    companyLoading = true;
    companyError = null;
    notifyListeners();
    try {
      final page = await _repo.listarVacantesEmpresa(
        estado: companyFilter, offset: offset, limit: _pageSize,
      );
      if (request != _companyRequest) return;
      final jobs = {for (final job in (more ? companyJobs : <Vacante>[])) job.id: job};
      for (final job in page.items) {
        jobs[job.id] = job;
      }
      companyJobs = jobs.values.toList();
      companySummary = page;
      _companyOffset = page.items.isEmpty
          ? (companyFilter == null ? page.total : page.counts[companyFilter] ?? 0)
          : offset + page.items.length;
    } catch (e) {
      if (request == _companyRequest) {
        companyError = e is ApiException ? e.message : 'No se pudieron cargar tus vacantes.';
      }
    } finally {
      if (request == _companyRequest) {
        companyLoading = false;
        notifyListeners();
      }
    }
  }

  Future<List<Vacante>> loadCompanyReport() async {
    final request = _companyRequest;
    final jobs = <String, Vacante>{};
    var offset = 0;
    while (true) {
      final page = await _repo.listarVacantesEmpresa(offset: offset, limit: 100);
      if (request != _companyRequest) throw StateError('La consulta cambió');
      for (final job in page.items) {
        jobs[job.id] = job;
      }
      offset += page.items.length;
      if (page.items.isEmpty || offset >= page.total) return jobs.values.toList();
    }
  }

  Future<Vacante?> getVacanteDetalle(String id) async {
    final idx = vacantes.indexWhere((v) => v.id == id);
    if (idx != -1 &&
        vacantes[idx].requisitos.isNotEmpty &&
        vacantes[idx].descripcion.isNotEmpty) {
      return vacantes[idx];
    }
    final cachedVacante = idx == -1 ? null : vacantes[idx];
    try {
      final vacante = await _repo.getVacante(id);
      final currentIndex = vacantes.indexWhere((v) => v.id == id);
      if (currentIndex != -1) {
        vacantes[currentIndex] = vacante;
        notifyListeners();
      }
      return vacante;
    } catch (_) {
      return cachedVacante;
    }
  }

  Future<bool> publicarVacante({
    required String titulo,
    required String descripcion,
    required List<String> requisitos,
    required String ubicacion,
    required String categoria,
    double? salarioMin,
    double? salarioMax,
  }) async {
    loadingPub = true;
    error = null;
    notifyListeners();

    try {
      final nuevaVacante = await _repo.publicarVacante(
        titulo: titulo,
        descripcion: descripcion,
        requisitos: requisitos,
        ubicacion: ubicacion,
        categoria: categoria,
        salarioMin: salarioMin,
        salarioMax: salarioMax,
      );
      vacantes.insert(0, nuevaVacante);
      if (companySummary != null) await loadCompanyJobs();
      loadingPub = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      loadingPub = false;
      notifyListeners();
      return false;
    } catch (_) {
      error = 'Sin conexión. Verifica tu red.';
      loadingPub = false;
      notifyListeners();
      return false;
    }
  }

  void _syncUpdatedVacante(Vacante updated) {
    final idx = vacantes.indexWhere((v) => v.id == updated.id);
    if (idx != -1) {
      if (updated.estado == VacanteEstado.activa) {
        vacantes[idx] = updated;
      } else {
        vacantes.removeAt(idx);
      }
    } else if (updated.estado == VacanteEstado.activa) {
      vacantes.insert(0, updated);
    }
    final cIdx = companyJobs.indexWhere((v) => v.id == updated.id);
    if (cIdx != -1) {
      companyJobs[cIdx] = updated;
    }
  }

  Future<bool> actualizarVacante({
    required String id,
    required String titulo,
    required String descripcion,
    required List<String> requisitos,
    required String ubicacion,
    required String categoria,
    double? salarioMin,
    double? salarioMax,
  }) async {
    loadingPub = true;
    error = null;
    notifyListeners();

    try {
      final updated = await _repo.actualizarVacante(
        id: id,
        titulo: titulo,
        descripcion: descripcion,
        requisitos: requisitos,
        ubicacion: ubicacion,
        categoria: categoria,
        salarioMin: salarioMin,
        salarioMax: salarioMax,
      );
      _syncUpdatedVacante(updated);
      if (companySummary != null) await loadCompanyJobs();
      loadingPub = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      loadingPub = false;
      notifyListeners();
      return false;
    } catch (_) {
      error = 'Sin conexión. Verifica tu red.';
      loadingPub = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> cambiarEstadoVacante(String id, VacanteEstado estado) async {
    error = null;
    try {
      final updated = await _repo.cambiarEstadoVacante(id, estado);
      _syncUpdatedVacante(updated);
      if (companySummary != null) await loadCompanyJobs();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      error = 'Error al cambiar el estado de la vacante.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> eliminarVacante(String id) async {
    try {
      await _repo.eliminarVacante(id);
      vacantes.removeWhere((v) => v.id == id);
      if (companySummary != null) await loadCompanyJobs();
      notifyListeners();
      return true;
    } catch (e) {
      error = e is ApiException ? e.message : 'Error al eliminar vacante.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> destacarVacante(String id) async {
    final success = await _repo.destacarVacante(id);
    if (success) {
      if (companySummary != null) await loadCompanyJobs();
      final idx = vacantes.indexWhere((v) => v.id == id);
      if (idx != -1) {
        vacantes[idx] = vacantes[idx].copyWith(esDestacada: true);
        notifyListeners();
      }
    }
    return success;
  }

  void setQuery(String q) {
    _query = q.trim();
    _searchDebounce?.cancel();
    ++_requestId;
    _hasMore = false;
    loadingMore = false;
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      cargar(ubicacion: _ubicacion, categoria: _categoria);
    });
    notifyListeners();
  }

  void clearQuery() => setQuery('');

  @override
  void dispose() {
    _searchDebounce?.cancel();
    ++_requestId;
    ++_companyRequest;
    super.dispose();
  }
}
