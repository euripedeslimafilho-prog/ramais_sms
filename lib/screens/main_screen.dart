import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; 
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'admin_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String _textoBusca = '';
  String _filtroSelecionado = 'Todos';
  final TextEditingController _buscaController = TextEditingController();

  String _menuSelecionado = 'Ramais'; 

  final Set<String> _favoritosIds = {};

  final List<String> _filtrosRamais = [
    'Todos',
    'Favoritos',
    'Gabinete',
    'Administrativo',
    'RH',
    'Informática',
    'Finanças',
    'Jurídico'
  ];

  final List<String> _filtrosUnidades = [
    'Todos',
    'Favoritos',
    'Pronto Atendimento',
    'Atenção Básica',
    'Especialidades',
    'Vigilância em Saúde',
    'Saúde Mental'
  ];

  @override
  void initState() {
    super.initState();
    _carregarFavoritos(); 
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  Future<void> _carregarFavoritos() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String>? salvos = prefs.getStringList('favoritos_salvos');
    if (salvos != null) {
      setState(() {
        _favoritosIds.addAll(salvos);
      });
    }
  }

  Future<void> _toggleFavorito(String docId) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_favoritosIds.contains(docId)) {
        _favoritosIds.remove(docId);
      } else {
        _favoritosIds.add(docId);
      }
    });
    await prefs.setStringList('favoritos_salvos', _favoritosIds.toList());
  }

  String _removerAcentos(String texto) {
    const comAcento = 'ÀÁÂÃÄÅàáâãäåÒÓÔÕÕÖØòóôõöøÈÉÊËèéêëðÇçÐÌÍÎÏìíîïÙÚÛÜùúûüÑñŠšŸÿýŽž';
    const semAcento = 'AAAAAAaaaaaaOOOOOOOooooooEEEEeeeeeCcDIIIIiiiiUUUUuuuuNnSsYyyZz';
    String textoNormalizado = texto;
    for (int i = 0; i < comAcento.length; i++) {
      textoNormalizado = textoNormalizado.replaceAll(comAcento[i], semAcento[i]);
    }
    return textoNormalizado;
  }

  int _obterPesoHierarquia(String funcao) {
    final funcLower = _removerAcentos(funcao.toLowerCase());
    if (funcLower == 'secretario' || funcLower == 'secretaria municipal') return 0;
    if (funcLower.contains('chefe') || funcLower.contains('diretor') || funcLower.contains('coordenador') || funcLower.contains('gerente')) return 1;
    if (funcLower.contains('apoio') || funcLower.contains('suporte') || funcLower.contains('assistente') || funcLower.contains('assessor') || funcLower.contains('secretari')) return 2;
    return 3; 
  }

  Future<void> _fazerLigacao(String numeroTruto, bool isRamal) async {
    final String numeroLimpo = numeroTruto.replaceAll(RegExp(r'[^0-9]'), '');
    if (numeroLimpo.isEmpty) return;

    String urlString = '';
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS) {
      urlString = isRamal ? 'sip:$numeroLimpo' : 'sip:0$numeroLimpo';
    } else if (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS) {
      urlString = isRamal ? 'tel:3977$numeroLimpo' : 'tel:$numeroLimpo';
    }

    final Uri url = Uri.parse(urlString);

    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nenhum discador padrão encontrado no sistema.'), backgroundColor: Colors.orange));
      }
    }
  }

  // =========================================================================
  // FUNÇÃO ATUALIZADA: Agora recebe o pacote completo de dados para não haver perda
  // =========================================================================
  void _abrirModalReporte(Map<String, dynamic> data, String docId, bool isRamal) {
    final textController = TextEditingController();
    final nomeAlvo = (data['nome'] ?? 'Desconhecido').toString();

    // Aqui montamos a string expandida com os dados vitais para você identificar a pessoa exata
    String identificacaoCompleta = isRamal 
        ? '$nomeAlvo (Ramal: ${data['ramal'] ?? '-'} | Setor: ${data['departamentoTag'] ?? '-'})'
        : '$nomeAlvo (Tel: ${data['telefone'] ?? '-'})';

    showDialog(
      context: context,
      builder: (contextDialog) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Reportar Erro - $nomeAlvo', style: const TextStyle(color: Color(0xFF002D5A), fontWeight: FontWeight.bold)),
        content: TextField(
          controller: textController,
          maxLines: 3,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'O que está errado? (Ex: Ramal mudou, pessoa saiu...)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contextDialog), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              if(textController.text.trim().isEmpty) return;
              
              await FirebaseFirestore.instance.collection('reportes').add({
                // O Firebase salva o nome gordo, para o seu AdminScreen ler sem precisar de código novo
                'contatoNome': identificacaoCompleta,
                'mensagem': textController.text.trim(),
                'data': FieldValue.serverTimestamp(),
                'docIdReferencia': docId,
              });

              if (context.mounted) {
                Navigator.pop(contextDialog);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Aviso enviado ao administrador!'), backgroundColor: Colors.green));
              }
            },
            child: const Text('Enviar Reporte'),
          )
        ]
      )
    );
  }

  void _tentarLogin(BuildContext contextDialog, String senha) {
    if (senha == 'admin123') {
      Navigator.pop(contextDialog); 
      Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminScreen())); 
    } else {
      Navigator.pop(contextDialog); 
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Senha incorreta!'), backgroundColor: Colors.red));
    }
  }

  void _solicitarSenhaAdmin() {
    final senhaController = TextEditingController();
    showDialog(
      context: context,
      builder: (contextDialog) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Acesso Restrito', style: TextStyle(color: Color(0xFF002D5A), fontWeight: FontWeight.bold)),
          content: TextField(
            controller: senhaController,
            obscureText: true,
            autofocus: true,
            onSubmitted: (value) => _tentarLogin(contextDialog, value), 
            decoration: InputDecoration(
              labelText: 'Senha',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contextDialog), 
              child: const Text('Cancelar', style: TextStyle(color: Colors.grey))
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00529B), foregroundColor: Colors.white),
              onPressed: () => _tentarLogin(contextDialog, senhaController.text),
              child: const Text('Entrar'),
            )
          ],
        );
      }
    );
  }

  Future<void> _gerarEImprimirPDF() async {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preparando documento oficial...'), backgroundColor: Color(0xFF00529B)));
    
    try {
      final querySnapshot = await FirebaseFirestore.instance.collection('ramais').orderBy('nome').get();
      final listaRamais = querySnapshot.docs.map((doc) => doc.data()).toList();

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('SECRETARIA DE SAÚDE', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                      pw.Text('RIBEIRÃO PRETO - SP', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ]
                  ),
                  pw.Text('Diretório de Ramais', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                ]
              ),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                context: context,
                headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
                headerHeight: 30,
                cellHeight: 25,
                cellAlignments: {
                  0: pw.Alignment.centerLeft,
                  1: pw.Alignment.center,
                  2: pw.Alignment.centerLeft,
                  3: pw.Alignment.centerLeft,
                },
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
                cellStyle: const pw.TextStyle(fontSize: 9),
                headers: ['Nome do Servidor', 'Ramal', 'Departamento / Setor', 'Função'],
                data: listaRamais.map((r) => [
                  (r['nome'] ?? '').toString().toUpperCase(),
                  (r['ramal'] ?? '').toString(),
                  (r['departamentoTag'] ?? '').toString().toUpperCase(),
                  (r['funcao'] ?? '').toString()
                ]).toList(),
              ),
              pw.SizedBox(height: 20),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text('Gerado em: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600))
              )
            ];
          },
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Ramais_Sede_Ribeirao_Preto.pdf',
      );
      
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erro ao gerar PDF: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width > 900;

    return Scaffold(
      key: _scaffoldKey, 
      backgroundColor: const Color(0xFFF4F6F8),
      
      drawer: !isDesktop 
        ? Drawer(
            child: _buildSidebar(isMobile: true), 
          ) 
        : null,

      body: Row(
        children: [
          if (isDesktop) _buildSidebar(isMobile: false),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(isDesktop),
                Expanded(
                  child: _menuSelecionado == 'Ramais' 
                      ? _buildConteudoRamais() 
                      : _buildConteudoUnidades(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar({bool isMobile = false}) {
    return Container(
      width: 260,
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 24.0),
            child: Container(
              height: 120, 
              width: double.infinity,
              alignment: Alignment.centerLeft,
              child: Image.asset(
                'assets/logo.png', 
                fit: BoxFit.contain, 
                errorBuilder: (context, error, stackTrace) => const Text('SMS Logo', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF002D5A))),
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          _buildMenuItem(Icons.contact_phone_outlined, 'Ramais Sede', _menuSelecionado == 'Ramais', () {
            setState(() {
              _menuSelecionado = 'Ramais';
              _filtroSelecionado = 'Todos';
              _buscaController.clear();
              _textoBusca = '';
            });
            if (isMobile) Navigator.pop(context); 
          }),

          _buildMenuItem(Icons.domain, 'Unidades de Saúde', _menuSelecionado == 'Unidades', () {
            setState(() {
              _menuSelecionado = 'Unidades';
              _filtroSelecionado = 'Todos';
              _buscaController.clear();
              _textoBusca = '';
            });
            if (isMobile) Navigator.pop(context); 
          }),
          
          const Spacer(),
          _buildMenuItem(Icons.settings_outlined, 'Configurações', false, () {
            if (isMobile) Navigator.pop(context); 
            _solicitarSenhaAdmin();
          }),
          
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center, 
              children: [
                Center( 
                  child: Image.asset(
                    'assets/gits_logo.png', 
                    height: 100, 
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.code, color: Colors.grey, size: 50),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Desenvolvido pela Gerência de Informação e Tecnologias em Saúde',
                  textAlign: TextAlign.center, 
                  style: TextStyle(
                    fontSize: 9, 
                    color: Colors.grey, 
                    fontWeight: FontWeight.normal, 
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, bool isActive, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFEBF5FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: isActive ? const Color(0xFF00529B) : Colors.grey.shade600),
        title: Text(
          title,
          style: TextStyle(
            color: isActive ? const Color(0xFF00529B) : Colors.grey.shade700,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildTopBar(bool isDesktop) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0), width: 1)),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            IconButton(
              icon: const Icon(Icons.menu, color: Color(0xFF002D5A)), 
              onPressed: () {
                _scaffoldKey.currentState?.openDrawer(); 
              },
            ),
            
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(color: const Color(0xFFF4F6F8), borderRadius: BorderRadius.circular(24)),
              child: TextField(
                controller: _buscaController,
                onChanged: (valor) => setState(() => _textoBusca = valor),
                decoration: InputDecoration(
                  hintText: 'Buscar por nome, ramal, tag ou unidade...',
                  hintStyle: const TextStyle(fontSize: 15),
                  prefixIcon: const Icon(Icons.search, size: 22, color: Colors.grey),
                  suffixIcon: _textoBusca.isNotEmpty 
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                        onPressed: () {
                          _buscaController.clear();
                          setState(() => _textoBusca = '');
                        },
                      )
                    : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          Tooltip(
            message: 'Gerar Tabela em PDF para Impressão',
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEBF5FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.print_outlined, color: Color(0xFF00529B)),
                onPressed: _gerarEImprimirPDF,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConteudoRamais() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filtrosRamais.map((filtro) {
                final isSelected = _filtroSelecionado == filtro;
                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (filtro == 'Favoritos') ...[
                          Icon(Icons.star, size: 16, color: isSelected ? Colors.white : Colors.amber),
                          const SizedBox(width: 4),
                        ],
                        Text(filtro),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (selected) { if (selected) setState(() => _filtroSelecionado = filtro); },
                    selectedColor: const Color(0xFF00529B),
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? const Color(0xFF00529B) : Colors.grey.shade300)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 32),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('ramais').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erro de conexão ou permissão: ${snapshot.error}', 
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                var documentos = snapshot.data?.docs.toList() ?? [];

                if (_filtroSelecionado == 'Favoritos') {
                  documentos = documentos.where((doc) => _favoritosIds.contains(doc.id)).toList();
                } else if (_filtroSelecionado != 'Todos') {
                  final filtroLower = _removerAcentos(_filtroSelecionado.toLowerCase());
                  documentos = documentos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final depto = _removerAcentos((data['departamentoTag'] ?? '').toString().toLowerCase());
                    final setor = _removerAcentos((data['setorDetalhado'] ?? '').toString().toLowerCase());
                    final sub = _removerAcentos((data['subsecretaria'] ?? '').toString().toLowerCase());
                    
                    final termoRegex = filtroLower == 'informatica' ? r'\b(informatica|ti)\b' : r'\b' + RegExp.escape(filtroLower) + r'\b';
                    final regex = RegExp(termoRegex);
                    
                    return regex.hasMatch(depto) || regex.hasMatch(setor) || regex.hasMatch(sub);
                  }).toList();
                }

                if (_textoBusca.isNotEmpty) {
                  final termos = _removerAcentos(_textoBusca.toLowerCase()).split(' ');
                  documentos = documentos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final hashtagsTexto = ((data['hashtags'] as List<dynamic>?) ?? []).join(' ');
                    final hashtagsLimpo = _removerAcentos(hashtagsTexto.toLowerCase());

                    return termos.every((termo) =>
                        _removerAcentos((data['nome'] ?? '').toString().toLowerCase()).contains(termo) ||
                        _removerAcentos((data['ramal'] ?? '').toString().toLowerCase()).contains(termo) ||
                        _removerAcentos((data['departamentoTag'] ?? '').toString().toLowerCase()).contains(termo) ||
                        hashtagsLimpo.contains(termo)); 
                  }).toList();
                }

                documentos.sort((a, b) {
                  final dataA = a.data() as Map<String, dynamic>;
                  final dataB = b.data() as Map<String, dynamic>;
                  
                  if (_filtroSelecionado == 'Todos' && _textoBusca.isEmpty) {
                    return (dataA['nome'] ?? '').toString().compareTo((dataB['nome'] ?? '').toString());
                  } else {
                    int pesoA = _obterPesoHierarquia((dataA['funcao'] ?? '').toString());
                    int pesoB = _obterPesoHierarquia((dataB['funcao'] ?? '').toString());

                    if (pesoA != pesoB) return pesoA.compareTo(pesoB);
                    return (dataA['nome'] ?? '').toString().compareTo((dataB['nome'] ?? '').toString());
                  }
                });

                if (documentos.isEmpty) return const Center(child: Text('Nenhum ramal encontrado.'));

                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 320,
                    crossAxisSpacing: 24,
                    mainAxisSpacing: 24,
                    mainAxisExtent: 380, 
                  ),
                  itemCount: documentos.length,
                  itemBuilder: (context, index) {
                    final doc = documentos[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildRamalCard(data, doc.id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRamalCard(Map<String, dynamic> data, String docId) {
    final nome = (data['nome'] ?? 'Sem Nome').toString();
    final ramal = (data['ramal'] ?? '----').toString(); 
    final departamento = (data['departamentoTag'] ?? 'Geral').toString().toUpperCase();
    final funcao = (data['funcao'] ?? 'Servidor').toString();
    final avatar = data['avatarPath'] ?? 'assets/icons/icon (1).png';

    final bool isChefe = _obterPesoHierarquia(funcao) <= 1;
    final Color backgroundColor = isChefe ? const Color(0xFFF0F7FF) : Colors.white; 
    final Border borderStyle = isChefe ? Border.all(color: const Color(0xFF00529B).withOpacity(0.3), width: 1.5) : Border.all(color: Colors.transparent, width: 1.5);
    final bool isFavorito = _favoritosIds.contains(docId);

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: borderStyle,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircleAvatar(radius: 40, backgroundColor: isChefe ? Colors.white : const Color(0xFFEBF5FF), child: Image.asset(avatar, width: 60, height: 60, errorBuilder: (c,e,s) => const Icon(Icons.person, size: 40, color: Color(0xFF00529B)))),
                const SizedBox(height: 12), 
                Text(nome, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF002D5A)), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(color: isChefe ? Colors.white : const Color(0xFFEBF5FF), borderRadius: BorderRadius.circular(12), border: isChefe ? Border.all(color: const Color(0xFF00529B).withOpacity(0.1)) : null),
                  child: Text(departamento, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF00529B))),
                ),
                const SizedBox(height: 16), 
                const Text('RAMAL', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                Tooltip(
                  message: 'Ligar para Ramal $ramal',
                  child: InkWell(
                    onTap: () => _fazerLigacao(ramal, true),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(ramal, style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Color(0xFF00529B), height: 1.1)),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12), 
                Divider(color: Colors.grey.shade200),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.work_outline, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Flexible(child: Text(funcao, style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: isChefe ? FontWeight.bold : FontWeight.normal), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ],
            ),
          ),
          
          Positioned(
            top: 12,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(isFavorito ? Icons.star : Icons.star_border, color: Colors.amber, size: 32),
                  tooltip: isFavorito ? 'Remover dos Favoritos' : 'Adicionar aos Favoritos',
                  onPressed: () => _toggleFavorito(docId),
                ),
                // ---> AQUI O BOTÃO CHAMA A FUNÇÃO PASSANDO TODOS OS DADOS DA VANESSA <---
                IconButton(
                  icon: const Icon(Icons.report_problem_outlined, color: Colors.red, size: 18),
                  tooltip: 'Reportar Erro no Cadastro',
                  onPressed: () => _abrirModalReporte(data, docId, true),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConteudoUnidades() {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filtrosUnidades.map((filtro) {
                final isSelected = _filtroSelecionado == filtro;
                return Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: ChoiceChip(
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (filtro == 'Favoritos') ...[
                          Icon(Icons.star, size: 16, color: isSelected ? Colors.white : Colors.amber),
                          const SizedBox(width: 4),
                        ],
                        Text(filtro),
                      ],
                    ),
                    selected: isSelected,
                    onSelected: (selected) { if (selected) setState(() => _filtroSelecionado = filtro); },
                    selectedColor: const Color(0xFF00529B),
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? const Color(0xFF00529B) : Colors.grey.shade300)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 32),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('unidades').orderBy('nome').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Erro de conexão ou permissão: ${snapshot.error}', 
                    style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                
                var documentos = snapshot.data?.docs.toList() ?? [];

                if (_filtroSelecionado == 'Favoritos') {
                  documentos = documentos.where((doc) => _favoritosIds.contains(doc.id)).toList();
                } else if (_filtroSelecionado != 'Todos') {
                  documentos = documentos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final cat1 = (data['categoriaPrincipal'] ?? '').toString().toLowerCase();
                    final cat2 = (data['categoriaSecundaria'] ?? '').toString().toLowerCase();
                    final filtroLower = _filtroSelecionado.toLowerCase();
                    return cat1.contains(filtroLower) || cat2.contains(filtroLower);
                  }).toList();
                }

                if (_textoBusca.isNotEmpty) {
                  final termos = _removerAcentos(_textoBusca.toLowerCase()).split(' ');
                  documentos = documentos.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return termos.every((termo) =>
                        _removerAcentos((data['nome'] ?? '').toString().toLowerCase()).contains(termo) ||
                        _removerAcentos((data['endereco'] ?? '').toString().toLowerCase()).contains(termo));
                  }).toList();
                }

                if (documentos.isEmpty) return const Center(child: Text('Nenhuma unidade encontrada.'));

                return GridView.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 380, 
                    crossAxisSpacing: 24,
                    mainAxisSpacing: 24,
                    mainAxisExtent: 400, 
                  ),
                  itemCount: documentos.length,
                  itemBuilder: (context, index) {
                    final doc = documentos[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildUnidadeCard(data, doc.id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnidadeCard(Map<String, dynamic> data, String docId) {
    final nome = (data['nome'] ?? 'Unidade').toString();
    final categoria = (data['categoriaPrincipal'] ?? 'Unidade').toString().toUpperCase();
    final endereco = (data['endereco'] ?? 'Endereço não informado').toString();
    final responsavel = (data['responsavel'] ?? 'Não informado').toString();
    final horario = (data['horario'] ?? '--:--').toString();
    final telefone = (data['telefone'] ?? '----').toString(); 
    final bool isFavorito = _favoritosIds.contains(docId);

    Color badgeColor = const Color(0xFFEBF5FF);
    Color badgeTextColor = const Color(0xFF00529B);
    if (nome.toString().toUpperCase().contains('UPA')) {
      badgeColor = const Color(0xFFFFEBEE);
      badgeTextColor = Colors.red;
    } else if (nome.toString().toUpperCase().contains('CAPS') || nome.toString().toUpperCase().contains('MENTAL')) {
      badgeColor = const Color(0xFFEDE7F6);
      badgeTextColor = Colors.deepPurple;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center, 
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: badgeColor, borderRadius: BorderRadius.circular(12)),
                      child: Text(categoria, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: badgeTextColor)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(nome, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF002D5A), height: 1.2), maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(endereco, style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis)),
                  ],
                ),
                const Spacer(),
                
                Center(
                  child: Column(
                    children: [
                      const Text('TELEFONE / RAMAL', style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                      Tooltip(
                        message: 'Ligar para $telefone',
                        child: InkWell(
                          onTap: () => _fazerLigacao(telefone.toString(), false),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                            child: SizedBox(
                              width: double.infinity,
                              height: 40,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(telefone, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF00529B))),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Spacer(),
                Divider(color: Colors.grey.shade200),
                const SizedBox(height: 8),
                
                Row(
                  children: [
                    CircleAvatar(radius: 16, backgroundColor: const Color(0xFFF4F6F8), child: Icon(Icons.person_outline, size: 18, color: Colors.grey.shade700)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('RESPONSÁVEL', style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
                          Text(responsavel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF002D5A)), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            top: 12,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(isFavorito ? Icons.star : Icons.star_border, color: Colors.amber, size: 32),
                  tooltip: isFavorito ? 'Remover dos Favoritos' : 'Adicionar aos Favoritos',
                  onPressed: () => _toggleFavorito(docId),
                ),
                // ---> AQUI O BOTÃO CHAMA A FUNÇÃO PASSANDO TODOS OS DADOS DA UNIDADE <---
                IconButton(
                  icon: const Icon(Icons.report_problem_outlined, color: Colors.red, size: 18),
                  tooltip: 'Reportar Erro no Cadastro',
                  onPressed: () => _abrirModalReporte(data, docId, false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}