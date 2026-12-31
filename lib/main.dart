import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/transit_provider.dart';
import 'screens/splash_screen.dart';
import 'services/demo_backend_service.dart';
import 'services/firebase_backend_service.dart';
import 'services/transit_backend_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final TransitBackendService backend = await _initializeBackend();
  runApp(MyTransportApp(backend: backend));
}

/// Attempts to initialize Firebase (when `google-services.json` or
/// `firebase_options.dart` is present). Falls back cleanly to
/// [DemoBackendService] so the app remains immediately testable offline.
Future<TransitBackendService> _initializeBackend() async {
  try {
    await Firebase.initializeApp();
    return FirebaseBackendService();
  } catch (e) {
    debugPrint(
      'Firebase not configured yet ($e). Running myTransport in Local Demo Mode.',
    );
    return DemoBackendService();
  }
}

class MyTransportApp extends StatelessWidget {
  final TransitBackendService backend;

  const MyTransportApp({super.key, required this.backend});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(backend: backend),
        ),
        ChangeNotifierProvider(
          create: (_) => TransitProvider(backend: backend),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'myTransport',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeProvider.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
