import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'main_screen.dart'; 

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _foiParaProximaTela = false;

  @override
  void initState() {
    super.initState();
    
    _controller = VideoPlayerController.asset('assets/abertura.mp4')
      ..initialize().then((_) {
        if (mounted) setState(() {});
        _controller.play();
        
        // ESTRATÉGIA PARA WINDOWS: Agenda a mudança de tela usando o tempo 
        // exato de duração do vídeo, ignorando os sensores de posição nativos.
        Future.delayed(_controller.value.duration, () {
          _irParaMainScreen();
        });
      }).catchError((_) {
        _irParaMainScreen();
      });

    // Segundo ejetor de segurança absoluto (caso o motor trave na inicialização)
    Future.delayed(const Duration(seconds: 8), () {
      _irParaMainScreen();
    });
  }

  void _irParaMainScreen() {
    if (!_foiParaProximaTela && mounted) {
      _foiParaProximaTela = true;
      
      try {
        _controller.pause(); 
      } catch (_) {}

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose(); 
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: _controller.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.contain, 
                  child: SizedBox(
                    width: _controller.value.size.width,
                    height: _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : const CircularProgressIndicator(color: Color(0xFF00529B)), 
      ),
    );
  }
}