import 'package:flutter/material.dart';

class ContatoModel {
  final String id; // <--- NOVO: O ID do Firebase
  final String nome;
  final String funcao;
  final String departamentoTag;
  final String subsecretaria;
  final String setorDetalhado;
  final String ramal;
  final String email;
  final Color headerColor;
  final String avatarPath;
  final List<String> hashtags;

  ContatoModel({
    this.id = '', // Se não vier ID, fica vazio por padrão
    required this.nome,
    required this.funcao,
    required this.departamentoTag,
    required this.subsecretaria,
    required this.setorDetalhado,
    required this.ramal,
    required this.email,
    required this.headerColor,
    required this.avatarPath,
    required this.hashtags,
  });
}