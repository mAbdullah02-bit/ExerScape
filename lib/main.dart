import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/app_config.dart';
import 'core/app_router.dart';
import 'core/app_strings.dart';
import 'core/app_theme.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/firebase/firebase_auth_repository.dart';
import 'repositories/firebase/firebase_user_data_repository.dart';
import 'repositories/mock/mock_auth_repository.dart';
import 'repositories/mock/mock_user_data_repository.dart';
import 'repositories/user_data_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  final backend = await _initBackend();
  runApp(ExerScapeApp(auth: backend.auth, data: backend.data));
}

/// Firebase by default; falls back to the in-memory mock if Firebase can't
/// start, so the demo never shows a blank screen.
Future<({AuthRepository auth, UserDataRepository data})> _initBackend() async {
  if (AppConfig.requestedBackend == BackendMode.firebase) {
    try {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
      // Offline-first: cache everything so history works without internet.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      AppConfig.activeBackend = BackendMode.firebase;
      return (
        auth: FirebaseAuthRepository() as AuthRepository,
        data: FirebaseUserDataRepository() as UserDataRepository,
      );
    } catch (e) {
      debugPrint('Firebase init failed, using mock backend: $e');
    }
  }
  AppConfig.activeBackend = BackendMode.mock;
  return (
    auth: MockAuthRepository() as AuthRepository,
    data: MockUserDataRepository() as UserDataRepository,
  );
}

class ExerScapeApp extends StatefulWidget {
  final AuthRepository auth;
  final UserDataRepository data;

  const ExerScapeApp({super.key, required this.auth, required this.data});

  @override
  State<ExerScapeApp> createState() => _ExerScapeAppState();
}

class _ExerScapeAppState extends State<ExerScapeApp> {
  late final AuthProvider _auth = AuthProvider(widget.auth, widget.data);
  late final GoRouter _router = AppRouter.create(_auth);

  @override
  void dispose() {
    _router.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProxyProvider<AuthProvider, AppProvider>(
          create: (_) => AppProvider(widget.data),
          update: (_, auth, app) => app!..bindUser(auth.user),
        ),
      ],
      child: MaterialApp.router(
        title: AppStrings.appName,
        theme: AppTheme.dark,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: _router,
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
