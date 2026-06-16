import 'package:flutter/material.dart';
import '../models/unidade_model.dart';

class UnidadeCard extends StatelessWidget {
  final UnidadeModel unidade;

  const UnidadeCard({super.key, required this.unidade});

  @override
  Widget build(BuildContext context) {
    // Cores fiéis à imagem de Unidades de Saúde
    const Color pinkTagBg = Color(0xFFFCE4EC); 
    const Color pinkTagText = Color(0xFFC2185B); 
    
    const Color greenButtonBg = Color(0xFFE8F5E9); 
    const Color greenButtonIconBg = Color(0xFF4CAF50); 
    const Color greenButtonText = Color(0xFF1B5E20); 

    const Color grayText = Color(0xFF78909C);
    const Color grayIcon = Color(0xFFB0BEC5);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // LINHA 1: Tags Superiores
            Row(
              children: [
                // Pílula Rosa (ex: AMBULATÓRIO)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: pinkTagBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unidade.categoriaPrincipal,
                    style: const TextStyle(
                      color: pinkTagText,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Tag Secundária com Ícone de Mapa
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: grayIcon),
                  const SizedBox(width: 4),
                  Text(
                    unidade.categoriaSecundaria,
                    style: const TextStyle(fontSize: 11, color: Colors.black87, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),

            // LINHA 2: Título da Unidade
            Text(
              unidade.nome,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Color(0xFF111827),
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            
            const SizedBox(height: 16),

            // LINHA 3: Informações (Endereço, Responsável, Horário)
            _buildInfoRow(Icons.location_on_outlined, unidade.endereco, grayIcon, grayText),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.person_outline, 'Responsável: ${unidade.responsavel}', grayIcon, grayText),
            const SizedBox(height: 8),
            _buildInfoRow(Icons.access_time, unidade.horario, grayIcon, grayText),

            const Spacer(),

            // LINHA 4: Botão VOIP Verde
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  debugPrint('Ligando para unidade: ${unidade.telefone}');
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  decoration: BoxDecoration(
                    color: greenButtonBg, 
                    borderRadius: BorderRadius.circular(12), 
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircleAvatar(
                        backgroundColor: greenButtonIconBg, 
                        radius: 14,
                        child: Icon(Icons.phone, color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        unidade.telefone,
                        style: const TextStyle(
                          color: greenButtonText,
                          fontWeight: FontWeight.w900,
                          fontSize: 20, 
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Função auxiliar para montar as linhas de texto com ícone cinza
  Widget _buildInfoRow(IconData icon, String text, Color iconColor, Color textColor) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: textColor, fontSize: 12, height: 1.3),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}