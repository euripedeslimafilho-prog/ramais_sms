class UnidadeModel {
  final String categoriaPrincipal; // Ex: AMBULATÓRIO (pílula rosa)
  final String categoriaSecundaria; // Ex: Unidades Especializadas
  final String nome;
  final String endereco;
  final String responsavel;
  final String horario;
  final String telefone;

  UnidadeModel({
    required this.categoriaPrincipal,
    required this.categoriaSecundaria,
    required this.nome,
    required this.endereco,
    required this.responsavel,
    required this.horario,
    required this.telefone,
  });
}