import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talentmatch/core/network/api_client.dart';
import 'package:talentmatch/data/models/notificacion_model.dart';
import 'package:talentmatch/data/models/postulacion_model.dart';
import 'package:talentmatch/data/models/recomendacion_model.dart';
import 'package:talentmatch/data/models/vacante_model.dart';
import 'package:talentmatch/domain/entities/admin_metrics.dart';
import 'package:talentmatch/domain/entities/company_vacancies.dart';
import 'package:talentmatch/domain/entities/notificacion.dart';
import 'package:talentmatch/domain/entities/postulacion.dart';
import 'package:talentmatch/domain/entities/profile.dart';
import 'package:talentmatch/domain/entities/user_session.dart';
import 'package:talentmatch/domain/entities/vacante.dart';
import 'package:talentmatch/domain/repositories/admin_repository.dart';
import 'package:talentmatch/domain/repositories/auth_repository.dart';
import 'package:talentmatch/domain/repositories/notificacion_repository.dart';
import 'package:talentmatch/domain/repositories/perfil_repository.dart';
import 'package:talentmatch/domain/repositories/postulacion_repository.dart';
import 'package:talentmatch/domain/repositories/vacante_repository.dart';
import 'package:talentmatch/l10n/app_localizations.dart';
import 'package:talentmatch/presentation/admin/admin_dashboard_screen.dart';
import 'package:talentmatch/presentation/chat/chat_screen.dart';
import 'package:talentmatch/presentation/company/candidato_detail_screen.dart';
import 'package:talentmatch/presentation/company/mis_vacantes_screen.dart';
import 'package:talentmatch/presentation/company/publicar_vacante_screen.dart';
import 'package:talentmatch/presentation/home/models/display_job.dart';
import 'package:talentmatch/presentation/profile/notifications_screen.dart';
import 'package:talentmatch/presentation/profile/profile_screen.dart';
import 'package:talentmatch/presentation/shared/providers/admin_provider.dart';
import 'package:talentmatch/presentation/shared/providers/auth_provider.dart';
import 'package:talentmatch/presentation/shared/providers/chat_provider.dart';
import 'package:talentmatch/presentation/shared/providers/locale_provider.dart';
import 'package:talentmatch/presentation/shared/providers/notificaciones_provider.dart';
import 'package:talentmatch/presentation/shared/providers/perfil_provider.dart';
import 'package:talentmatch/presentation/shared/providers/postulaciones_provider.dart';
import 'package:talentmatch/presentation/shared/providers/vacantes_provider.dart';

class _TestAuthRepo implements AuthRepository {
  UserSession? sessionToRestore;
  String? resetRequestedEmail;

  @override
  Future<UserSession> handleSocialAuthToken({
    required String token,
    required String refreshToken,
    bool isNewUser = false,
  }) =>
      throw UnimplementedError();

