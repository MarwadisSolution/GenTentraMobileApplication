import 'package:flutter/material.dart';
import 'package:gen_tentra_mobile_application/Reusable%20Functions/offline_screen.dart';
import 'package:gen_tentra_mobile_application/Services/deep_link_service.dart';
import 'package:gen_tentra_mobile_application/splash_screen.dart';

import 'Drawer Tabs/Party/Tabs/Feed Tab/Offline/network_sync_manager.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  NetworkSyncManager.instance.start();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _offlineScreen = OfflineScreenController();

  @override
  void initState() {
    super.initState();
    _offlineScreen.start();
    DeepLinkService.instance.initialize(navigatorKey: navigatorKey);
  }

  @override
  void dispose() {
    _offlineScreen.dispose();
    DeepLinkService.instance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      builder: _offlineScreen.build,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: Color(0xFF666666).withValues(alpha: 0.6),
          onPrimary: Color(0xFFFF5875),
          secondary: Color(0xFF666666),
          onSecondary: Color(0xFF0C0C0C),
          error: Colors.red,
          onError: Color(0xFF0C0C0C),
          surface: Color(0xFFFFFFFF),
          onSurface: Color(0xFF000000),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
