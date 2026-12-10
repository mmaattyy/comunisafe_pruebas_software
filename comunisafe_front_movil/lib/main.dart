import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/colors.dart';
import 'providers/theme_provider.dart';
import 'providers/app_data_provider.dart';
import 'screens/login_screen.dart';
import 'screens/main_tabs.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AppDataProvider()),
      ],
      child: const ComuniSafeApp(),
    ),
  );
}

class ComuniSafeApp extends StatelessWidget {
  const ComuniSafeApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context);
    final appData = Provider.of<AppDataProvider>(context);

    if (!theme.isReady) {
      return const MaterialApp(
        home: Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return MaterialApp(
      title: 'ComuniSafe',
      debugShowCheckedModeBanner: false,
      themeMode: theme.isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        primaryColor: lightColors.primary,
        scaffoldBackgroundColor: lightColors.background,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: lightColors.primary,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        primaryColor: darkColors.primary,
        scaffoldBackgroundColor: darkColors.background,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: darkColors.primary,
          brightness: Brightness.dark,
        ),
      ),
      home: !appData.isInitComplete
          ? Scaffold(
              backgroundColor: theme.isDark ? darkColors.background : lightColors.background,
              body: Center(
                child: CircularProgressIndicator(
                  color: theme.isDark ? darkColors.primary : lightColors.primary,
                ),
              ),
            )
          : (appData.isAuthenticated ? const MainTabs() : const LoginScreen()),
    );
  }
}
