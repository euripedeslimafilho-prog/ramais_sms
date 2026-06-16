import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {

  void _escolherCadastro() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('O que deseja cadastrar?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF002D5A))),
              const SizedBox(height: 24),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFEBF5FF), child: Icon(Icons.person, color: Color(0xFF00529B))),
                title: const Text('Novo Ramal (Servidor)'),
                onTap: () {
                  Navigator.pop(context);
                  _abrirFormularioRamal();
                },
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFEBF5FF), child: Icon(Icons.domain, color: Color(0xFF00529B))),
                title: const Text('Nova Unidade de Saúde'),
                onTap: () {
                  Navigator.pop(context);
                  _abrirFormularioUnidade();
                },
              ),
            ],
          ),
        );
      }
    );
  }

  void _abrirFormularioRamal([DocumentSnapshot? doc]) {
    final bool isEdit = doc != null;
    final data = isEdit ? doc.data() as Map<String, dynamic> : {};

    final nomeCtrl = TextEditingController(text: isEdit ? data['nome'] : '');
    final ramalCtrl = TextEditingController(text: isEdit ? data['ramal'] : '');
    final deptoCtrl = TextEditingController(text: isEdit ? data['departamentoTag'] : '');
    final setorCtrl = TextEditingController(text: isEdit ? data['setorDetalhado'] : '');
    final subsecCtrl = TextEditingController(text: isEdit ? data['subsecretaria'] : '');
    final funcaoCtrl = TextEditingController(text: isEdit ? data['funcao'] : '');
    final hashtagsCtrl = TextEditingController(text: isEdit ? (data['hashtags'] as List?)?.join(', ') : '');
    
    int iconSelecionado = isEdit 
      ? int.tryParse(data['avatarPath'].toString().replaceAll(RegExp(r'[^0-9]'), '')) ?? 1 
      : Random().nextInt(50) + 1; 

    showDialog(
      context: context,
      builder: (contextDialog) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return AlertDialog(
              backgroundColor: Colors.white,
              title: Text(isEdit ? 'Editar Ramal' : 'Novo Ramal', style: const TextStyle(color: Color(0xFF002D5A), fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Escolha o Avatar', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 120,
                        child: GridView.count(
                          crossAxisCount: 5,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          children: List.generate(50, (index) { 
                            int id = index + 1;
                            bool isSelected = id == iconSelecionado;
                            return InkWell(
                              onTap: () => setStateModal(() => iconSelecionado = id),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFEBF5FF) : Colors.transparent,
                                  border: Border.all(color: isSelected ? const Color(0xFF00529B) : Colors.transparent, width: 2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Image.asset('assets/icons/icon ($id).png'),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome do Servidor')),
                      TextField(controller: ramalCtrl, decoration: const InputDecoration(labelText: 'Ramal (Ex: 9300)')),
                      TextField(controller: deptoCtrl, decoration: const InputDecoration(labelText: 'Departamento / Tag Principal')),
                      TextField(controller: setorCtrl, decoration: const InputDecoration(labelText: 'Setor Detalhado')),
                      TextField(controller: subsecCtrl, decoration: const InputDecoration(labelText: 'Subsecretaria')),
                      TextField(controller: funcaoCtrl, decoration: const InputDecoration(labelText: 'Função')),
                      TextField(controller: hashtagsCtrl, decoration: const InputDecoration(labelText: 'Palavras-chave (separadas por vírgula)')),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(contextDialog), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00529B), foregroundColor: Colors.white),
                  onPressed: () async {
                    final payload = {
                      'nome': nomeCtrl.text.trim(),
                      'ramal': ramalCtrl.text.trim(),
                      'departamentoTag': deptoCtrl.text.trim(),
                      'setorDetalhado': setorCtrl.text.trim(),
                      'subsecretaria': subsecCtrl.text.trim(),
                      'funcao': funcaoCtrl.text.trim(),
                      'hashtags': hashtagsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                      'avatarPath': 'assets/icons/icon ($iconSelecionado).png',
                    };

                    if (isEdit) {
                      await FirebaseFirestore.instance.collection('ramais').doc(doc.id).update(payload);
                    } else {
                      await FirebaseFirestore.instance.collection('ramais').add(payload);
                    }
                    if (context.mounted) Navigator.pop(contextDialog);
                  },
                  child: const Text('Salvar'),
                )
              ],
            );
          }
        );
      }
    );
  }

  void _abrirFormularioUnidade([DocumentSnapshot? doc]) {
    final bool isEdit = doc != null;
    final data = isEdit ? doc.data() as Map<String, dynamic> : {};

    final nomeCtrl = TextEditingController(text: isEdit ? data['nome'] : '');
    final catPrinCtrl = TextEditingController(text: isEdit ? data['categoriaPrincipal'] : '');
    final catSecCtrl = TextEditingController(text: isEdit ? data['categoriaSecundaria'] : '');
    final endCtrl = TextEditingController(text: isEdit ? data['endereco'] : '');
    final respCtrl = TextEditingController(text: isEdit ? data['responsavel'] : '');
    final horaCtrl = TextEditingController(text: isEdit ? data['horario'] : '');
    final telCtrl = TextEditingController(text: isEdit ? data['telefone'] : '');

    showDialog(
      context: context,
      builder: (contextDialog) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(isEdit ? 'Editar Unidade' : 'Nova Unidade', style: const TextStyle(color: Color(0xFF002D5A), fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nomeCtrl, decoration: const InputDecoration(labelText: 'Nome da Unidade (Ex: UBDS Castelo Branco)')),
                  TextField(controller: catPrinCtrl, decoration: const InputDecoration(labelText: 'Categoria Principal (Ex: UPA, UBDS, CAPS)')),
                  TextField(controller: catSecCtrl, decoration: const InputDecoration(labelText: 'Distrito / Região')),
                  TextField(controller: endCtrl, decoration: const InputDecoration(labelText: 'Endereço Completo')),
                  TextField(controller: telCtrl, decoration: const InputDecoration(labelText: 'Telefone Principal')),
                  TextField(controller: respCtrl, decoration: const InputDecoration(labelText: 'Nome do Responsável/Gerente')),
                  TextField(controller: horaCtrl, decoration: const InputDecoration(labelText: 'Horário de Funcionamento')),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(contextDialog), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00529B), foregroundColor: Colors.white),
              onPressed: () async {
                final payload = {
                  'nome': nomeCtrl.text.trim(),
                  'categoriaPrincipal': catPrinCtrl.text.trim(),
                  'categoriaSecundaria': catSecCtrl.text.trim(),
                  'endereco': endCtrl.text.trim(),
                  'telefone': telCtrl.text.trim(),
                  'responsavel': respCtrl.text.trim(),
                  'horario': horaCtrl.text.trim(),
                };

                if (isEdit) {
                  await FirebaseFirestore.instance.collection('unidades').doc(doc.id).update(payload);
                } else {
                  await FirebaseFirestore.instance.collection('unidades').add(payload);
                }
                if (context.mounted) Navigator.pop(contextDialog);
              },
              child: const Text('Salvar'),
            )
          ],
        );
      }
    );
  }

  void _excluirRegistro(String collection, String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Confirmar Exclusão', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: const Text('Tem certeza que deseja apagar este registro definitivamente?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await FirebaseFirestore.instance.collection(collection).doc(docId).delete();
              if (context.mounted) Navigator.pop(ctx);
            },
            child: const Text('Apagar'),
          )
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          title: const Text('Painel do Administrador', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          backgroundColor: const Color(0xFF00529B),
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.contact_phone), text: 'Ramais'),
              Tab(icon: Icon(Icons.domain), text: 'Unidades'),
              Tab(icon: Icon(Icons.report_problem), text: 'Reportes'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildListaStream('ramais'),
            _buildListaStream('unidades'),
            _buildListaReportes(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFF00529B),
          foregroundColor: Colors.white,
          onPressed: _escolherCadastro,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  Widget _buildListaStream(String collection) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collection).orderBy('nome').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('Nenhum registro encontrado.'));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final nome = data['nome'] ?? 'Sem Nome';
            final subtexto = collection == 'ramais' ? 'Ramal: ${data['ramal']} - ${data['departamentoTag']}' : 'Telefone: ${data['telefone']}';

            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEBF5FF),
                  child: Icon(collection == 'ramais' ? Icons.person : Icons.domain, color: const Color(0xFF00529B)),
                ),
                title: Text(nome, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF002D5A))),
                subtitle: Text(subtexto),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => collection == 'ramais' ? _abrirFormularioRamal(doc) : _abrirFormularioUnidade(doc),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _excluirRegistro(collection, doc.id),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildListaReportes() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('reportes').orderBy('data', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('Nenhum erro reportado. Tudo limpo!'));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            
            return Card(
              color: const Color(0xFFFFF5F5),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
                title: Text('Alvo: ${data['contatoNome'] ?? 'Desconhecido'}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                subtitle: Text('Mensagem: ${data['mensagem'] ?? ''}'),
                trailing: IconButton(
                  icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                  tooltip: 'Marcar como resolvido (Apagar)',
                  onPressed: () => _excluirRegistro('reportes', doc.id),
                ),
              ),
            );
          },
        );
      },
    );
  }
}