import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/unidade_model.dart';
import '../widgets/unidade_card.dart';

class UnidadesScreen extends StatefulWidget {
  final bool isDesktop;

  const UnidadesScreen({super.key, required this.isDesktop});

  @override
  State<UnidadesScreen> createState() => _UnidadesScreenState();
}

class _UnidadesScreenState extends State<UnidadesScreen> {
  String _filtroChip = 'Todos';
  String _textoBusca = '';
  
  final TextEditingController _buscaController = TextEditingController();
  
  late Stream<QuerySnapshot> _unidadesStream;

  @override
  void initState() {
    super.initState();
    _unidadesStream = FirebaseFirestore.instance.collection('unidades').snapshots();
  }

  // --- FUNÇÃO PARA IGNORAR ACENTOS NAS UNIDADES ---
  String _removerAcentos(String texto) {
    const comAcento = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÕÖØòóôõöøÈÉÊËèéêëðÇçÐÌÍÎÏìíîïÙÚÛÜùúûüÑñŠšŸÿýŽž';
    const semAcento = 'AAAAAAaaaaaaOOOOOOOooooooEEEEeeeeeCcDIIIIiiiiUUUUuuuuNnSsYyyZz';
    String textoNormalizado = texto;
    for (int i = 0; i < comAcento.length; i++) {
      textoNormalizado = textoNormalizado.replaceAll(comAcento[i], semAcento[i]);
    }
    return textoNormalizado;
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  List<UnidadeModel> _filtrarUnidades(List<UnidadeModel> listaCompleta) {
    return listaCompleta.where((unidade) {
      bool passaChip = true;
      if (_filtroChip != 'Todos') {
        if (_filtroChip == 'Saúde Mental') {
          passaChip = unidade.categoriaPrincipal.toUpperCase().contains('CAPS') || 
                      unidade.nome.toUpperCase().contains('MENTAL');
        } else {
          passaChip = unidade.categoriaSecundaria.toUpperCase().contains(_filtroChip.toUpperCase()) ||
                      unidade.categoriaPrincipal.toUpperCase().contains(_filtroChip.toUpperCase());
        }
      }

      bool passaTexto = true;
      if (_textoBusca.trim().isNotEmpty) {
        final termosBusca = _removerAcentos(_textoBusca.toLowerCase()).split(' ');
        
        passaTexto = termosBusca.every((termo) =>
          _removerAcentos(unidade.nome.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.endereco.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.categoriaPrincipal.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.categoriaSecundaria.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.responsavel.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.telefone.toLowerCase()).contains(termo) ||
          _removerAcentos(unidade.horario.toLowerCase()).contains(termo)
        );
      }

      return passaChip && passaTexto;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _unidadesStream, 
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50)));
        }

        if (snapshot.hasError) {
          return const Center(child: Text('Erro ao carregar unidades.'));
        }

        List<UnidadeModel> unidadesFirebase = [];
        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          unidadesFirebase = snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return UnidadeModel(
              categoriaPrincipal: data['categoriaPrincipal'] ?? '',
              categoriaSecundaria: data['categoriaSecundaria'] ?? '',
              nome: data['nome'] ?? '',
              endereco: data['endereco'] ?? '',
              responsavel: data['responsavel'] ?? '',
              horario: data['horario'] ?? '',
              telefone: data['telefone'] ?? '',
            );
          }).toList();
        }

        final listaExibicao = _filtrarUnidades(unidadesFirebase);

        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.domain, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Unidades de Saúde',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF002D5A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Secretaria Municipal da Saúde de Ribeirão Preto',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              
              _buildSearchBarAndFilters(),
              
              const SizedBox(height: 24),
              Text(
                '${listaExibicao.length} unidade(s) encontrada(s)',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              
              Expanded(
                child: listaExibicao.isEmpty
                    ? const Center(
                        child: Text(
                          'Nenhuma unidade encontrada para esta busca.',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      )
                    : GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: widget.isDesktop ? 4 : 1,
                          childAspectRatio: widget.isDesktop ? 0.90 : 1.3, 
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: listaExibicao.length,
                        itemBuilder: (context, index) {
                          return UnidadeCard(unidade: listaExibicao[index]);
                        },
                      ),
              ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildSearchBarAndFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          TextField(
            controller: _buscaController,
            onChanged: (valor) {
              setState(() {
                _textoBusca = valor;
              });
            },
            decoration: InputDecoration(
              hintText: 'Busque por unidade, endereço, responsável ou tipo...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _textoBusca.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.clear, color: Colors.grey),
                    onPressed: () {
                      _buscaController.clear();
                      setState(() {
                        _textoBusca = ''; 
                      });
                    },
                  ) 
                : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
          ),
          const SizedBox(height: 16),
          
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('Todos', Icons.apps), 
                _buildFilterChip('Pronto Atendimento', Icons.local_hospital_outlined),
                _buildFilterChip('Atenção Básica', Icons.home_outlined),
                _buildFilterChip('Especialidades', Icons.medical_services_outlined),
                _buildFilterChip('Vigilância em Saúde', Icons.health_and_safety_outlined),
                _buildFilterChip('Saúde Mental', Icons.psychology_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, IconData icon) {
    final isSelected = _filtroChip == label;

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        avatar: Icon(
          icon, 
          size: 18, 
          color: isSelected ? const Color(0xFF2E7D32) : Colors.black87,
        ),
        label: Text(label),
        labelStyle: TextStyle(
          color: isSelected ? const Color(0xFF2E7D32) : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFFE8F5E9),
        selected: isSelected,
        side: BorderSide(
          color: isSelected ? const Color(0xFFA5D6A7) : Colors.grey.shade300,
          width: isSelected ? 1.5 : 1.0
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onSelected: (bool selected) {
          setState(() {
            _filtroChip = selected ? label : 'Todos';
          });
        },
      ),
    );
  }
}