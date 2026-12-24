import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uma lista que vive no telemóvel e pertence a uma conta.
///
/// Cada conta tem a sua, guardada à parte: sair de uma conta e entrar noutra
/// no mesmo telemóvel nunca mostra à seguinte o que a anterior viu ou
/// pesquisou (foi o erro que o PR #21 e o #22 corrigiram em memória; aqui
/// fica também no disco). Sem sessão, há uma lista de "convidado".
///
/// Um convidado que faz login leva consigo o que já vira, como o carrinho: a
/// lista de convidado junta-se à da conta e deixa de existir à parte.
abstract class AccountScopedList<T> extends StateNotifier<List<T>> {
  AccountScopedList({
    required this.name,
    required this.limit,
    String? userId,
    Future<SharedPreferences> Function()? prefs,
  }) : _userId = userId,
       _prefs = prefs ?? SharedPreferences.getInstance,
       super(const []) {
    _carregar();
  }

  /// Nome da lista na chave de armazenamento.
  final String name;

  /// Máximo de entradas guardadas.
  final int limit;

  final Future<SharedPreferences> Function() _prefs;
  String? _userId;

  /// Cada troca de conta invalida as leituras que ainda estavam a meio.
  int _geracao = 0;

  String encode(T item);
  T? decode(String raw);

  /// O que torna duas entradas "a mesma" (para não repetir).
  Object identity(T item);

  String _chave(String? uid) => 'conta.${uid ?? 'convidado'}.$name';

  List<T> _juntar(List<T> primeiro, List<T> depois) {
    final vistos = <Object>{};
    return [
      for (final item in [...primeiro, ...depois])
        if (vistos.add(identity(item))) item,
    ].take(limit).toList();
  }

  Future<List<T>> _ler(String? uid) async {
    try {
      final guardado = (await _prefs()).getStringList(_chave(uid)) ?? const [];
      final lidos = <T>[];
      for (final raw in guardado) {
        try {
          final item = decode(raw);
          if (item != null) lidos.add(item);
        } catch (_) {
          // uma entrada estragada não deita fora as outras
        }
      }
      return lidos;
    } catch (e) {
      debugPrint('Lista $name: $e');
      return const [];
    }
  }

  Future<void> _gravar(String? uid, List<T> itens) async {
    try {
      await (await _prefs()).setStringList(_chave(uid), [
        for (final item in itens) encode(item),
      ]);
    } catch (e) {
      // É um extra: se não gravar, a lista continua a funcionar na sessão.
      debugPrint('Lista $name: $e');
    }
  }

  Future<void> _carregar() async {
    final geracao = ++_geracao;
    final guardados = await _ler(_userId);
    if (!mounted || geracao != _geracao) return;
    // O que se adicionou enquanto isto carregava fica à frente.
    state = _juntar(state, guardados);
  }

  /// Chamar quando muda quem está autenticado.
  void mudouConta(String? antes, String? agora) {
    if (antes == agora) return;
    _userId = agora;
    if (antes == null && agora != null) {
      _adoptarListaDeConvidado(agora);
    } else {
      // Outra conta, ou sem sessão: nada da anterior fica à vista.
      ++_geracao;
      state = const [];
      _carregar();
    }
  }

  Future<void> _adoptarListaDeConvidado(String conta) async {
    final geracao = ++_geracao;
    final daConta = await _ler(conta);
    if (!mounted || geracao != _geracao) return;
    state = _juntar(state, daConta);
    await _gravar(conta, state);
    // Já pertence à conta: não pode ficar também à vista de quem não tem sessão.
    try {
      await (await _prefs()).remove(_chave(null));
    } catch (_) {}
  }

  /// Põe no início (a mais recente primeiro), sem repetir.
  @protected
  void colocarNoInicio(T item) {
    state = _juntar([item], state);
    _gravar(_userId, state);
  }

  @protected
  void tirar(bool Function(T item) quando) {
    state = state.where((i) => !quando(i)).toList();
    _gravar(_userId, state);
  }

  @protected
  void esvaziar() {
    state = const [];
    _gravar(_userId, const []);
  }
}