  @override
  Future<UserSession> login({required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<UserSession> loginWithSocial({
    required String provider,
    String? token,
    String? email,
    String? fullName,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<void> registerCandidate({
    required String email,
    required String password,
    required String fullName,
    List<String> skills = const [],
    int experienceYears = 0,
    String? location,
    String? education,
  }) async {}

  @override
  Future<void> registerCompany({
    required String email,
    required String password,
    String? nombre,
  }) async {}

  @override
  Future<void> requestPasswordReset(String email) async {
    resetRequestedEmail = email;
  }

  @override
  Future<UserSession?> restoreSession() async => sessionToRestore;
}

class _TestVacanteRepo implements VacanteRepository {
  List<Vacante> companyItems = [];
  Vacante? updatedVacante;
  VacanteEstado? changedState;
  String? changedStateId;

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
    updatedVacante = Vacante(
      id: id,
      empresaId: 'emp-1',
      empresaNombre: 'Acme Corp',
      titulo: titulo,
      descripcion: descripcion,
      requisitos: requisitos,
      ubicacion: ubicacion,
      categoria: categoria,
      estado: VacanteEstado.activa,
      salarioMin: salarioMin,
      salarioMax: salarioMax,
      creadoEn: DateTime.now(),
    );
    return updatedVacante!;
  }

  @override
  Future<Vacante> cambiarEstadoVacante(String id, VacanteEstado estado) async {
    changedStateId = id;
    changedState = estado;
    return Vacante(
      id: id,
      empresaId: 'emp-1',
      titulo: 'Flutter Dev',
      descripcion: 'Desc',
      requisitos: const ['Flutter'],
      ubicacion: 'Remoto',
      estado: estado,
      creadoEn: DateTime.now(),
    );
  }

  @override
  Future<bool> destacarVacante(String vacanteId) async => true;

  @override
  Future<void> eliminarVacante(String id) async {}

  @override
  Future<Vacante> getVacante(String id) => throw UnimplementedError();

  @override
  Future<List<Vacante>> listarVacantes({
    String? ubicacion,
    String? categoria,
    String? query,
    int offset = 0,
    int limit = 20,
  }) async =>
      [];

  @override
  Future<CompanyVacancies> listarVacantesEmpresa({
    VacanteEstado? estado,
    int offset = 0,
    int limit = 20,
  }) async =>
      CompanyVacancies(
        items: companyItems,
        counts: {VacanteEstado.activa: companyItems.length},
        totalApplications: 0,
      );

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
  }) =>
      throw UnimplementedError();
}

class _TestPostulacionRepo implements PostulacionRepository {
  List<Postulacion> items = [];
  String? lastCargarCandidateId;
  String? lastChangedId;
  PostulacionEstado? lastChangedEstado;
  ApiException? errorToThrow;

  @override
  Future<Postulacion> cambiarEstado(String postulacionId, PostulacionEstado estado) async {
    if (errorToThrow != null) throw errorToThrow!;
    lastChangedId = postulacionId;
    lastChangedEstado = estado;
    return Postulacion(
      id: postulacionId,
      candidatoId: 'cand-1',
      vacanteId: 'vac-1',
      estado: estado,
      fecha: DateTime.now(),
    );
  }

  @override
  Future<void> cancelarPostulacion(String postulacionId) async {}

  @override
  Future<List<Postulacion>> listarMisPostulaciones(String candidatoId) async {
    lastCargarCandidateId = candidatoId;
    return items;
  }

  @override
  Future<List<Postulacion>> listarPostulacionesVacante(String vacanteId) async => [];

  @override
  Future<Postulacion> postularse({
    required String candidatoId,
    required String vacanteId,
  }) =>
      throw UnimplementedError();
}

class _TestPerfilRepo implements PerfilRepository {
  Profile profile = const Profile(
    id: 'prof-123',
    userId: 'user-123',
    fullName: 'Sofía Martínez',
    skills: ['Flutter', 'Python'],
    experienceYears: 3,
    location: 'Bogotá',
    education: 'Ingeniería',
    aboutMe: 'Ingeniera móvil',
    jobTitle: 'Mobile Developer',
  );

  @override
  Future<Profile> getMiPerfil() async => profile;

  @override
  Future<Profile> getPerfil(String profileId) async => profile;

  @override
  Future<Profile> updatePerfil({
    required String profileId,
    required String fullName,
    required List<String> skills,
    required int experienceYears,
    String? location,
    String? education,
    String? phone,
    String? portfolioUrl,
    String? aboutMe,
    String? jobTitle,
  }) async =>
      profile;

  @override
  Future<String> uploadCv({
    required String profileId,
    required List<int> fileBytes,
    required String fileName,
    required String mimeType,
  }) async =>
      'cv';
}

class _TestNotifRepo implements NotificacionRepository {
  List<Notificacion> items = [];

  @override
  Future<List<Notificacion>> getNotificaciones(
    String usuarioId, {
    int limit = 50,
    int offset = 0,
  }) async =>
      items;

  @override
  Future<void> marcarLeida(String notificacionId) async {}

