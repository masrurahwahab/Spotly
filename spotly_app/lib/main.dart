import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const SpotlyApp());
}

class SpotlyApp extends StatelessWidget {
  const SpotlyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spotly',
      theme: ThemeData(
        fontFamily: 'Roboto', // Using default sans-serif (or can be replaced with custom font)
        primarySwatch: Colors.indigo,
      ),
      home: const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
