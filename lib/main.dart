import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'config.dart';
import 'firebase_backend.dart';
import 'firebase_options.dart';
import 'screens/auth_screens.dart';
import 'screens/customer_screens.dart';
import 'screens/employee/employee_shell.dart';
import 'screens/manager/manager_shell.dart';
import 'screens/owner_screens.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final firebaseActive = useFirebase && !kIsWeb;
  if (firebaseActive) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  runApp(
    ChangeNotifierProvider(
      create: (_) =>
          AppState(backend: firebaseActive ? FirestoreBackend() : null),
      child: const FreshFoldApp(),
    ),
  );
}

class FreshFoldApp extends StatelessWidget {
  const FreshFoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FreshFold',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: ThemeMode.system,
      home: const Root(),
    );
  }
}

/// Shows the loading page, then the login page or the correct home screen
/// for the signed-in role.
class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_ready || !state.ready) return const SplashScreen();
    if (!state.isLoggedIn) return const LoginScreen();
    if (state.isOwner) return const OwnerShell();
    if (state.isManager) return const ManagerShell();
    if (state.isEmployee) return const EmployeeShell();
    return const CustomerShell();
  }
}