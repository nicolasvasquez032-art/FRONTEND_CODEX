import '../entities/postulacion.dart';

/// Contrato de postulaciones que la capa de presentación conoce.
/// La implementación concreta vive en data/repositories/.
abstract class PostulacionRepository {
  /// Crea una nueva postulación.
  Future<Postulacion> postularse({
    required String candidatoId,
    required String vacanteId,
  });

  /// Lista las postulaciones del candidato autenticado.
  Future<List<Postulacion>> listarMisPostulaciones(String candidatoId);

  /// Lista las postulaciones de una vacante para la empresa.
  Future<List<Postulacion>> listarPostulacionesVacante(String vacanteId);

  /// Cambia el estado de una postulación (entrevista / rechazado / contratado).
  Future<Postulacion> cambiarEstado(String postulacionId, PostulacionEstado estado);

  /// Elimina (cancela) una postulación existente.
  Future<void> cancelarPostulacion(String postulacionId);
}
