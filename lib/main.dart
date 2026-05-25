import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/widgets/app_wrapper.dart';
import 'features/splash/screens/splash_screen.dart';
import 'settings/app_settings_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set immersive system UI mode for full-screen experience
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: 'https://hodttxfvnokwjpilgatu.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhvZHR0eGZ2bm9rd2pwaWxnYXR1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzgwNTQ3NjcsImV4cCI6MjA5MzYzMDc2N30.dalg0NskfrRKJMvYSsTLeyZRrbPqBYSVG_lMChaPybk',
  );

  runApp(const SmartERPApp());
}

class SmartERPApp extends StatelessWidget {
  const SmartERPApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;

    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        return AppWrapper(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'SCP Connect',
            theme: AppTheme.lightTheme(fontFamily: settings.fontFamily),
            darkTheme: AppTheme.darkTheme(fontFamily: settings.fontFamily),
            themeMode: settings.themeMode,
            builder: (context, child) {
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(settings.textScale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const SplashScreen(),
          ),
        );
      },
    );
  }
}
