import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:animate_do/animate_do.dart';

import '../../core/constants/app_colors.dart';
import '../../domain/entities/postulacion.dart';
import '../../domain/entities/user_session.dart';
import '../../l10n/app_localizations.dart';
import '../shared/providers/auth_provider.dart';
import '../shared/providers/locale_provider.dart';
import '../shared/providers/perfil_provider.dart';
import '../shared/providers/postulaciones_provider.dart';
import 'cv_upload_widget.dart';
import 'edit_profile_screen.dart';
import '../legal/legal_screen.dart';
import '../shared/widgets/app_toast.dart';
import '../shared/widgets/glass_card.dart';
import '../shared/widgets/talentmatch_top_header.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _resolveCandidatoKey(UserSession? session) {
    final profileId = session?.profileId ?? '';
    if (profileId.isNotEmpty) return profileId;
    return session?.userId ?? '';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = context.read<AuthProvider>().session;
      context.read<PerfilProvider>().cargar(session?.profileId);
      final candidatoKey = _resolveCandidatoKey(session);
      if (candidatoKey.isNotEmpty) {
        context.read<PostulacionesProvider>().cargar(candidatoKey);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AuthProvider>().session;
    final pp = context.watch<PerfilProvider>();
    final pop = context.watch<PostulacionesProvider>();
    final l10n = AppLocalizations.of(context);
    final localeProvider = context.watch<LocaleProvider>();
    final isEs = localeProvider.locale.languageCode == 'es';

    int completeness = 20;
    if (pp.profile != null) {
      if (pp.profile!.skills.isNotEmpty) completeness += 30;
      if (pp.profile!.location?.isNotEmpty == true ||
          pp.profile!.education?.isNotEmpty == true) {
        completeness += 20;
      }
      if (pp.profile!.experienceYears > 0) completeness += 10;
      if (pp.profile!.cvText?.isNotEmpty == true) completeness += 20;
    }

    final initial = pp.profile?.initial ??
        (session?.email?.isNotEmpty == true
            ? session!.email![0].toUpperCase()
            : 'C');
    final name = pp.profile?.fullName ??
        (session?.email?.isNotEmpty == true
            ? session!.email!.split('@').first
            : l10n.profileTitle);

    return Scaffold(
      backgroundColor:
          Colors.transparent, // Background now handled by CandidateShell
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const TalentMatchTopHeader(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  final pp = context.read<PerfilProvider>();
                  final pop = context.read<PostulacionesProvider>();
                  final currentSession = context.read<AuthProvider>().session;
                  final candidatoKey = _resolveCandidatoKey(currentSession);
                  await pp.cargar(currentSession?.profileId);
                  if (candidatoKey.isNotEmpty) {
                    await pop.cargar(candidatoKey);
                  }
                },
                color: kBlue,
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            FadeInDown(
                              duration: const Duration(milliseconds: 600),
                              child: Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: kBlue.withValues(alpha: 0.15),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    color: kBlue,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FadeInUp(
                              delay: const Duration(milliseconds: 100),
                              duration: const Duration(milliseconds: 500),
                              child: Text(
                                name,
                                style: GoogleFonts.inter(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF0F172A),
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            FadeInUp(
                              delay: const Duration(milliseconds: 200),
                              duration: const Duration(milliseconds: 500),
                              child: Text(
                                l10n.profileCandidateRole,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                      sliver: SliverList(
                delegate: SliverChildListDelegate([
                  FadeInUp(
                    delay: const Duration(milliseconds: 300),
                    duration: const Duration(milliseconds: 500),
                    child: _BentoContainer(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatItem(
                            label: l10n.profileStatsCompleted,
                            value: completeness,
                            isPercent: true,
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: kNavy.withValues(alpha: 0.1),
                          ),
                          _StatItem(
                            label: l10n.profileStatsApplications,
                            value: pop.postulaciones.length,
                          ),
                          Container(
                            width: 1,
                            height: 40,
                            color: kNavy.withValues(alpha: 0.1),
                          ),
                          _StatItem(
                            label: l10n.profileStatsViews,
                            value: pop.postulaciones
                                .where((p) =>
                                    p.estado == PostulacionEstado.entrevista ||
                                    p.estado == PostulacionEstado.contratado)
                                .length,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (pp.status == PerfilStatus.loading)
                    const _ProfileSkeleton()
                  else if (pp.status == PerfilStatus.error)
                    _BentoContainer(
                      child: Column(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.red),
                          const SizedBox(height: 10),
                          Text(
                            pp.error ?? 'Error al cargar perfil',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: kNavy),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              context.read<PerfilProvider>().cargar();
                            },
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Reintentar'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: kBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    const FadeInUp(
                      delay: Duration(milliseconds: 400),
                      duration: Duration(milliseconds: 500),
                      child: _BentoContainer(child: CvUploadWidget()),
                    ),
                    const SizedBox(height: 20),
                    FadeInUp(
                      delay: const Duration(milliseconds: 500),
                      duration: const Duration(milliseconds: 500),
                      child: _BentoContainer(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _ActionTile(
                              icon: Icons.person_outline,
                              title: l10n.profilePersonalData,
                              subtitle: l10n.profilePersonalDataSubtitle,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(
                                      section: EditProfileSection.personal,
                                    ),
                                  ),
                                );
                              },
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.work_outline,
                              title: l10n.profileExperience,
                              subtitle: l10n.profileExperienceSubtitle,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(
                                      section: EditProfileSection.experience,
                                    ),
                                  ),
                                );
                              },
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.school_outlined,
                              title: l10n.profileEducation,
                              subtitle: l10n.profileEducationSubtitle,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(
                                      section: EditProfileSection.education,
                                    ),
                                  ),
                                );
                              },
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.star_border,
                              title: l10n.profileSkills,
                              subtitle: l10n.profileSkillsSubtitle,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const EditProfileScreen(
                                      section: EditProfileSection.skills,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeInUp(
                      delay: const Duration(milliseconds: 600),
                      duration: const Duration(milliseconds: 500),
                      child: _BentoContainer(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _ActionTile(
                              icon: Icons.language,
                              title: l10n.profileLanguage,
                              subtitle: isEs ? l10n.profileLanguageSpanish : l10n.profileLanguageEnglish,
                              onTap: () => _showLanguageDialog(context, localeProvider, l10n),
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.settings_outlined,
                              title: l10n.profileSettings,
                              onTap: () => _showSettingsSheet(context, localeProvider, l10n, session),
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.help_outline,
                              title: l10n.profileHelp,
                              onTap: () => _showHelpSheet(context, isEs),
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.gavel_outlined,
                              title: isEs ? 'Términos y Privacidad (Habeas Data)' : 'Terms & Privacy (Data Protection)',
                              subtitle: isEs ? 'Ley 1581 de 2012 y condiciones legales' : 'Statutory Law 1581 & legal terms',
                              onTap: () => LegalScreen.showModal(context),
                            ),
                            _Divider(),
                            _ActionTile(
                              icon: Icons.logout,
                              title: l10n.profileLogout,
                              isDestructive: true,
                              onTap: () async {
                                await context.read<AuthProvider>().logout();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, LocaleProvider localeProvider, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final currentCode = localeProvider.locale.languageCode;
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.language, color: kBlue, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.profileSelectLanguageTitle,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kNavy),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                leading: const Text('🇪🇸', style: TextStyle(fontSize: 26)),
                title: Text(
                  l10n.profileLanguageSpanish,
                  style: TextStyle(
                    fontWeight: currentCode == 'es' ? FontWeight.w800 : FontWeight.w500,
                    color: currentCode == 'es' ? kBlue : kNavy,
                  ),
                ),
                trailing: currentCode == 'es'
                    ? const Icon(Icons.check_circle, color: kBlue)
                    : const Icon(Icons.circle_outlined, color: Colors.grey),
                onTap: () {
                  localeProvider.setLocale(const Locale('es'));
                  Navigator.pop(ctx);
                },
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                leading: const Text('🇺🇸', style: TextStyle(fontSize: 26)),
                title: Text(
                  l10n.profileLanguageEnglish,
                  style: TextStyle(
                    fontWeight: currentCode == 'en' ? FontWeight.w800 : FontWeight.w500,
                    color: currentCode == 'en' ? kBlue : kNavy,
                  ),
                ),
                trailing: currentCode == 'en'
                    ? const Icon(Icons.check_circle, color: kBlue)
                    : const Icon(Icons.circle_outlined, color: Colors.grey),
                onTap: () {
                  localeProvider.setLocale(const Locale('en'));
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );
    },
  );
  }

  void _showSettingsSheet(
    BuildContext context,
    LocaleProvider localeProvider,
    AppLocalizations l10n,
    UserSession? session,
  ) {
    final isEs = localeProvider.isSpanish;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Icon(Icons.settings_outlined, color: kBlue, size: 24),
                    const SizedBox(width: 10),
                    Text(
                      l10n.profileSettings,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kNavy),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.language, color: kBlue),
                  title: Text(l10n.profileLanguage, style: const TextStyle(fontWeight: FontWeight.w600, color: kNavy)),
                  subtitle: Text(isEs ? l10n.profileLanguageSpanish : l10n.profileLanguageEnglish),
                  trailing: const Icon(Icons.chevron_right, color: kMuted),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showLanguageDialog(context, localeProvider, l10n);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.sync_rounded, color: kBlue),
                  title: Text(
                    isEs ? 'Sincronizar perfil y postulaciones' : 'Sync profile & applications',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: kNavy),
                  ),
                  subtitle: Text(
                    isEs ? 'Actualiza tus datos desde el servidor' : 'Refresh your data from server',
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final pp = context.read<PerfilProvider>();
                    final pop = context.read<PostulacionesProvider>();
                    final key = _resolveCandidatoKey(session);
                    await pp.cargar(session?.profileId);
                    if (key.isNotEmpty) await pop.cargar(key);
                    if (mounted) {
                      AppToast.success(
                        this.context,
                        isEs ? 'Datos sincronizados correctamente' : 'Data synced successfully',
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_reset_rounded, color: kBlue),
                  title: Text(
                    isEs ? 'Restablecer contraseña' : 'Reset password',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: kNavy),
                  ),
                  subtitle: Text(
                    session?.email ?? (isEs ? 'Enviar enlace al correo' : 'Send email reset link'),
                  ),
                  onTap: () async {
                    final email = session?.email?.trim() ?? '';
                    Navigator.pop(ctx);
                    if (email.isEmpty) {
                      AppToast.info(
                        this.context,
                        isEs ? 'Inicia sesión con tu correo para usar esta opción' : 'Sign in with your email to reset password',
                      );
                      return;
                    }
                    final auth = this.context.read<AuthProvider>();
                    final ok = await auth.requestPasswordReset(email);
                    if (mounted) {
                      if (ok) {
                        AppToast.success(
                          this.context,
                          isEs ? 'Enlace de recuperación enviado a $email' : 'Reset link sent to $email',
                        );
                      } else {
                        AppToast.error(
                          this.context,
                          auth.error ?? (isEs ? 'No se pudo enviar el correo' : 'Could not send reset email'),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  void _showHelpSheet(BuildContext context, bool isEs) {
    final faqs = isEs
        ? const [
            (
              '¿Cómo funciona el porcentaje de afinidad IA?',
              'Comparamos los embeddings semánticos de tu CV y habilidades frente a los requisitos técnicos de cada vacante para mostrar tu compatibilidad real.'
            ),
            (
              '¿Por qué no puedo postularme a una vacante?',
              'Debes cargar primero tu Hoja de Vida (PDF o texto) y contar con al menos 50% de compatibilidad técnica o semántica con la oferta.'
            ),
            (
              '¿Cómo sé si pasé a entrevista?',
              'Cuando la empresa cambia tu estado a En entrevista o te escribe por chat, recibirás una notificación y podrás verlo en la pestaña Postulaciones.'
            ),
          ]
        : const [
            (
              'How does AI match score work?',
              'We compare semantic embeddings of your resume and skills against each vacancy\'s requirements to calculate compatibility.'
            ),
            (
              'Why can\'t I apply to a job?',
              'You must upload your resume first and achieve at least 50% semantic or skill match with the job requirements.'
            ),
            (
              'How do I track interview progress?',
              'When the company advances your stage or messages you, your status updates automatically in the Applications tab.'
            ),
          ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 18),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.help_outline, color: kBlue, size: 24),
                      const SizedBox(width: 10),
                      Text(
                        isEs ? 'Ayuda y Soporte' : 'Help & Support',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kNavy),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...faqs.map(
                    (item) => ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text(
                        item.$1,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kNavy),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            item.$2,
                            style: const TextStyle(fontSize: 13, color: kMuted, height: 1.45),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 20),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.support_agent_rounded, color: kBlue),
                    title: Text(
                      isEs ? 'Contacto directo' : 'Support Email',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: kNavy),
                    ),
                    subtitle: const Text('soporte@talentmatch.app'),
                    trailing: TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: 'soporte@talentmatch.app'));
                        Navigator.pop(ctx);
                        AppToast.success(
                          this.context,
                          isEs ? 'Correo copiado al portapapeles' : 'Support email copied',
                        );
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: Text(isEs ? 'Copiar' : 'Copy'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BentoContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  const _BentoContainer({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderRadius: 24,
      padding: padding ?? const EdgeInsets.all(20),
      child: child,
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final int value;
  final bool isPercent;

  const _StatItem({
    required this.label,
    required this.value,
    this.isPercent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.toDouble()),
          duration: const Duration(milliseconds: 1500),
          curve: Curves.easeOutCubic,
          builder: (context, val, child) {
            return Text(
              '${val.toInt()}${isPercent ? '%' : ''}',
              style: GoogleFonts.inter(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: const Color(0xFF0F172A),
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: const Color(0xFF64748B),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.isDestructive = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Colors.red : kNavy;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDestructive
                    ? Colors.red.withValues(alpha: 0.1)
                    : kBlue.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isDestructive ? Colors.red : kBlue,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isDestructive ? Colors.red.withValues(alpha: 0.5) : kMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, indent: 66, color: kNavy.withValues(alpha: 0.05));
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.white.withValues(alpha: 0.5),
      highlightColor: Colors.white,
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }
}
