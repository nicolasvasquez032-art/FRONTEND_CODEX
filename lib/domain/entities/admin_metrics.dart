class SectorDemanda {
  final String categoria;
  final int totalVacantes;

  const SectorDemanda({
    required this.categoria,
    required this.totalVacantes,
  });

  factory SectorDemanda.fromJson(Map<String, dynamic> json) {
    return SectorDemanda(
      categoria: (json['categoria'] ?? json['sector'] ?? 'General').toString(),
      totalVacantes: (json['total_vacantes'] ?? json['total'] ?? 0) as int,
    );
  }
}

enum AdminMetricSection { sectors, hiringTime, effectiveness }

class AdminMetrics {
  final int totalCandidatos;
  final int totalVacantesActivas;
  final int totalPostulaciones;
  final double? tiempoPromedioDias;
  final double? efectividadPorcentaje;
  final List<SectorDemanda> sectoresDemanda;
  final Set<AdminMetricSection> unavailable;

  const AdminMetrics({
    required this.totalCandidatos,
    required this.totalVacantesActivas,
    required this.totalPostulaciones,
    this.tiempoPromedioDias,
    this.efectividadPorcentaje,
    this.sectoresDemanda = const [],
    this.unavailable = const {},
  });

  AdminMetrics copyWith({
    int? totalCandidatos,
    int? totalVacantesActivas,
    int? totalPostulaciones,
    double? tiempoPromedioDias,
    double? efectividadPorcentaje,
    List<SectorDemanda>? sectoresDemanda,
    Set<AdminMetricSection>? unavailable,
  }) {
    return AdminMetrics(
      totalCandidatos: totalCandidatos ?? this.totalCandidatos,
      totalVacantesActivas: totalVacantesActivas ?? this.totalVacantesActivas,
      totalPostulaciones: totalPostulaciones ?? this.totalPostulaciones,
      tiempoPromedioDias: tiempoPromedioDias ?? this.tiempoPromedioDias,
      efectividadPorcentaje: efectividadPorcentaje ?? this.efectividadPorcentaje,
      sectoresDemanda: sectoresDemanda ?? this.sectoresDemanda,
      unavailable: unavailable ?? this.unavailable,
    );
  }
}
