import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../data/ramais_data.dart';
import '../data/unidades_data.dart';

class MigracaoService {
  static Future<void> subirTudoParaOFirebase(BuildContext context) async {
    final db = FirebaseFirestore.instance;
    int ramaisCount = 0;
    int unidadesCount = 0;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Iniciando o envio de dados para as nuvens! Aguarde...'),
        duration: Duration(seconds: 3),
      ),
    );

    try {
      // 1. Injetando os Ramais
      for (var contato in contatosGlobais) {
        await db.collection('ramais').add({
          'nome': contato.nome,
          'funcao': contato.funcao,
          'departamentoTag': contato.departamentoTag,
          'subsecretaria': contato.subsecretaria,
          'setorDetalhado': contato.setorDetalhado,
          'ramal': contato.ramal,
          'email': contato.email,
          'headerColor': contato.headerColor.value, // Salva a cor como número
          'avatarPath': contato.avatarPath,
          'hashtags': contato.hashtags,
        });
        ramaisCount++;
      }

      // 2. Injetando as Unidades
      for (var unidade in unidadesGlobais) {
        await db.collection('unidades').add({
          'categoriaPrincipal': unidade.categoriaPrincipal,
          'categoriaSecundaria': unidade.categoriaSecundaria,
          'nome': unidade.nome,
          'endereco': unidade.endereco,
          'responsavel': unidade.responsavel,
          'horario': unidade.horario,
          'telefone': unidade.telefone,
        });
        unidadesCount++;
      }

      // Avisa quando terminar
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sucesso Absoluto! $ramaisCount ramais e $unidadesCount unidades salvos no Firebase!'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deu erro ao subir: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}