import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'services/api_service.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

final ValueNotifier<String> langNotifier = ValueNotifier('en');
final ValueNotifier<bool> darkNotifier   = ValueNotifier(false);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.loadToken();
  runApp(const VirdexaApp());
}

class VirdexaApp extends StatelessWidget {
  const VirdexaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkNotifier,
      builder: (context, dark, _) {
        return ValueListenableBuilder<String>(
          valueListenable: langNotifier,
          builder: (context, lang, _) {
            return MaterialApp(
              title: 'Virdexa',
              theme: AppTheme.theme,
              darkTheme: AppTheme.darkTheme,
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              debugShowCheckedModeBanner: false,
              locale: lang == 'ur' ? const Locale('ur') : const Locale('en'),
              supportedLocales: const [Locale('en'), Locale('ur')],
              localizationsDelegates: const [
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: ApiService.token != null
                  ? const MainShell()
                  : const LoginScreen(),
            );
          },
        );
      },
    );
  }
}
