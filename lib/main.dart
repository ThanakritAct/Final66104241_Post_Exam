import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'constants/app_constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Final66104241App());
}

class Final66104241App extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Election Watch',
      theme: ThemeData(
        useMaterial3: true,
        primaryColor: AppConstants.primaryColor,
        scaffoldBackgroundColor: AppConstants.backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConstants.primaryColor,
          primary: AppConstants.primaryColor,
          secondary: AppConstants.accentColor,
        ),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: AppConstants.primaryColor,
          foregroundColor: Colors.white,
        ),
      ),
      // [1.2] Automatic Back Button is provided by Scaffold/AppBar when pushing routes
      home: HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
