import '../../core/utils/job_translation_helper.dart';

/// Recomendación de vacante generada por el motor semántico ML.
/// El [scoreSimilitud] viene como float 0.0–1.0 del backend.
class Recomendacion {
  final String vacanteId;
  final String titulo;
  final String empresaId;
  final String? empresaNombre;
  final double scoreSimilitud;
  final String explicacion;
  final String? descripcion;
  final List<String>? requisitos;
  final String? ubicacion;
  final String? categoria;
  final double? salarioMin;
  final double? salarioMax;

  const Recomendacion({
    required this.vacanteId,
    required this.titulo,
    required this.empresaId,
    this.empresaNombre,
    required this.scoreSimilitud,
    required this.explicacion,
    this.descripcion,
    this.requisitos,
    this.ubicacion,
    this.categoria,
    this.salarioMin,
    this.salarioMax,
  });

  /// Porcentaje de compatibilidad redondeado (0–100).
  int get scorePercent => (scoreSimilitud * 100).round();

  /// Texto de badge: "✦ 87% compatible contigo"
  String get badgeText => badgeTextLocalized(true);

  String badgeTextLocalized(bool isSpanish) =>
      isSpanish ? '✦ $scorePercent% compatible contigo' : '✦ $scorePercent% match for you';

  String tituloLocalized(bool isSpanish) =>
      JobTranslationHelper.translateTitle(titulo, isSpanish);

  String explicacionLocalized(bool isSpanish) =>
      JobTranslationHelper.translateExplanation(explicacion, isSpanish);
}