  @override
  Future<void> registrarToken(String token, {String? dispositivoInfo}) async {}
}

class _TestAdminRepo implements AdminRepository {
  String? lastModId;
  String? lastModEstado;
  final List<Vacante> list = [
    Vacante(
      id: 'v-act',
      empresaId: 'e1',
      titulo: 'Backend Dev',
      descripcion: 'API',
      requisitos: const ['Python'],
      ubicacion: 'Bogotá',
      estado: VacanteEstado.activa,
      creadoEn: DateTime(2026, 1, 1),
    ),
    Vacante(
      id: 'v-blk',
      empresaId: 'e2',
      titulo: 'Vacante Reportada',
      descripcion: 'Spam',
      requisitos: const ['Test'],
      ubicacion: 'Cali',
      estado: VacanteEstado.bloqueada,
      creadoEn: DateTime(2026, 1, 2),
    ),
  ];

  @override
  Future<AdminMetrics> getMetricas() async => const AdminMetrics(
        totalCandidatos: 10,
        totalVacantesActivas: 1,
        totalPostulaciones: 5,
      );

  @override
  Future<List<Vacante>> getTodasVacantes() async => list;

  @override
  Future<Vacante> moderarVacante(String vacanteId, String nuevoEstado) async {
    lastModId = vacanteId;
    lastModEstado = nuevoEstado;
    return list.first.copyWith(estado: VacanteEstado.bloqueada);
  }
}

class _FakeChatProvider extends ChatProvider {
  final List<ChatRoomItem> _seededRooms;

  _FakeChatProvider(this._seededRooms);

  @override
  List<ChatRoomItem> get rooms => _seededRooms;

  @override
  Future<void> loadRooms() async {}

  @override
  Future<void> loadMessages(String roomId) async {}

