import '../entities/company_vacancies.dart';
import '../entities/vacante.dart';

/// Contrato de vacantes que la capa de presentación conoce.
/// La implementación concreta vive en data/repositories/.
abstract class VacanteRepository {
  /// Lista vacantes activas. Soporta filtros opcionales.
  Future<List<Vacante>> listarVacantes({
    String? ubicacion,
    String? categoria,
    String? query,
    int offset = 0,
    int limit = 20,
  });

  Future<CompanyVacancies> listarVacantesEmpresa({
    VacanteEstado? estado,
    int offset = 0,
    int limit = 20,
  });

  /// Destaca una vacante en el feed principal (⭐ Featured Job).
  Future<bool> destacarVacante(String vacanteId);

  /// Obtiene una vacante por su ID.
  Future<Vacante> getVacante(String id);

  /// Publica una nueva vacante. Requiere sesión de empresa.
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
  });

  /// Actualiza los datos de una vacante existente. Requiere sesión de empresa dueña.
  Future<Vacante> actualizarVacante({
    required String id,
    required String titulo,
    required String descripcion,
    required List<String> requisitos,
    required String ubicacion,
    required String categoria,
    double? salarioMin,
    double? salarioMax,
  });

  /// Cambia el estado de una vacante (activa / pausada / cerrada).
  Future<Vacante> cambiarEstadoVacante(String id, VacanteEstado estado);

  /// Elimina una vacante creada por esta empresa.
  Future<void> eliminarVacante(String id);
}
