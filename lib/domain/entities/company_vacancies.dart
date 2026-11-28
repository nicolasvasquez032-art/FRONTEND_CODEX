import 'vacante.dart';

class CompanyVacancies {
  final List<Vacante> items;
  final Map<VacanteEstado, int> counts;
  final int totalApplications;
  final double? averageMatch;
  final int? activeLimit;

  const CompanyVacancies({
    required this.items,
    required this.counts,
    required this.totalApplications,
    this.averageMatch,
    this.activeLimit,
  });

  int get total => counts.values.fold(0, (sum, count) => sum + count);
  int get active => counts[VacanteEstado.activa] ?? 0;
  bool get canPublish => activeLimit == null || active < activeLimit!;
}
