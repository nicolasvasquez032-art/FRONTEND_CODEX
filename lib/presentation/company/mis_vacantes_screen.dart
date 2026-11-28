import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/vacantes_provider.dart';
import '../../domain/entities/vacante.dart';
import '../job_detail/job_detail_screen.dart';
import 'candidatos_vacante_screen.dart';
import 'publicar_vacante_screen.dart';
import 'package:animate_do/animate_do.dart';
import '../shared/widgets/bouncy_tap.dart';
import '../shared/widgets/shimmer_cards.dart';
import 'package:liquid_pull_to_refresh/liquid_pull_to_refresh.dart';
import '../shared/providers/locale_provider.dart';
import '../shared/widgets/app_toast.dart';
import '../shared/widgets/glass_card.dart';

class MisVacantesScreen extends StatefulWidget {
  const MisVacantesScreen({super.key});

  @override
  State<MisVacantesScreen> createState() => _MisVacantesScreenState();
}

class _MisVacantesScreenState extends State<MisVacantesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<VacantesProvider>().loadCompanyJobs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vacantesProvider = context.watch<VacantesProvider>();
    final misVacantes = vacantesProvider.companyJobs;
    final isEs = context.watch<LocaleProvider>().isSpanish;

    return Scaffold(
      backgroundColor: kBg,
      body: LiquidPullToRefresh(
        color: kBlue,
        backgroundColor: Colors.white,
        animSpeedFactor: 2.0,
        showChildOpacityTransition: false,
        onRefresh: vacantesProvider.loadCompanyJobs,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: _buildDashboardHeader(vacantesProvider),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 16),
            ),
            SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    for (final (state, label) in [
                      (null, isEs ? 'Todas' : 'All'),
                      (VacanteEstado.activa, isEs ? 'Activas' : 'Active'),
                      (VacanteEstado.pausada, isEs ? 'Pausadas' : 'Paused'),
                      (VacanteEstado.cerrada, isEs ? 'Cerradas' : 'Closed'),
                      (VacanteEstado.bloqueada, isEs ? 'Bloqueadas' : 'Blocked'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: vacantesProvider.companyFilter == state,
                          onSelected: (_) => vacantesProvider.filterCompanyJobs(state),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (vacantesProvider.companyLoading && misVacantes.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: VacanteShimmerCard(),
                    ),
                    childCount: 3,
                  ),
                ),
              )
            else if (misVacantes.isEmpty && vacantesProvider.companyError == null)
              SliverToBoxAdapter(
                child: vacantesProvider.companyFilter == null
                    ? _buildEmptyState()
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text(isEs ? 'No hay vacantes con este estado' : 'No jobs with this status')),
                      ),
              )
            else if (misVacantes.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    isEs ? 'Tus vacantes' : 'Your jobs',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kNavy),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: misVacantes.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final v = misVacantes[index];
                    return _VacanteCard(key: ValueKey(v.id), vacante: v);
                  },
                ),
              ),
            ],
            if (vacantesProvider.companyError != null || vacantesProvider.companyHasMore)
              SliverToBoxAdapter(
                child: Center(
                  child: Column(
                    children: [
                      if (vacantesProvider.companyError != null)
                        Text(isEs ? 'No se pudieron cargar las vacantes.' : 'Could not load jobs.'),
                      TextButton(
                        onPressed: vacantesProvider.companyLoading ? null : () {
                          vacantesProvider.loadCompanyJobs(more: misVacantes.isNotEmpty && vacantesProvider.companyHasMore);
                        },
                        child: Text(vacantesProvider.companyError != null
                            ? (isEs ? 'Reintentar' : 'Retry')
                            : (isEs ? 'Cargar más' : 'Load more')),
                      ),
                    ],
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: 100), // Padding para el BottomNavBar
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHeader(VacantesProvider provider) {
    final isEs = context.watch<LocaleProvider>().isSpanish;
    final isPremium = context.watch<AuthProvider>().session?.isEffectivelyPremium == true;
    final summary = provider.companySummary;
    final activas = summary?.active;
    final totalCandidatos = summary?.totalApplications;
    final average = summary?.averageMatch;
    final matchScoreStr = average == null ? '—' : '${average.round()}%';

    return SizedBox(
      height: 360,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Fondo azul premium con curvas (o dorado/obsidiana en modo premium)
          Container(
            height: 260,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: isPremium
                  ? kPremiumBannerGradient
                  : const LinearGradient(
                      colors: [Color(0xFF0F172A), Color(0xFF1E3A8A)], // Slate 900 a Blue 900
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
            child: Stack(
              children: [
                // Decoraciones de fondo (círculos tenues)
                Positioned(
                  top: -50,
                  right: -50,
                  child: Container(width: 200, height: 200, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05))),
                ),
                Positioned(
                  bottom: -30,
                  left: -30,
                  child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05))),
                ),
                // Contenido textual
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          FadeInDown(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      isEs ? 'RECURSOS HUMANOS' : 'HUMAN RESOURCES',
                                      style: TextStyle(
                                        color: isPremium ? kGoldLight : Colors.blueAccent.shade100,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    if (isPremium) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: kGold.withValues(alpha: 0.2),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: kGoldLight.withValues(alpha: 0.4)),
                                        ),
                                        child: const Text(
                                          'PRO',
                                          style: TextStyle(color: kGoldLight, fontSize: 9, fontWeight: FontWeight.w900),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text('Dashboard', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                              ],
                            ),
                          ),
                          FadeInDown(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: isPremium ? kGold.withValues(alpha: 0.4) : Colors.white.withValues(alpha: 0.2)),
                              ),
                              child: IconButton(
                                icon: Icon(Icons.sync, color: isPremium ? kGoldLight : Colors.white),
                                onPressed: () => context.read<VacantesProvider>().loadCompanyJobs(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      FadeInDown(
                        delay: const Duration(milliseconds: 100),
                        child: Text(
                          isEs
                              ? 'Aquí tienes un resumen del rendimiento\nde tus publicaciones activas.'
                              : 'Here is a performance summary\nof your active job listings.', 
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13, height: 1.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Tarjetas Flotantes superpuestas
          Positioned(
            top: 200, // Empieza antes de que termine el fondo azul
            left: 0,
            right: 0,
            child: SizedBox(
              height: 148, // Altura optimizada para evitar cualquier overflow vertical
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                clipBehavior: Clip.none,
                children: [
                  FadeInUp(delay: const Duration(milliseconds: 200), child: _buildStatCard(isEs ? 'Activas' : 'Active', activas?.toString() ?? '—', Icons.work, Colors.blueAccent, isPremium: isPremium)),
                  const SizedBox(width: 16),
                  FadeInUp(delay: const Duration(milliseconds: 300), child: _buildStatCard(isEs ? 'Candidatos' : 'Candidates', totalCandidatos?.toString() ?? '—', Icons.people, const Color(0xFF10B981), isPremium: isPremium)),
                  const SizedBox(width: 16),
                  FadeInUp(delay: const Duration(milliseconds: 400), child: _buildStatCard(isEs ? 'Match Score' : 'Match Score', matchScoreStr, Icons.auto_awesome, const Color(0xFFF59E0B), isPremium: isPremium)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color, {bool isPremium = false}) {
    return GlassCard(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: 24,
      customBorder: isPremium
          ? Border.all(color: kGold.withValues(alpha: 0.4), width: 1.2)
          : null,
      customShadows: [
        BoxShadow(
          color: isPremium ? kGold.withValues(alpha: 0.15) : color.withValues(alpha: 0.12),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isPremium ? kGold.withValues(alpha: 0.15) : color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: isPremium ? kGoldLight : color, size: 20),
              ),
              Icon(Icons.trending_up, color: isPremium ? kGold : color.withValues(alpha: 0.5), size: 18),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: isPremium ? kGoldLight : kNavy,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(fontSize: 12, color: kMuted, fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isEs = context.watch<LocaleProvider>().isSpanish;
    return Center(
      child: FadeInUp(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.business_center_outlined, size: 64, color: kMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(
              isEs ? 'Aún no has publicado vacantes' : 'You have not posted any vacancies yet',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kNavy),
            ),
            const SizedBox(height: 8),
            Text(
              isEs
                  ? 'Ve a la pestaña "Publicar" para\nempezar a atraer talento.'
                  : 'Go to the "Post" tab to\nstart attracting talent.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _VacanteCard extends StatefulWidget {
  final Vacante vacante;
  const _VacanteCard({super.key, required this.vacante});

  @override
  State<_VacanteCard> createState() => _VacanteCardState();
}

class _VacanteCardState extends State<_VacanteCard> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.8).animate(CurvedAnimation(parent: _animController, curve: Curves.easeIn));
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _descripcionLimpia(bool isEs) {
    return widget.vacante
        .descripcionLocalized(isEs)
        .replaceAll(RegExp(r'\n\n\*Salario expresado en [A-Z]{3}\*'), '');
  }

  Future<void> _handleDelete(bool isEs) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEs ? 'Eliminar Vacante' : 'Delete Vacancy'),
        content: Text(isEs
            ? '¿Estás seguro de que deseas eliminar esta vacante de forma permanente?'
            : 'Are you sure you want to permanently delete this vacancy?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isEs ? 'Cancelar' : 'Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            child: Text(isEs ? 'Eliminar' : 'Delete', style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final provider = context.read<VacantesProvider>();
      
      // Reproduce la animación de salida
      await _animController.forward();
      
      final ok = await provider.eliminarVacante(widget.vacante.id);
      
      if (mounted) {
        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(isEs ? 'Vacante eliminada' : 'Vacancy deleted'),
            backgroundColor: Colors.redAccent,
          ));
        } else {
          // Revertimos la animación si falla
          _animController.reverse();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(provider.error ?? (isEs ? 'Error al eliminar vacante' : 'Error deleting vacancy')),
          ));
        }
      }
    }
  }

  Future<void> _handleDestacar(bool isEs) async {
    final success = await context.read<VacantesProvider>().destacarVacante(widget.vacante.id);
    if (!mounted) return;
    if (success) {
      AppToast.success(
        context,
        isEs
            ? '⭐ ¡Vacante destacada! Ahora aparece al inicio del feed.'
            : '⭐ Job featured! It now appears at the top of the feed.',
      );
    } else {
      AppToast.info(
        context,
        isEs ? 'La vacante ya se encuentra destacada' : 'Job is already featured',
      );
    }
  }

  Future<void> _handleEditar() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PublicarVacanteScreen(vacanteEditar: widget.vacante),
      ),
    );
  }

  Future<void> _handleCambiarEstado(VacanteEstado nuevoEstado, bool isEs) async {
    if (nuevoEstado == VacanteEstado.cerrada) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isEs ? 'Cerrar Vacante' : 'Close Vacancy'),
          content: Text(
            isEs
                ? '¿Deseas cerrar esta vacante? Dejará de recibir nuevas postulaciones.'
                : 'Do you want to close this vacancy? It will stop accepting applications.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(isEs ? 'Cancelar' : 'Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                isEs ? 'Cerrar vacante' : 'Close vacancy',
                style: const TextStyle(color: Colors.orange),
              ),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
    }

    final provider = context.read<VacantesProvider>();
    final ok = await provider.cambiarEstadoVacante(widget.vacante.id, nuevoEstado);
    if (!mounted) return;
    if (ok) {
      final statusMsg = switch (nuevoEstado) {
        VacanteEstado.activa => isEs ? 'Vacante reactivada' : 'Vacancy reactivated',
        VacanteEstado.pausada => isEs ? 'Vacante pausada' : 'Vacancy paused',
        VacanteEstado.cerrada => isEs ? 'Vacante cerrada' : 'Vacancy closed',
        VacanteEstado.bloqueada => isEs ? 'Vacante bloqueada' : 'Vacancy blocked',
      };
      AppToast.success(context, statusMsg);
    } else {
      AppToast.error(
        context,
        provider.error ?? (isEs ? 'No se pudo cambiar el estado' : 'Could not change status'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEs = context.watch<LocaleProvider>().isSpanish;
    final isPremium = context.watch<AuthProvider>().session?.isEffectivelyPremium == true;
    final bool isActiva = widget.vacante.estado == VacanteEstado.activa;
    
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        borderRadius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: kButtonGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: kBlue.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))],
                  ),
                  child: const Icon(Icons.business_center, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.vacante.tituloLocalized(isEs),
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kNavy, height: 1.2),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.vacante.categoriaLocalized(isEs) ?? (isEs ? 'Sin categoría' : 'Uncategorized'),
                        style: const TextStyle(fontSize: 12, color: kBlue, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (widget.vacante.esDestacada) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kGoldLight.withValues(alpha: 0.6)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star_rounded, color: kGold, size: 12),
                        SizedBox(width: 3),
                        Text(
                          'DESTACADA',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: kGoldDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (isActiva ? Colors.green : Colors.orange).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: (isActiva ? Colors.green : Colors.orange).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActiva ? Colors.green : Colors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        widget.vacante.estado.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: isActiva ? Colors.green : Colors.orange,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _handleDestacar(isEs),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: widget.vacante.esDestacada
                          ? kGold.withValues(alpha: 0.18)
                          : Colors.amber.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.vacante.esDestacada ? Icons.star_rounded : Icons.star_border_rounded,
                      color: kGold,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (widget.vacante.estado != VacanteEstado.bloqueada)
                  PopupMenuButton<String>(
                    tooltip: isEs ? 'Opciones' : 'Options',
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: kBlue.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.more_vert_rounded, color: kNavy, size: 18),
                    ),
                    onSelected: (value) {
                      switch (value) {
                        case 'edit':
                          _handleEditar();
                        case 'pause':
                          _handleCambiarEstado(VacanteEstado.pausada, isEs);
                        case 'activate':
                          _handleCambiarEstado(VacanteEstado.activa, isEs);
                        case 'close':
                          _handleCambiarEstado(VacanteEstado.cerrada, isEs);
                        case 'delete':
                          _handleDelete(isEs);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18, color: kBlue),
                            const SizedBox(width: 10),
                            Text(isEs ? 'Editar vacante' : 'Edit vacancy'),
                          ],
                        ),
                      ),
                      if (widget.vacante.estado == VacanteEstado.activa)
                        PopupMenuItem<String>(
                          value: 'pause',
                          child: Row(
                            children: [
                              const Icon(Icons.pause_circle_outline, size: 18, color: Colors.orange),
                              const SizedBox(width: 10),
                              Text(isEs ? 'Pausar vacante' : 'Pause vacancy'),
                            ],
                          ),
                        )
                      else if (widget.vacante.estado == VacanteEstado.pausada ||
                          widget.vacante.estado == VacanteEstado.cerrada)
                        PopupMenuItem<String>(
                          value: 'activate',
                          child: Row(
                            children: [
                              const Icon(Icons.play_circle_outline, size: 18, color: Colors.green),
                              const SizedBox(width: 10),
                              Text(isEs ? 'Reactivar vacante' : 'Reactivate vacancy'),
                            ],
                          ),
                        ),
                      if (widget.vacante.estado != VacanteEstado.cerrada)
                        PopupMenuItem<String>(
                          value: 'close',
                          child: Row(
                            children: [
                              const Icon(Icons.lock_outline, size: 18, color: kMuted),
                              const SizedBox(width: 10),
                              Text(isEs ? 'Cerrar vacante' : 'Close vacancy'),
                            ],
                          ),
                        ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                            const SizedBox(width: 10),
                            Text(
                              isEs ? 'Eliminar vacante' : 'Delete vacancy',
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _handleDelete(isEs),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                    ),
                  ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: kLine, height: 1),
          ),
          Text(
            _descripcionLimpia(isEs),
            style: const TextStyle(fontSize: 13, color: kMuted, height: 1.4),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(6)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: kNavy),
                    const SizedBox(width: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: Text(
                        widget.vacante.ubicacionLocalized(isEs),
                        style: const TextStyle(fontSize: 11, color: kNavy, fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.monetization_on_outlined, size: 16, color: kBlue),
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      widget.vacante.salarioDisplayLocalized(isEs),
                      style: const TextStyle(fontSize: 13, color: kNavy, fontWeight: FontWeight.w800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 1,
                child: BouncyTap(
                  onPressed: () {
                    Navigator.push(
                      context, 
                      MaterialPageRoute(builder: (_) => JobDetailScreen(vacante: widget.vacante))
                    );
                  },
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: null,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side: BorderSide(
                          color: isPremium ? kGold : kBlue.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isEs ? 'Detalle' : 'Preview',
                          style: TextStyle(
                            color: isPremium ? kGoldDark : kBlue,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: BouncyTap(
                  onPressed: () {
                    Navigator.push(
                      context, 
                      MaterialPageRoute(builder: (_) => CandidatosVacanteScreen(vacante: widget.vacante))
                    );
                  },
                  child: SizedBox(
                    height: 44,
                    child: Container(
                      decoration: isPremium
                          ? BoxDecoration(
                              gradient: kPremiumGoldButtonGradient,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: kGold.withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            )
                          : null,
                      child: FilledButton(
                        onPressed: null,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: isPremium ? Colors.transparent : kBlue,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          disabledBackgroundColor: isPremium ? Colors.transparent : kBlue,
                          disabledForegroundColor: Colors.white,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isEs ? 'Ver Candidatos' : 'Candidates',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                                child: Text(
                                  '${widget.vacante.totalPostulaciones}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ));
  }
}