  @override
  void connect(String userId, String token) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'selected_language_code': 'es'});
  });

  group('Fix #2 - Requisitos splitting', () {
    test('splitRequisitos separa por coma, salto de línea, viñeta y elimina duplicados', () {
      final result = PublicarVacanteScreen.splitRequisitos(
        ' Python, FastAPI\nDocker ; python • PostgreSQL, , ',
      );
      expect(result, ['Python', 'FastAPI', 'Docker', 'PostgreSQL']);
    });

    testWidgets('PublicarVacanteScreen en modo edición prellena y llama actualizarVacante',
        (tester) async {
      final vacRepo = _TestVacanteRepo();
      final vacProvider = VacantesProvider(vacRepo);
      final vacante = Vacante(
        id: 'vac-99',
        empresaId: 'emp-1',
        titulo: 'Backend Python',
        descripcion: 'Construir APIs',
        requisitos: const ['Python', 'FastAPI', 'SQL'],
        ubicacion: 'Bogotá',
        categoria: 'Tecnología',
        estado: VacanteEstado.activa,
        salarioMin: 4000000,
        salarioMax: 6000000,
        creadoEn: DateTime.now(),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<VacantesProvider>.value(
          value: vacProvider,
          child: MaterialApp(
            home: PublicarVacanteScreen(vacanteEditar: vacante),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Editar vacante'), findsOneWidget);
      final reqField = find.widgetWithText(TextFormField, 'Python, FastAPI, SQL');
      expect(reqField, findsOneWidget);

      await tester.ensureVisible(reqField);
      await tester.enterText(
        reqField,
        'Python, FastAPI\nDocker',
      );
      final submitBtn = find.text('Guardar Cambios');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(vacRepo.updatedVacante, isNotNull);
      expect(vacRepo.updatedVacante!.requisitos, ['Python', 'FastAPI', 'Docker']);
    });
  });

  group('Fix #3 - Modelos, providers y pantallas con acciones y datos reales', () {
    test('VacanteModel y PostulacionModel mapean empresa_nombre y candidato_about_me', () {
      final v = VacanteModel.fromJson({
        'id': 'v1',
        'empresa_id': 'e1',
        'empresa_nombre': 'Nubank',
        'titulo': 'Staff Engineer',
        'descripcion': 'Liderazgo técnico',
        'requisitos': ['Go'],
        'ubicacion': 'Remoto',
        'estado': 'activa',
        'creado_en': '2026-10-01T12:00:00Z',
      }).toEntity();
      expect(v.empresaNombre, 'Nubank');
      expect(v.empresaDisplayLocalized(true), 'Nubank');

      final display = DisplayJob.fromVacante(v: v, isEs: true);
      expect(display.company, 'Nubank');

      final rec = RecomendacionModel.fromJson({
        'vacante_id': 'v1',
        'titulo': 'Staff Engineer',
        'empresa_id': 'e1',
        'empresa_nombre': 'Rappi',
        'score_similitud': 0.9,
        'explicacion': 'Match',
      });
      expect(rec.empresaNombre, 'Rappi');

      final p = PostulacionModel.fromJson({
        'id': 'p1',
        'candidato_id': 'c1',
        'vacante_id': 'v1',
        'estado': 'postulado',
        'fecha': '2026-10-01T12:00:00Z',
        'candidato_about_me': 'Arquitecta Cloud con 6 años de experiencia.',
      }).toEntity();
      expect(p.candidatoAboutMe, 'Arquitecta Cloud con 6 años de experiencia.');
    });

    test('VacantesProvider.cambiarEstadoVacante y PostulacionesProvider.cambiarEstado funcionan',
        () async {
      final vacRepo = _TestVacanteRepo();
      final vacProvider = VacantesProvider(vacRepo);
      vacProvider.vacantes = [
        Vacante(
          id: 'v1',
          empresaId: 'e1',
          titulo: 'Flutter Dev',
          descripcion: 'Apps',
          requisitos: const ['Flutter'],
          ubicacion: 'Cali',
          estado: VacanteEstado.activa,
          creadoEn: DateTime.now(),
        ),
      ];

      final ok = await vacProvider.cambiarEstadoVacante('v1', VacanteEstado.pausada);
      expect(ok, isTrue);
      expect(vacRepo.changedState, VacanteEstado.pausada);
      expect(vacProvider.vacantes, isEmpty);

      final postRepo = _TestPostulacionRepo();
      final postProvider = PostulacionesProvider(postRepo);
      final updated = await postProvider.cambiarEstado(
        postulacionId: 'p-1',
        estado: PostulacionEstado.entrevista,
      );
      expect(updated, isNotNull);
      expect(updated!.estado, PostulacionEstado.entrevista);
      expect(postRepo.lastChangedEstado, PostulacionEstado.entrevista);

      postRepo.errorToThrow = const ApiException(422, 'Transición inválida');
      final failed = await postProvider.cambiarEstado(
        postulacionId: 'p-1',
        estado: PostulacionEstado.contratado,
      );
      expect(failed, isNull);
      expect(postProvider.error, 'Transición inválida');
    });

    testWidgets('CandidatoDetailScreen muestra about_me real y ejecuta Pasar a Entrevista y Descartar',
        (tester) async {
      final postRepo = _TestPostulacionRepo();
      final postProvider = PostulacionesProvider(postRepo);
      final authProvider = AuthProvider(_TestAuthRepo());
      final localeProvider = LocaleProvider();

      final candidato = <String, dynamic>{
        'id': 'post-77',
        'candidato_id': 'cand-77',
        'candidato_user_id': 'user-77',
        'nombre': 'Carlos Mendoza',
        'profesion': 'Arquitecto Cloud',
        'match': 91.0,
        'imagen': '',
        'skills': ['AWS', 'Kubernetes'],
        'estado': 'Postulado',
        'raw_estado': PostulacionEstado.postulado,
        'about_me': 'Arquitecto Cloud con 6 años diseñando plataformas Kubernetes.',
      };

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
            ChangeNotifierProvider<PostulacionesProvider>.value(value: postProvider),
          ],
          child: MaterialApp(
            home: CandidatoDetailScreen(candidato: candidato),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));

      expect(
        find.text('Arquitecto Cloud con 6 años diseñando plataformas Kubernetes.'),
        findsOneWidget,
      );
      expect(find.textContaining('Profesional con gran experiencia en el desarrollo'), findsNothing);

      await tester.tap(find.text('Pasar a Entrevista'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(postRepo.lastChangedId, 'post-77');
      expect(postRepo.lastChangedEstado, PostulacionEstado.entrevista);
      expect(find.text('Contratar'), findsOneWidget);

      await tester.tap(find.text('Descartar'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Descartar Candidato'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Descartar'));
      await tester.pump(const Duration(seconds: 4));
      expect(postRepo.lastChangedEstado, PostulacionEstado.rechazado);
    });

    testWidgets('MisVacantesScreen expone opciones para editar, pausar y cerrar vacante',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final vacanteSample = Vacante(
        id: 'vac-22',
        empresaId: 'emp-1',
        titulo: 'Flutter Lead',
        descripcion: 'Apps móviles',
        requisitos: const ['Flutter'],
        ubicacion: 'Bogotá',
        categoria: 'Tecnología',
        estado: VacanteEstado.activa,
        creadoEn: DateTime.now(),
      );

      final vacRepo2 = _TestVacanteRepo()..companyItems = [vacanteSample];
      final vacProv2 = VacantesProvider(vacRepo2);
      final authProv2 = AuthProvider(_TestAuthRepo());
      final localeProv2 = LocaleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<VacantesProvider>.value(value: vacProv2),
            ChangeNotifierProvider<AuthProvider>.value(value: authProv2),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProv2),
          ],
          child: const MaterialApp(home: MisVacantesScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Editar vacante'), findsOneWidget);
      expect(find.text('Pausar vacante'), findsOneWidget);
      expect(find.text('Cerrar vacante'), findsOneWidget);

      await tester.ensureVisible(find.text('Pausar vacante'));
      await tester.tap(find.text('Pausar vacante'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(vacRepo2.changedStateId, 'vac-22');
      expect(vacRepo2.changedState, VacanteEstado.pausada);
    });

    testWidgets('ProfileScreen usa profileId, métrica real de entrevistas y modales de Configuración/Ayuda',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authRepo = _TestAuthRepo()
        ..sessionToRestore = const UserSession(
          userId: 'user-123',
          profileId: 'prof-123',
          role: 'candidate',
          email: 'sofia@test.com',
        );
      final authProvider = AuthProvider(authRepo);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      final perfilProvider = PerfilProvider(_TestPerfilRepo());
      final postRepo = _TestPostulacionRepo()
        ..items = [
          Postulacion(
            id: 'p1',
            candidatoId: 'prof-123',
            vacanteId: 'v1',
            estado: PostulacionEstado.postulado,
            fecha: DateTime.now(),
          ),
          Postulacion(
            id: 'p2',
            candidatoId: 'prof-123',
            vacanteId: 'v2',
            estado: PostulacionEstado.entrevista,
            fecha: DateTime.now(),
          ),
          Postulacion(
            id: 'p3',
            candidatoId: 'prof-123',
            vacanteId: 'v3',
            estado: PostulacionEstado.rechazado,
            fecha: DateTime.now(),
          ),
        ];
      final postProvider = PostulacionesProvider(postRepo);
      final notifProvider = NotificacionesProvider(_TestNotifRepo());
      final chatProvider = ChatProvider();
      final localeProvider = LocaleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<PerfilProvider>.value(value: perfilProvider),
            ChangeNotifierProvider<PostulacionesProvider>.value(value: postProvider),
            ChangeNotifierProvider<NotificacionesProvider>.value(value: notifProvider),
            ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
          ],
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1800));

      expect(postRepo.lastCargarCandidateId, 'prof-123');
      expect(find.text('Entrevistas'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('9'), findsNothing); // Sin multiplicador artificial * 3

      final scrollable = find.byType(CustomScrollView);
      await tester.drag(scrollable, const Offset(0, -550));
      await tester.pump(const Duration(milliseconds: 300));

      final settingsTile = find.text('Configuración');
      await tester.ensureVisible(settingsTile);
      await tester.tap(settingsTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Restablecer contraseña'), findsOneWidget);

      await tester.tap(find.text('Restablecer contraseña'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(authRepo.resetRequestedEmail, 'sofia@test.com');

      final helpTile = find.text('Ayuda y Soporte');
      await tester.ensureVisible(helpTile);
      await tester.tap(helpTile);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('soporte@talentmatch.app'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('Bloque 1 restante - Metadata en notificaciones y estado Bloqueada en Admin', () {
    test('NotificacionModel mapea metadata estructurada y soporta ausencia', () {
      final withMeta = NotificacionModel.fromJson({
        'id': 'n1',
        'tipo': 'chat_mensaje',
        'mensaje': 'Tienes un mensaje nuevo',
        'leido': false,
        'creado_en': '2026-10-01T10:00:00Z',
        'metadata': {'room_id': 'room-42', 'sender_id': 'user-9'},
      }).toEntity();
      expect(withMeta.metadata, {'room_id': 'room-42', 'sender_id': 'user-9'});

      final withoutMeta = NotificacionModel.fromJson({
        'id': 'n2',
        'tipo': 'general',
        'mensaje': 'Hola',
        'leido': true,
        'creado_en': '2026-10-01T10:00:00Z',
      }).toEntity();
      expect(withoutMeta.metadata, isNull);
    });

    testWidgets('NotificationsScreen navega usando metadata room_id en lugar de adivinar',
        (tester) async {
      final authRepo = _TestAuthRepo()
        ..sessionToRestore = const UserSession(
          userId: 'user-1',
          profileId: 'prof-1',
          role: 'candidate',
          email: 'cand@test.com',
        );
      final authProvider = AuthProvider(authRepo);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });

      final notifRepo = _TestNotifRepo()
        ..items = [
          Notificacion(
            id: 'n-chat',
            tipo: 'chat_mensaje',
            mensaje: 'La empresa te ha enviado un mensaje.',
            leido: false,
            creadoEn: DateTime.now(),
            metadata: const {'room_id': 'room-exact-42'},
          ),
        ];
      final notifProvider = NotificacionesProvider(notifRepo);
      final chatProvider = _FakeChatProvider([
        ChatRoomItem(
          id: 'room-first-wrong',
          otherUserId: 'u-wrong',
          otherUserName: 'Empresa Errónea',
          otherUserRole: 'Empresa',
        ),
        ChatRoomItem(
          id: 'room-exact-42',
          otherUserId: 'u-real',
          otherUserName: 'Empresa Exacta S.A.',
          otherUserRole: 'Empresa',
        ),
      ]);
      final localeProvider = LocaleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<NotificacionesProvider>.value(value: notifProvider),
            ChangeNotifierProvider<ChatProvider>.value(value: chatProvider),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
          ],
          child: const MaterialApp(home: NotificationsScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text('La empresa te ha enviado un mensaje.'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final chatWidget = tester.widget<ChatScreen>(find.byType(ChatScreen));
      expect(chatWidget.roomId, 'room-exact-42');
      expect(chatWidget.otherUserName, 'Empresa Exacta S.A.');
    });

    testWidgets('AdminDashboardScreen muestra badge Bloqueada y permite Bloquear vacante',
        (tester) async {
      final adminRepo = _TestAdminRepo();
      final adminProvider = AdminProvider(adminRepo);
      final authProvider = AuthProvider(_TestAuthRepo());
      final localeProvider = LocaleProvider();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AdminProvider>.value(value: adminProvider),
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<LocaleProvider>.value(value: localeProvider),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Moderación'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Bloqueada'), findsOneWidget);
      expect(find.text('Bloquear'), findsOneWidget);

      await tester.tap(find.text('Bloquear'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(adminRepo.lastModId, 'v-act');
      expect(adminRepo.lastModEstado, 'bloqueada');
    });
  });
}
