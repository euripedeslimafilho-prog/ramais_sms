import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart'; // PUXAMOS A TELA DE VÍDEO AQUI

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const AgendaSmsApp());
}

class AgendaSmsApp extends StatelessWidget {
  const AgendaSmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ramais da Sede',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF00529B),
        useMaterial3: true,
      ),
      home: const SplashScreen(), // A PRIMEIRA TELA AGORA É O VÍDEO
    );
  }
}