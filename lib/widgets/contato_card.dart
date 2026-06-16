import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/contato_model.dart';

class ContatoCard extends StatelessWidget {
  final ContatoModel contato;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onReportTap;

  const ContatoCard({
    super.key, 
    required this.contato,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.onReportTap,
  });

  Future<void> _fazerLigacao() async {
    final String numeroFormatado = '3977${contato.ramal}';
    final Uri telUri = Uri(scheme: 'tel', path: numeroFormatado);
    try {
      if (await canLaunchUrl(telUri)) {
        await launchUrl(telUri);
      }
    } catch (e) {
      debugPrint('Erro ao tentar ligar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // --- INTELIGÊNCIA DE CORES DE LIDERANÇA NO CARD NORMAL ---
    final f = contato.funcao.toLowerCase();
    final bool isGerente = f.contains('gerente') || f.contains('chefe') || f.contains('diretor') || f.contains('secretári');
    final bool isApoio = f.contains('apoio');

    final Color cardBgColor = isGerente ? const Color(0xFFF4F9FF) : isApoio ? const Color(0xFFFFFDF5) : Colors.white;
    final Color cardBorderColor = isGerente ? const Color(0xFFBBDEFB) : isApoio ? const Color(0xFFFFE0B2) : Colors.grey.shade300;
    
    // Cores dos botões e tags
    const Color orangeFuncaoText = Color(0xFFE67E22);
    const Color orangeFuncaoBg = Color(0xFFFFF9F0);
    const Color orangeFuncaoBorder = Color(0xFFFFE0B2);
    const Color blueOutline = Color(0xFF90CAF9);
    const Color blueBgLight = Color(0xFFEBF5FF);
    const Color blueTextDark = Color(0xFF003366);
    
    // Se for líder, o botão do telefone acompanha a cor do card para ficar mais harmonioso
    final Color blueButtonBg = isGerente ? Colors.blue.shade100 : isApoio ? Colors.orange.shade100 : const Color(0xFFE1F0FF);
    final Color phoneIconColor = isGerente ? Colors.blue.shade800 : isApoio ? Colors.orange.shade800 : const Color(0xFF4A90E2);
    final Color phoneTextColor = isGerente ? Colors.blue.shade900 : isApoio ? Colors.orange.shade900 : blueTextDark;

    const Color grayBoxBg = Color(0xFFF8FAFC);
    const Color grayBoxBorder = Color(0xFFE2E8F0);
    const Color iconActionColor = Color(0xFFB0BEC5);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12), 
        side: BorderSide(color: cardBorderColor, width: isGerente || isApoio ? 1.5 : 1.0)
      ),
      color: cardBgColor, // Aplica o fundo clean!
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 6, color: contato.headerColor),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: orangeFuncaoBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: orangeFuncaoBorder)),
                        child: Text(contato.funcao, style: const TextStyle(color: orangeFuncaoText, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: blueOutline, width: 1.5)),
                        child: CircleAvatar(
                          radius: 14, backgroundColor: blueBgLight,
                          child: ClipOval(child: Image.asset(contato.avatarPath, width: 28, height: 28, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.person, size: 16, color: blueTextDark))),
                        ),
                      ),
                      const SizedBox(width: 12),
                      InkWell(
                        onTap: onFavoriteTap,
                        child: Icon(isFavorite ? Icons.star : Icons.star_border, color: isFavorite ? Colors.amber : iconActionColor, size: 24),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: onReportTap,
                        child: const Icon(Icons.warning_amber_rounded, color: iconActionColor, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  Text(
                    contato.nome.toUpperCase(), 
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Color(0xFF111827)), 
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis
                  ),
                  
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: isGerente || isApoio ? Colors.white70 : grayBoxBg, borderRadius: BorderRadius.circular(8), border: Border.all(color: grayBoxBorder)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(contato.subsecretaria, style: const TextStyle(color: Color(0xFF64748B), fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(padding: EdgeInsets.only(top: 2.0), child: Icon(Icons.chevron_right, size: 14, color: Color(0xFF94A3B8))),
                            const SizedBox(width: 4),
                            Expanded(child: Text(contato.setorDetalhado, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF0F172A)), maxLines: 2, overflow: TextOverflow.ellipsis)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _fazerLigacao, borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        decoration: BoxDecoration(color: blueButtonBg, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(backgroundColor: phoneIconColor, radius: 16, child: const Icon(Icons.phone, color: Colors.white, size: 18)),
                            const SizedBox(width: 12),
                            Text(contato.ramal, style: TextStyle(color: phoneTextColor, fontWeight: FontWeight.w900, fontSize: 22, letterSpacing: 1.0)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}