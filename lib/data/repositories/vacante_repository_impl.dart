import '../../core/network/api_client.dart';
import '../../domain/entities/vacante.dart';
import '../../domain/entities/company_vacancies.dart';
import '../../domain/repositories/vacante_repository.dart';
import '../models/vacante_model.dart';

class VacanteRepositoryImpl implements VacanteRepository {
  final ApiClient _api;

  VacanteRepositoryImpl(this._api);

  @override
  Future<List<Vacante>> listarVacantes({
    String? ubicacion,
    String? categoria,
    String? query,
    int offset = 0,
    int limit = 20,
  }) async {
    final params = <String, String>{
      if (offset != 0) 'offset': offset.toString(),
      if (limit != 20) 'limit': limit.toString(),
    };
    if (ubicacion != null && ubicacion.isNotEmpty) params['ubicacion'] = ubicacion;
    if (categoria != null && categoria.isNotEmpty) params['categoria'] = categoria;
    if (query != null && query.isNotEmpty) params['q'] = query;

    final raw = await _api.getList(
      '/vacantes',
      auth: true,
      queryParams: params.isNotEmpty ? params : null,
    );

    return raw
        .map((e) => VacanteModel.fromJson(e as Map<String, dynamic>).toEntity())
        .toList();
  }

  @override
  Future<CompanyVacancies> listarVacantesEmpresa({
    VacanteEstado? estado,
    int offset = 0,
    int limit = 20,
  }) async {
    final data = await _api.get('/vacantes/empresa/me', auth: true, queryParams: {
      if (estado != null) 'estado': estado.name,
      'offset': offset.toString(),
      'limit': limit.toString(),
    });
    final counts = data['counts'] as Map<String, dynamic>;
    return CompanyVacancies(
      items: (data['items'] as List)
          .map((item) => VacanteModel.fromJson(item as Map<String, dynamic>).toEntity())
          .toList(),
      counts: {
        for (final state in VacanteEstado.values) state: (counts[state.name] as int?) ?? 0,
      },
      totalApplications: data['total_applications'] as int,
      averageMatch: (data['average_match'] as num?)?.toDouble(),
      activeLimit: data['active_limit'] as int?,
    );
  }

  @override
  Future<bool> destacarVacante(String vacanteId) async {
    try {
      await _api.post('/vacantes/$vacanteId/destacar', {}, auth: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Vacante> getVacante(String id) async {
    final raw = await _api.get('/vacantes/$id', auth: true);
    return VacanteModel.fromJson(raw).toEntity();
  }

  @override
  Future<Vacante> publicarVacante({
    required String titulo,
    required String descripcion,
    required List<String> requisitos,
    required String ubicacion,
    required String categoria,
    double? salarioMin,
    double? salarioMax,
    double? latitud,
    double? longitud,
  }) async {
    final response = await _api.post(
      '/vacantes',
      {
        'titulo': titulo,
        'descripcion': descripcion,
        'requisitos': requisitos,
        'ubicacion': ubicacion,
        'categoria': categoria,
        'salario_min': ?salarioMin,
        'salario_max': ?salarioMax,
        'latitud': ?latitud,
        'longitud': ?longitud,
      },
      auth: true,
    );
    return VacanteModel.fromJson(response).toEntity();
  }

  @override
  Future<Vacante> actualizarVacante({
    required String id,
    required String titulo,
    required String descripcion,
    required List<String> requisitos,
    required String ubicacion,
    required String categoria,
    double? salarioMin,
    double? salarioMax,
  }) async {
    final response = await _api.put(
      '/vacantes/$id',
      {
        'titulo': titulo,
        'descripcion': descripcion,
        'requisitos': requisitos,
        'ubicacion': ubicacion,
        'categoria': categoria,
        'salario_min': ?salarioMin,
        'salario_max': ?salarioMax,
      },
    );
    return VacanteModel.fromJson(response).toEntity();
  }

  @override
  Future<Vacante> cambiarEstadoVacante(String id, VacanteEstado estado) async {
    final response = await _api.patch(
      '/vacantes/$id/estado',
      {'estado': estado.name},
    );
    return VacanteModel.fromJson(response).toEntity();
  }

  @override
  Future<void> eliminarVacante(String id) async {
    await _api.delete('/vacantes/$id', auth: true);
  }
}
