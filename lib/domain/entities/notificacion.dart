/// Entidad de dominio — Notificación del usuario
class Notificacion {
  final String id;
  final String tipo;
  final String mensaje;
  final bool leido;
  final DateTime creadoEn;
  final Map<String, dynamic>? metadata;

  const Notificacion({
    required this.id,
    required this.tipo,
    required this.mensaje,
    required this.leido,
    required this.creadoEn,
    this.metadata,
  });

  /// Crea una copia con campos modificados
  Notificacion copyWith({bool? leido, Map<String, dynamic>? metadata}) => Notificacion(
        id: id,
        tipo: tipo,
        mensaje: mensaje,
        leido: leido ?? this.leido,
        creadoEn: creadoEn,
        metadata: metadata ?? this.metadata,
      );
}
