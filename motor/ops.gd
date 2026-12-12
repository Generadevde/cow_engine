class_name CowOps
extends RefCounted
## As caixinhas prontas: as operações fundamentais que se combinam para fazer qualquer mecânica.
## Nenhuma delas sabe o que é fome, magia ou política; isso o usuário monta.
##
## Cada uma: id -> {"cat", "nome", "desc", "ent": [[nome, tipo, padrão, extra]], "sai": [[nome, tipo]],
##   "entra_fluxo", "fsai": [saídas de fluxo], "pura", "evento", "f": Callable(CowPasso)}
## extra: {"fixo": true} (só escrito, sem fio), {"dica": "prop"|"evento"|"modelo"|"estado"|"tecla"}, {"opcoes": [...]}

const CATEGORIAS := ["Eventos", "Controle", "Turnos", "Dados", "Entidades", "Jogador", "Câmera", "Visual", "Animação", "Som", "Construção", "Terreno", "Regiões", "Combate", "Interface", "Cenas", "Missões", "IA", "Física", "Comunicação", "Matemática", "Lógica", "Texto", "Coleções", "Itens", "Espaço", "Tempo"]
const COMPARA := ["=", "≠", ">", "<", "≥", "≤"]

static var _lista := {}
static var _eu: CowOps
static var _formulas := {}


static func lista() -> Dictionary:
	if _lista.is_empty():
		_eu = CowOps.new()
		_eu._montar()
	return _lista


func _op(id: String, cat: String, nome: String, desc: String, ent: Array, sai: Array, fluxo: String, f: Variant = null) -> void:
	var evento := fluxo.begins_with("*")
	var entra := fluxo.begins_with(">")
	var fsai: Array = []
	if evento or entra:
		for s in fluxo.substr(1).split(",", false):
			fsai.append(s)
	var ents := []
	for e: Array in ent:
		var x := e.duplicate()
		while x.size() < 4:
			x.append({} if x.size() == 3 else null)
		if evento:
			x[3] = x[3].duplicate()
			x[3]["fixo"] = true
		ents.append(x)
	_lista[id] = {"id": id, "cat": cat, "nome": nome, "desc": desc, "ent": ents, "sai": sai, "entra_fluxo": entra,
		"fsai": fsai, "pura": fluxo == "", "evento": evento, "f": f}


static func comparar(a: Variant, op: String, b: Variant) -> bool:
	var na := (a is float or a is int) and (b is float or b is int)
	if not na and (op == "=" or op == "≠"):
		var ig: bool = typeof(a) == typeof(b) and a == b
		if a is String and (b is float or b is int):
			ig = a == CowTipos.texto(b)
		return ig if op == "=" else not ig
	var x := CowTipos.para("num", a) as float
	var y := CowTipos.para("num", b) as float
	match op:
		"=":
			return is_equal_approx(x, y)
		"≠":
			return not is_equal_approx(x, y)
		">":
			return x > y
		"<":
			return x < y
		"≥":
			return x >= y or is_equal_approx(x, y)
		"≤":
			return x <= y or is_equal_approx(x, y)
	return false


func _montar() -> void:
	var PROP := {"dica": "prop"}
	var MAT := {"dica": "material"}
	var EVT := {"dica": "evento"}
	var MOD := {"dica": "modelo"}
	var EST := {"dica": "estado"}
	var OPS := {"opcoes": COMPARA}

	# --- Eventos: onde uma regra começa --------------------------------------------
	_op("ev.nascer", "Eventos", "Ao nascer", "Quando a entidade passa a existir (ou quando o jogo começa, para as que já estão no mundo).", [], [], "*então")
	_op("ev.morrer", "Eventos", "Ao ser destruída", "Logo antes de a entidade deixar de existir.", [], [], "*então")
	_op("ev.vez", "Eventos", "Ao começar a vez", "Quando começa a vez desta entidade numa fila de turnos (na regra do Mundo: a de qualquer um, em \"quem\").", [], [["quem", "entidade"], ["fila", "texto"], ["rodada", "num"], ["fase", "texto"]], "*então")
	_op("ev.rodada", "Eventos", "Ao começar a rodada", "Na regra do Mundo: quando uma fila de turnos começa outra rodada.", [], [["fila", "texto"], ["rodada", "num"]], "*então")
	_op("ev.fase", "Eventos", "Ao mudar de fase", "Quando a vez muda de fase (mover, agir...).", [], [["fila", "texto"], ["rodada", "num"], ["fase", "texto"]], "*então")
	_op("ev.fim_turnos", "Eventos", "Ao terminar os turnos", "Na regra do Mundo: quando uma fila acaba (sozinha, quando só sobra um grupo, ou com \"Parar os turnos\").", [], [["fila", "texto"], ["vencedor", "texto"], ["rodada", "num"]], "*então")
	_op("ev.acao_plano", "Eventos", "Ao resolver ação planejada", "Para cada ação planejada, quando \"Resolver as ações planejadas\" roda, em ordem de prioridade.", [], [["quem", "entidade"], ["ação", "texto"], ["valor", "qualquer"], ["ordem", "num"], ["fila", "texto"]], "*então")
	_op("ev.romper", "Eventos", "Ao romper uma ligação", "Quando uma ligação física desta entidade rompe (força demais com \"resistência\", ou Desfazer ligação).", [], [["ligação", "num"], ["tipo", "texto"]], "*então")
	_op("ev.fim_caminho", "Eventos", "Ao chegar ao fim do caminho", "Quando esta entidade (na regra do Mundo, qualquer uma: \"quem andava\") chega ao fim de um caminho que não repete.", [], [["caminho", "texto"], ["quem andava", "entidade"]], "*então")
	_op("ev.bateu_caminho", "Eventos", "Ao bater andando no caminho", "Quando quem anda num caminho bate em algo (com \"se bater\" diferente de atravessar). \"quem\": no que bateu.", [], [["quem", "entidade"], ["caminho", "texto"], ["quem andava", "entidade"]], "*então")
	_op("ev.cada", "Eventos", "A cada", "Repete sozinho, para sempre, a cada tantos segundos do jogo. \"passou\": quantos segundos passaram desde a última vez (mais que \"segundos\" quando a entidade está longe do jogador e o modelo diz para ela rodar mais devagar).", [["segundos", "num", 1.0]], [["passou", "num"]], "*então")
	_op("ev.quadro", "Eventos", "A cada quadro", "Toda vez que a tela é desenhada. Use para movimento suave. \"dt\" é o tempo desde o último quadro.", [], [["dt", "num"]], "*então")
	_op("ev.receber", "Eventos", "Ao receber evento", "Quando alguém emite um evento com este nome para esta entidade ou para todos.", [["evento", "texto", "", EVT]], [["valor", "qualquer"], ["dados", "tabela"], ["origem", "entidade"]], "*então")
	_op("ev.mudou", "Eventos", "Ao mudar propriedade", "Quando o valor desta propriedade muda nesta entidade.", [["propriedade", "texto", "", PROP]], [["antes", "qualquer"], ["depois", "qualquer"]], "*então")
	_op("ev.novo_dia", "Eventos", "A cada novo dia", "Na virada de cada dia do calendário do jogo.", [], [["dia", "num"]], "*então")
	_op("ev.nova_hora", "Eventos", "A cada nova hora", "Na virada de cada hora do calendário do jogo.", [], [["hora", "num"]], "*então")
	_op("ev.nova_estacao", "Eventos", "Ao mudar a estação", "Quando a estação do ano muda.", [], [["estacao", "texto"]], "*então")
	_op("ev.entrar_estado", "Eventos", "Ao entrar no estado", "Quando a entidade passa para este estado (veja \"Mudar estado\").", [["estado", "texto", "", EST]], [["anterior", "texto"]], "*então")
	_op("ev.sair_estado", "Eventos", "Ao sair do estado", "Quando a entidade deixa este estado.", [["estado", "texto", "", EST]], [["proximo", "texto"]], "*então")
	_op("ev.interagir", "Eventos", "Ao interagir", "Quando alguém interage com esta entidade (pela caixinha \"Interagir com\" ou pelo jogador).", [], [["quem", "entidade"]], "*então")
	_op("ev.tecla", "Eventos", "Ao apertar tecla", "Quando o jogador aperta esta tecla, um botão do controle (CONTROLE A) ou do mouse (MOUSE ESQUERDO), ou uma ação dos Controles (PULAR: vale qualquer entrada dela).", [["tecla", "texto", "E", {"dica": "tecla"}]], [], "*então")

	# --- Controle --------------------------------------------------------------------
	_op("ctl.se", "Controle", "Se", "Segue por \"sim\" ou por \"não\".", [["condição", "sim_nao", false]], [], ">sim,não", f_se)
	_op("ctl.escolher", "Controle", "Escolher pelo valor", "Escreva os casos separados por | (ex.: verão|inverno). Segue pela saída do caso igual ao valor, ou por \"outro\".", [["valor", "qualquer", ""], ["casos", "texto", "a|b", {"fixo": true}]], [], ">outro", f_escolher)
	_op("ctl.repetir", "Controle", "Repetir", "Faz o que está em \"cada vez\" várias vezes, e depois segue em \"fim\".", [["vezes", "num", 3.0]], [["volta", "num"]], ">cada vez,fim", f_repetir)
	_op("ctl.para_cada", "Controle", "Para cada item", "Faz o que está em \"cada item\" uma vez para cada item da lista.", [["lista", "lista", []]], [["item", "qualquer"], ["posição", "num"]], ">cada item,fim", f_para_cada)
	_op("ctl.enquanto", "Controle", "Enquanto", "Repete \"cada vez\" enquanto a condição for sim (no máximo 10.000 voltas).", [["condição", "sim_nao", false]], [["volta", "num"]], ">cada vez,fim", f_enquanto)
	_op("ctl.interromper", "Controle", "Interromper repetição", "Para a repetição em que está (Repetir, Para cada ou Enquanto).", [], [], ">", func(p: CowPasso) -> String: p.q.interromper = true; return "")
	_op("ctl.esperar", "Controle", "Esperar", "Espera tantos segundos do jogo e depois segue. Dentro de uma repetição, não segura a repetição.", [["segundos", "num", 1.0]], [], ">depois", f_esperar)
	_op("ctl.sequencia", "Controle", "Em sequência", "Faz \"primeiro\", depois \"segundo\", depois \"terceiro\".", [], [], ">primeiro,segundo,terceiro", f_sequencia)
	_op("ctl.uma_vez", "Controle", "Só uma vez", "Deixa passar só na primeira vez, para cada entidade.", [], [], ">então", f_uma_vez)
	_op("ctl.chance", "Controle", "Com chance de", "Sorteia: segue por \"sim\" com esta chance em porcento.", [["porcento", "num", 50.0]], [], ">sim,não", func(p: CowPasso) -> String: return "sim" if p.sim.rng.randf() * 100.0 < p.n("porcento") else "não")
	_op("ctl.mudar_estado", "Controle", "Mudar estado", "Põe a entidade num estado (ex.: dormindo, caçando). Dispara \"Ao sair do estado\" e \"Ao entrar no estado\".", [["entidade", "entidade", null], ["estado", "texto", "", EST]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar_estado(p.e("entidade"), p.t("estado")); return "então")
	_op("ctl.guardar", "Controle", "Guardar valor", "Guarda um valor com um nome, só durante esta execução da regra.", [["nome", "texto", "x"], ["valor", "qualquer", null]], [], ">então", func(p: CowPasso) -> String: p.q.vars[p.t("nome")] = p.v("valor"); return "então")
	_op("dado.guardado", "Controle", "Valor guardado", "Lê um valor que foi guardado com \"Guardar valor\".", [["nome", "texto", "x"]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant: return p.q.vars.get(p.t("nome")))

	# --- Dados: propriedades -----------------------------------------------------
	_op("dado.ler", "Dados", "Ler propriedade", "O valor de uma propriedade. Sem entidade ligada, lê de quem está rodando a regra.", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant: return p.sim.ler(p.e("entidade"), p.t("propriedade")))
	_op("dado.mudar", "Dados", "Mudar propriedade", "Troca o valor. Se a propriedade não existe ainda nessa entidade, ela é criada.", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP], ["valor", "qualquer", null]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar(p.e("entidade"), p.t("propriedade"), p.v("valor")); return "então")
	_op("dado.somar", "Dados", "Somar à propriedade", "Soma (ou tira, com número negativo) e respeita o mínimo e o máximo da propriedade.", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP], ["quanto", "num", 1.0]], [["novo", "num"]], ">então", f_somar_prop)
	_op("dado.tem", "Dados", "Tem propriedade", "Sim se a entidade tem esta propriedade.", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e != null and e.props.has(p.t("propriedade")))
	var BAN := {"dica": "banco"}
	var COL := {"dica": "coluna"}
	_op("banco.valor", "Dados", "Valor do banco", "Lê uma célula de um banco de dados: a linha pelo nome (a primeira coluna) e a coluna. Ex.: banco Itens, linha espada, coluna preço.", [["banco", "texto", "", BAN], ["linha", "qualquer", ""], ["coluna", "texto", "", COL]], [["valor", "qualquer"], ["achou", "sim_nao"]], "", f_banco_valor)
	_op("banco.linha", "Dados", "Linha do banco", "A primeira linha em que a coluna tem este valor (sem coluna: pela primeira coluna), como tabela (use \"Pegar da tabela\").", [["banco", "texto", "", BAN], ["coluna", "texto", "", COL], ["valor", "qualquer", ""]], [["linha", "tabela"], ["achou", "sim_nao"]], "", f_banco_linha)
	_op("banco.linhas", "Dados", "Linhas do banco", "As linhas que passam no filtro (sem coluna: todas), como uma lista de tabelas.", [["banco", "texto", "", BAN], ["coluna", "texto", "", COL], ["comparação", "opcao", "=", OPS], ["valor", "qualquer", ""]], [["lista", "lista"]], "", f_banco_linhas)
	_op("banco.sortear", "Dados", "Sortear do banco", "Uma linha ao acaso (tesouro, inimigo, fala). Com \"peso\" (uma coluna de número), as de peso maior saem mais.", [["banco", "texto", "", BAN], ["peso", "texto", "", COL]], [["linha", "tabela"], ["achou", "sim_nao"]], "", f_banco_sortear)
	_op("banco.coluna", "Dados", "Coluna do banco", "Todos os valores de uma coluna, numa lista (os nomes de todos os itens, por exemplo).", [["banco", "texto", "", BAN], ["coluna", "texto", "", COL]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowBanco.todas(CowBanco.achar(p.sim.projeto.bancos, p.t("banco"))).map(func(l: Dictionary) -> Variant: return l.get(p.t("coluna"))))
	_op("dado.salvar_jogo", "Dados", "Salvar o jogo", "Salva o jogo inteiro num espaço (1, 2, 3, \"automático\"...): as entidades, o Mundo, o tempo, o chão, as telas abertas, o histórico. \"descrição\" aparece na lista de saves (ex.: o nome do lugar).", [["espaço", "texto", "1", {"dica": "save"}], ["descrição", "texto", ""]], [], ">salvou,falhou", func(p: CowPasso) -> String: return "salvou" if CowSalvar.salvar(p.sim, p.t("espaço"), p.t("descrição")) else "falhou")
	_op("dado.carregar_jogo", "Dados", "Carregar o jogo", "Volta o jogo para como ele estava no save deste espaço (no começo do próximo quadro). Depois dispara \"Ao carregar o jogo\". Uma regra parada num \"Esperar\" não continua depois de carregar.", [["espaço", "texto", "1", {"dica": "save"}]], [], ">vai carregar,não existe", f_carregar_jogo)
	_op("dado.save", "Dados", "Save do espaço", "Se existe save neste espaço, a descrição, quando foi salvo e o dia e hora do jogo nele (para montar uma tela de carregar).", [["espaço", "texto", "1", {"dica": "save"}]], [["existe", "sim_nao"], ["descrição", "texto"], ["quando", "texto"], ["dia", "num"], ["hora", "num"]], "", f_save_info)
	_op("dado.saves", "Dados", "Lista de saves", "Os espaços que têm save, o mais novo primeiro.", [], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowSalvar.lista(p.sim.projeto).map(func(x: Dictionary) -> String: return str(x["espaco"])))
	_op("dado.apagar_save", "Dados", "Apagar save", "Apaga o save deste espaço.", [["espaço", "texto", "1", {"dica": "save"}]], [], ">então", func(p: CowPasso) -> String: CowSalvar.apagar(p.sim.projeto, p.t("espaço")); return "então")
	_op("ev.acordar", "Eventos", "Ao acordar", "Mundo aberto: quando a região desta entidade volta a ser carregada (o jogador chegou perto). \"dormiu\": quantos segundos ela ficou dormindo, para pôr em dia o que andaria (crescer, juntar, envelhecer).", [], [["dormiu", "num"]], "*então")
	_op("ev.bioma", "Eventos", "Ao entrar num bioma", "Quando quem tem esta regra anda de um bioma para outro (\"bioma\": o novo; \"antes\": o de onde veio).", [], [["bioma", "texto"], ["antes", "texto"]], "*então")
	_op("ev.clima", "Eventos", "Ao mudar o clima", "Quando o clima muda (sozinho ou por \"Mudar clima\"). \"clima\": o novo (\"limpo\" = nenhum); \"antes\": o de antes.", [], [["clima", "texto"], ["antes", "texto"]], "*então")
	_op("ev.chegar_mundo", "Eventos", "Ao chegar no mundo", "Quando quem tem esta regra chega noutro mundo (\"Ir para o mundo\"): a casa por dentro, a masmorra, outra dimensão. No Mundo, toda vez que o jogo troca de mundo. \"de\": o mundo de onde veio.", [], [["de", "texto"], ["mundo", "texto"]], "*então")
	_op("ev.carregar", "Eventos", "Ao carregar o jogo", "Logo depois que um save é carregado (no Mundo e em todas as entidades que tiverem esta regra). Bom para abrir as telas certas ou tocar a música do lugar.", [], [["espaço", "texto"]], "*então")
	_op("dado.configurar", "Dados", "Gravar configuração", "Guarda uma configuração que vale para todos os saves e continua depois de fechar o jogo (volume, dificuldade, idioma, teclas).", [["nome", "texto", "volume"], ["valor", "qualquer", 1.0]], [], ">então", func(p: CowPasso) -> String: CowSalvar.gravar_configuracao(p.sim.projeto, p.t("nome"), p.v("valor")); return "então")
	_op("dado.configuracao", "Dados", "Configuração", "Uma configuração gravada (ou o padrão, se ainda não tem).", [["nome", "texto", "volume"], ["padrão", "qualquer", 1.0]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant: var c := CowSalvar.configuracoes(p.sim.projeto); return CowTipos.de_json(c[p.t("nome")]) if c.has(p.t("nome")) else p.v("padrão"))
	_op("dado.anotar", "Dados", "Anotar no histórico", "Guarda um acontecimento com o dia e a hora do jogo (\"o rei morreu\", \"a vila foi atacada\"). O histórico vai junto no save.", [["texto", "texto", ""], ["dados", "qualquer", null]], [], ">então", f_anotar)
	_op("dado.historico", "Dados", "Histórico", "Os últimos acontecimentos anotados (o mais novo no fim). Com \"tem\", só os que têm este texto. \"lista\": tabelas com texto, dia, hora e dados; \"frases\": prontas para mostrar.", [["quantos", "num", 10.0], ["tem", "texto", ""]], [["lista", "lista"], ["frases", "lista"]], "", f_historico)
	_op("dado.contar", "Dados", "Contar", "Soma numa contagem com nome (inimigos derrotados, mortes, colheitas, passos). Não precisa criar propriedade; vai junto no save.", [["nome", "texto", ""], ["quanto", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.contagens[p.t("nome")] = float(p.sim.contagens.get(p.t("nome"), 0.0)) + p.n("quanto"); return "então")
	_op("dado.contagem", "Dados", "Contagem", "Quanto está uma contagem (0 se nunca contou).", [["nome", "texto", ""]], [["valor", "num"]], "", func(p: CowPasso) -> Variant: return float(p.sim.contagens.get(p.t("nome"), 0.0)))
	_op("dado.apagar", "Dados", "Apagar propriedade", "Tira a propriedade da entidade.", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP]], [], ">então", f_apagar)

	# --- Entidades ----------------------------------------------------------------
	_op("ent.eu", "Entidades", "Eu", "Quem está rodando esta regra.", [], [["eu", "entidade"]], "", func(p: CowPasso) -> Variant: return p.q.eu)
	_op("ent.mundo", "Entidades", "Mundo", "A entidade do mundo, onde moram as propriedades e regras globais.", [], [["mundo", "entidade"]], "", func(p: CowPasso) -> Variant: return p.sim.mundo)
	_op("ent.criar", "Entidades", "Criar entidade", "Cria uma entidade nova a partir de um modelo.", [["modelo", "texto", "", MOD], ["posição", "ponto", null], ["propriedades", "tabela", {}], ["nome", "texto", ""]], [["nova", "entidade"]], ">então", f_criar)
	_op("ent.destruir", "Entidades", "Destruir", "A entidade deixa de existir. Sem entidade ligada, destrói quem roda a regra.", [["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String: p.sim.destruir(p.e("entidade")); return "então")
	_op("ent.copiar", "Entidades", "Copiar entidade", "Cria outra entidade igual, com as mesmas propriedades.", [["entidade", "entidade", null]], [["cópia", "entidade"]], ">então", func(p: CowPasso) -> String: p.sai("cópia", p.sim.copiar(p.e("entidade"))); return "então")
	_op("ent.todas", "Entidades", "Todas do modelo", "Lista de todas as entidades deste modelo (e dos que herdam dele).", [["modelo", "texto", "", MOD]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return p.sim.todas(p.t("modelo")))
	_op("ent.contar", "Entidades", "Quantas do modelo", "Quantas entidades deste modelo existem agora.", [["modelo", "texto", "", MOD]], [["quantas", "num"]], "", func(p: CowPasso) -> Variant: return float(p.sim.todas(p.t("modelo")).size()))
	_op("ent.existe", "Entidades", "Existe", "Sim se a entidade ainda existe.", [["entidade", "entidade", null]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var x: Variant = p.v("entidade"); return x is CowEntidade and x.viva)
	_op("ent.modelo", "Entidades", "Modelo de", "O id do modelo da entidade.", [["entidade", "entidade", null]], [["modelo", "texto"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e.modelo if e else "")
	_op("ent.e_do_modelo", "Entidades", "É do modelo", "Sim se a entidade é deste modelo ou herda dele.", [["entidade", "entidade", null], ["modelo", "texto", "", MOD]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e != null and p.sim.projeto.herda_de(e.modelo, p.t("modelo")))
	_op("ent.filtrar", "Entidades", "Filtrar por propriedade", "Só as entidades da lista cuja propriedade compara bem com o valor.", [["lista", "lista", []], ["propriedade", "texto", "", PROP], ["comparação", "opcao", "=", OPS], ["valor", "qualquer", 0.0]], [["lista", "lista"]], "", f_filtrar)
	_op("ent.maior", "Entidades", "Quem tem mais", "A entidade da lista com o maior valor nesta propriedade.", [["lista", "lista", []], ["propriedade", "texto", "", PROP]], [["entidade", "entidade"]], "", func(p: CowPasso) -> Variant: return _extremo(p, true))
	_op("ent.menor", "Entidades", "Quem tem menos", "A entidade da lista com o menor valor nesta propriedade.", [["lista", "lista", []], ["propriedade", "texto", "", PROP]], [["entidade", "entidade"]], "", func(p: CowPasso) -> Variant: return _extremo(p, false))
	_op("ent.interagir", "Entidades", "Interagir com", "Faz \"quem\" interagir com o alvo: dispara \"Ao interagir\" no alvo.", [["quem", "entidade", null], ["alvo", "entidade", null]], [], ">então", f_interagir)
	_op("ent.nome", "Entidades", "Nome de", "O nome da entidade.", [["entidade", "entidade", null]], [["nome", "texto"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return (e.nome if e.nome != "" else e.modelo) if e else "")

	# --- Jogador ------------------------------------------------------------------
	_op("jog.tecla", "Jogador", "Tecla apertada", "Sim enquanto o jogador segura esta tecla (ex.: E, ESPAÇO, SHIFT, W), um botão (CONTROLE A, MOUSE ESQUERDO) ou uma ação dos Controles (PULAR).", [["tecla", "texto", "SHIFT", {"dica": "tecla"}]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.teclas.has(p.t("tecla").to_upper()))
	_op("jog.combo", "Jogador", "Combo", "Se a sequência de teclas ou ações (\"ataque, ataque, especial\") acabou de ser feita, com no máximo tantos segundos entre uma e outra. Outras teclas no meio não atrapalham. Use depois de \"Ao apertar tecla\" da última. \"consumir\": não vale de novo na próxima tecla.", [["sequência", "texto", "ataque, ataque, especial"], ["segundos", "num", 0.5], ["consumir", "sim_nao", true]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var seq: Array = Array(p.t("sequência").split(",", false)).map(func(x: String) -> String: return x.strip_edges())
		return p.sim.combo(seq.filter(func(x: String) -> bool: return x != ""), p.n("segundos"), p.b("consumir")))
	_op("jog.direcao", "Jogador", "Direção do teclado", "Para onde o jogador está mandando ir (as teclas de andar dos Controles, W A S D e setas, ou o analógico esquerdo e o direcional do controle), já do jeito que a câmera vê. \"força\": de 0 a 1 (o analógico meio inclinado dá menos).", [], [["direção", "ponto"], ["andando", "sim_nao"], ["força", "num"]], "", f_direcao_teclado)
	_op("jog.mira", "Jogador", "Mira", "Para onde o jogador mira: o analógico direito do controle ou, sem ele, do personagem que a câmera segue até onde está o mouse.", [], [["direção", "ponto"], ["mirando", "sim_nao"], ["força", "num"]], "", f_mira)
	_op("jog.mouse", "Jogador", "Mouse", "Onde o mouse aponta no chão, quem está ali (até 1,5 m) e se os botões estão apertados. Os botões também valem como teclas: MOUSE ESQUERDO, MOUSE DIREITO.", [], [["ponto", "ponto"], ["no chão", "sim_nao"], ["entidade", "entidade"], ["esquerdo", "sim_nao"], ["direito", "sim_nao"]], "", f_mouse)
	_op("jog.vibrar", "Jogador", "Vibrar o controle", "Faz o controle de videogame tremer (motor fraco e forte, de 0 a 1).", [["fraca", "num", 0.5], ["forte", "num", 0.5], ["segundos", "num", 0.3]], [], ">então", func(p: CowPasso) -> String: p.sim.vibrar = {"fraca": clampf(p.n("fraca"), 0.0, 1.0), "forte": clampf(p.n("forte"), 0.0, 1.0), "segundos": maxf(p.n("segundos"), 0.0)}; return "então")
	_op("jog.girar_camera", "Jogador", "Girar a câmera", "Vira a câmera em volta: \"somar\" graus ao giro de agora, ou ir \"para\" um ângulo.", [["modo", "opcao", "somar", {"opcoes": ["somar", "para"]}], ["graus", "num", 90.0]], [], ">então", f_girar_camera)
	_op("jog.zoom", "Jogador", "Zoom da câmera", "Aproxima ou afasta a câmera. \"modo\": ver (a tela passa a mostrar tantos metros), aproximar ou afastar (tantas vezes). Respeita os limites de \"Letras e zoom\".", [["modo", "opcao", "ver", {"opcoes": ["ver", "aproximar", "afastar"]}], ["valor", "num", 16.0]], [], ">então", f_zoom)
	_op("jog.zoom_agora", "Jogador", "Zoom agora", "Quantos metros a tela mostra agora (o zoom pedido).", [], [["metros", "num"]], "", func(p: CowPasso) -> Variant: return float(p.sim.camera.get("zoom", 16.0)))
	_op("jog.tinta", "Jogador", "Trocar cor", "Na aparência desta entidade, uma cor (tinta) vira outra: cabelo, pele, roupa, olhos, escudo do time. Para desfazer, troque pela mesma. Os números são os das tintas (espaço Materiais › Cores).", [["entidade", "entidade", null], ["de", "num", 1.0], ["para", "num", 1.0]], [], ">então", func(p: CowPasso) -> String:
		var e: CowEntidade = p.e("entidade")
		if e == null:
			return "então"
		var t: Dictionary = (e.props.get("troca_tinta", {}) as Dictionary).duplicate() if e.props.get("troca_tinta") is Dictionary else {}
		var de := int(p.n("de"))
		var para := int(p.n("para"))
		if de == para:
			t.erase(str(de))
		else:
			t[str(de)] = para
		p.sim.mudar(e, "troca_tinta", t)
		return "então")
	_op("jog.material", "Jogador", "Trocar material", "Na aparência desta entidade, um material passa a ser desenhado como outro (ex.: Pedra vira Pedra quente). Para desfazer, troque pelo mesmo.", [["entidade", "entidade", null], ["de", "texto", "", MAT], ["para", "texto", "", MAT]], [], ">então", f_trocar_material)
	var EF := {"dica": "efeito"}
	_op("fx.mostrar", "Visual", "Mostrar efeito", "Solta um efeito (do espaço Efeitos) uma vez. Ligue uma entidade para ele nascer nela, ou um ponto. \"seguir\": o efeito anda junto com a entidade. Duração 0 = a do efeito.", [["efeito", "texto", "", EF], ["entidade", "entidade", null], ["ponto", "ponto", null], ["seguir", "sim_nao", false], ["duração", "num", 0.0]], [], ">então", f_mostrar_efeito)
	_op("fx.luz_ar", "Visual", "Luz e ar", "Muda a cor da luz, a névoa e o efeito no ar (folhas, neve, poeira) devagar, em \"segundos\". Fica assim até \"Voltar à luz do bioma\". Força e névoa de 0 a 1; cor como #ffd9a0.", [["cor da luz", "texto", "#ffffff"], ["força", "num", 0.3], ["névoa", "num", 0.0], ["cor da névoa", "texto", "#b8c4cc"], ["efeito no ar", "texto", "", EF], ["segundos", "num", 3.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.ar_regra = {"luz": p.t("cor da luz"), "luz_forca": p.n("força"), "nevoa": p.n("névoa"), "nevoa_cor": p.t("cor da névoa"), "efeito_ar": p.t("efeito no ar"), "segundos": p.n("segundos")}
		return "então")
	_op("fx.luz_bioma", "Visual", "Voltar à luz do bioma", "A luz e o ar voltam a ser os do bioma onde a câmera está (ou nenhum), devagar.", [["segundos", "num", 3.0]], [], ">então", func(p: CowPasso) -> String:
		if not p.sim.ar_regra.is_empty():
			p.sim.ar_volta = p.n("segundos")
			p.sim.ar_regra = {}
		return "então")
	_op("fx.clima", "Visual", "Mudar clima", "Começa um clima (chuva, neve...) agora, por tantas horas do jogo (0 = o tempo dele). Vazio = tempo limpo. Fica mesmo onde ele não costuma acontecer; depois o jogo volta a sortear.", [["clima", "texto", "", {"dica": "clima"}], ["horas", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var id := CowClima.achar(p.sim.projeto, p.t("clima"))
		if p.t("clima") != "" and id == "":
			p.avisar("Mudar clima: não achei o clima \"%s\"." % p.t("clima"))
			return "então"
		var h := p.n("horas")
		p.sim.mudar_clima(id, h * float(p.sim.projeto.calendario["segundos_por_hora"]) if h > 0.0 else CowClima.duracao(p.sim, id))
		return "então")
	_op("fx.clima_agora", "Visual", "Clima agora", "O clima de agora (\"limpo\" se nenhum) e quantas horas do jogo faltam para ele acabar.", [], [["clima", "texto"], ["horas", "num"]], "", func(p: CowPasso) -> Variant:
		return {"clima": CowClima.nome(p.sim.projeto, p.sim.clima), "horas": maxf(p.sim.clima_ate - p.sim.tempo, 0.0) / float(p.sim.projeto.calendario["segundos_por_hora"])})
	_op("fx.prender", "Visual", "Prender efeito", "A entidade passa a ter este efeito o tempo todo (fogo numa tocha, aura num herói). Vazio tira o efeito.", [["entidade", "entidade", null], ["efeito", "texto", "", EF]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar(p.e("entidade"), "efeito", p.t("efeito")); return "então")
	var ANIM := {"dica": "animacao"}
	var PARTE := {"dica": "parte"}
	_op("anim.tocar", "Animação", "Tocar animação", "Toca uma animação do espaço Animação nesta entidade (a peça dela precisa ter as partes que a animação mexe). Na mesma camada, a animação que estava some aos poucos. Velocidade 0 = a da animação.", [["entidade", "entidade", null], ["animação", "texto", "", ANIM], ["velocidade", "num", 0.0], ["repetir", "opcao", "como a animação", {"opcoes": ["como a animação", "sim", "não"]}]], [], ">então", f_tocar_animacao)
	_op("anim.parar", "Animação", "Parar animação", "Para uma animação aos poucos (em \"segundos\"). Vazio para todas.", [["entidade", "entidade", null], ["animação", "texto", "", ANIM], ["segundos", "num", 0.2]], [], ">então", func(p: CowPasso) -> String: p.sim.parar_animacao(p.e("entidade"), p.t("animação"), p.n("segundos")); return "então")
	_op("anim.tocando", "Animação", "Tocando animação?", "Se esta animação está tocando na entidade.", [["entidade", "entidade", null], ["animação", "texto", "", ANIM]], [["sim", "sim_nao"]], "", f_tocando_animacao)
	_op("anim.velocidade", "Animação", "Velocidade da animação", "Deixa uma animação que está tocando mais rápida ou mais lenta (1 = normal), sem pular: ex. andar mais rápido quando corre.", [["entidade", "entidade", null], ["animação", "texto", "", ANIM], ["velocidade", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.velocidade_animacao(p.e("entidade"), p.t("animação"), p.n("velocidade")); return "então")
	_op("anim.tempo", "Animação", "Tempo da animação", "Em que segundo a animação está agora e quanto já foi (0 a 1).", [["entidade", "entidade", null], ["animação", "texto", "", ANIM]], [["segundos", "num"], ["fração", "num"]], "", f_tempo_animacao)
	_op("anim.mexer", "Animação", "Mexer parte", "Mexe uma parte da peça por cima da animação, chegando lá em \"segundos\": cabeça olhando para alguém, braço apontando, roda girando. Giro em graus; posição em metros; tamanho multiplica (1 = normal).", [["entidade", "entidade", null], ["parte", "texto", "", PARTE], ["o que", "opcao", "giro", {"opcoes": ["giro", "posição", "tamanho"]}], ["x", "num", 0.0], ["y", "num", 0.0], ["z", "num", 0.0], ["segundos", "num", 0.2]], [], ">então", f_mexer_parte)
	_op("anim.soltar", "Animação", "Soltar parte", "Desfaz o que \"Mexer parte\" fez, voltando aos poucos. Vazio para todas as partes.", [["entidade", "entidade", null], ["parte", "texto", "", PARTE], ["segundos", "num", 0.2]], [], ">então", f_soltar_parte)
	_op("ev.marca", "Eventos", "Ao chegar na marca", "Quando uma animação tocando nesta entidade passa por uma marca da linha do tempo (o pé que pisa, a espada que acerta).", [["marca", "texto", "", {"dica": "marca", "fixo": true}]], [["animação", "texto"]], "*então")
	_op("ev.fim_animacao", "Eventos", "Ao terminar a animação", "Quando uma animação que não repete chega no fim.", [], [["animação", "texto"]], "*então")
	var SOM := {"dica": "som"}
	_op("som.tocar", "Som", "Tocar som", "Toca um som do Estúdio de Som. Com uma entidade (ou um ponto), o som sai daquele lugar: mais alto perto, do lado certo. Tom em semitons (12 = uma oitava acima; muda a rapidez junto).", [["som", "texto", "", SOM], ["entidade", "entidade", null], ["ponto", "ponto", null], ["volume", "num", 1.0], ["tom", "num", 0.0]], [], ">então", f_tocar_som)
	_op("som.parar", "Som", "Parar som", "Para os sons tocando nesta entidade (todos, ou só este).", [["entidade", "entidade", null], ["som", "texto", "", SOM]], [], ">então", func(p: CowPasso) -> String: p.sim.sons.append({"parar": p.t("som"), "entidade": p.e("entidade")}); return "então")
	_op("som.prender", "Som", "Prender som", "A entidade passa a fazer este som o tempo todo, repetindo (fogueira estalando, motor, cachoeira). Vazio tira.", [["entidade", "entidade", null], ["som", "texto", "", SOM]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar(p.e("entidade"), "som", p.t("som")); return "então")
	_op("som.musica", "Som", "Tocar música", "Troca a música (do Estúdio de Som), misturando em \"segundos\". As pistas ligadas a propriedades sobem e descem sozinhas.", [["música", "texto", "", {"dica": "musica"}], ["segundos", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.musica = {"id": str(CowMusica.achar(p.sim.projeto.musicas, p.t("música")).get("id", p.t("música"))), "desde": p.sim.tempo, "trans": p.n("segundos")}; return "então")
	_op("som.nota", "Som", "Tocar nota", "Toca um som como instrumento numa nota (Dó, Ré, Mi...), para música feita pelas regras. \"oitava\": 0 é o tom do som, 1 uma oitava acima, -1 abaixo.", [["som", "texto", "", SOM], ["nota", "opcao", "Dó", {"opcoes": CowSom.NOTAS}], ["oitava", "num", 0.0], ["entidade", "entidade", null], ["volume", "num", 1.0]], [], ">então", f_tocar_nota)
	_op("som.pista", "Som", "Volume da pista", "Muda o volume de uma pista da música tocando (0 = muda, 1 = cheia): os tambores entram quando a luta começa. Volume vazio (-1) devolve a pista ao normal.", [["pista", "texto", ""], ["volume", "num", 1.0]], [], ">então", f_volume_pista)
	_op("som.parar_musica", "Som", "Parar música", "A música some aos poucos.", [["segundos", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.musica = {"id": "", "desde": p.sim.tempo, "trans": p.n("segundos")}; return "então")
	_op("som.musica_agora", "Som", "Música tocando", "O nome da música tocando agora (vazio se nenhuma).", [], [["música", "texto"]], "", func(p: CowPasso) -> Variant: return str(CowMusica.achar(p.sim.projeto.musicas, str(p.sim.musica.get("id", ""))).get("nome", "")))
	var ENC := {"dica": "encaixe"}
	_op("fx.equipar", "Visual", "Equipar", "Prende uma peça num encaixe do esqueleto da entidade (espada na mão, elmo na cabeça, mochila nas costas): ela acompanha a parte quando o corpo se mexe. Os encaixes são feitos no espaço Animação › Esqueleto.", [["entidade", "entidade", null], ["encaixe", "texto", "", ENC], ["peça", "texto", "", {"dica": "peca"}]], [], ">então", f_equipar)
	_op("fx.desequipar", "Visual", "Desequipar", "Tira a peça presa num encaixe. Vazio tira tudo.", [["entidade", "entidade", null], ["encaixe", "texto", "", ENC]], [], ">então", f_desequipar)
	_op("fx.equipado", "Visual", "Equipado em", "A peça presa num encaixe (vazio se nenhuma).", [["entidade", "entidade", null], ["encaixe", "texto", "", ENC]], [["peça", "texto"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return str((e.props.get("equipar", {}) as Dictionary).get(p.t("encaixe"), "")) if e and e.props.get("equipar") is Dictionary else "")
	var CENA := {"dica": "cena"}
	_op("cena.tocar", "Cenas", "Tocar cena", "Começa uma cena (cinemática) do espaço Telas › Cenas: câmera, personagens andando, falas, sons, legendas e transições numa linha do tempo.", [["cena", "texto", "", CENA]], [], ">então", func(p: CowPasso) -> String: p.sim.tocar_cena(p.t("cena")); return "então")
	_op("cena.parar", "Cenas", "Parar cena", "Termina a cena agora. \"pular\": quem ia andar chega direto ao lugar final.", [["pular", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String: p.sim.parar_cena(p.b("pular")); return "então")
	_op("cena.em", "Cenas", "Em cena?", "Se uma cena está tocando agora.", [], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.em_cena())

	# --- Missões ----------------------------------------------------------------------------
	var MIS := {"dica": "missao"}
	_op("ev.missao", "Eventos", "Quando uma missão...", "Quando uma missão começa, é concluída, falha ou cumpre um objetivo. Sem nome, vale para qualquer missão. Ponha no Mundo (ou em quem precisar saber).", [["quando", "opcao", "é concluída", {"opcoes": ["começa", "é concluída", "falha", "cumpre um objetivo"], "fixo": true}], ["missão", "texto", "", MIS]], [["missão", "texto"], ["objetivo", "texto"]], "*então")
	_op("mis.comecar", "Missões", "Começar missão", "Começa uma missão do espaço Telas › Missões. O jogo confere os objetivos sozinho.", [["missão", "texto", "", MIS]], [], ">começou,já estava", func(p: CowPasso) -> String: return "começou" if CowMissao.comecar(p.sim, _missao(p)) else "já estava")
	_op("mis.concluir", "Missões", "Concluir missão", "Dá a missão como concluída agora (mesmo faltando objetivos).", [["missão", "texto", "", MIS]], [], ">então", func(p: CowPasso) -> String: CowMissao.terminar(p.sim, _missao(p), true); return "então")
	_op("mis.falhar", "Missões", "Falhar missão", "Dá a missão como falhada agora.", [["missão", "texto", "", MIS]], [], ">então", func(p: CowPasso) -> String: CowMissao.terminar(p.sim, _missao(p), false); return "então")
	_op("mis.cumprir", "Missões", "Cumprir objetivo", "Marca um objetivo como cumprido: pelo número (1 é o primeiro) ou pelo texto dele. Para os objetivos do tipo \"Uma regra diz que cumpriu\".", [["missão", "texto", "", MIS], ["objetivo", "qualquer", 1.0]], [], ">cumpriu,não", f_cumprir)
	_op("mis.estado", "Missões", "Como está a missão", "O estado (nenhum, ativa, concluída, falhou), o objetivo de agora (com \"3/5\") e quanto já fez (0 a 1).", [["missão", "texto", "", MIS]], [["estado", "texto"], ["ativa", "sim_nao"], ["concluída", "sim_nao"], ["objetivo", "texto"], ["progresso", "num"]], "", f_missao_estado)
	_op("mis.objetivos", "Missões", "Objetivos da missão", "Os objetivos como frases (\"✓ Falar com a ferreira\", \"Derrotar lobos (3/5)\"). Em ordem, mostra só até o de agora; com \"todos\", todos.", [["missão", "texto", "", MIS], ["todos", "sim_nao", false]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowMissao.frases(p.sim, _missao(p), p.b("todos")))
	_op("mis.ativas", "Missões", "Missões ativas", "Os nomes das missões que estão acontecendo.", [], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return p.sim.missoes.keys().filter(func(k: String) -> bool: return p.sim.missoes[k]["estado"] == "ativa" and p.sim.projeto.missoes.has(k)).map(func(k: String) -> String: return str(p.sim.projeto.missoes[k].get("nome", k))))

	# --- Física: corpos, forças, pulos, cordas ---------------------------------------------
	_op("ev.encostar", "Eventos", "Ao encostar", "Quando uma coisa em movimento pela física (empurrada, pulando, com força) encosta em outra, pelo \"raio\" das duas (0,5 m se não tiver). Vale para as duas.", [], [["em", "entidade"]], "*então")
	_op("fis.impulso", "Física", "Impulso", "Um empurrão de uma vez numa direção (e para cima). Quanto mais \"massa\", menos anda. Desliza sem atravessar paredes, quica pelo \"quica\" e para pelo \"atrito\".", [["entidade", "entidade", null], ["direção", "ponto", null], ["força", "num", 8.0], ["para cima", "num", 0.0]], [], ">então", f_impulso)
	_op("fis.forca", "Física", "Força contínua", "Empurra um pouco a cada quadro (vento, correnteza, ímã, motor, nadar). Use em \"A cada quadro\": vale enquanto continuar sendo chamada. Divide pela \"massa\".", [["entidade", "entidade", null], ["força", "ponto", null], ["vezes", "num", 1.0]], [], ">então", f_forca)
	_op("fis.pular", "Física", "Pular", "Pula até tantos metros de altura se estiver no chão. Usa a \"gravidade\" da entidade (ou a do mundo, se ela não tiver).", [["entidade", "entidade", null], ["altura", "num", 1.5]], [], ">pulou,no ar", f_pular)
	_op("fis.no_chao", "Física", "Está no chão?", "Sim se a entidade não está no ar (pulando, caindo, voando).", [["entidade", "entidade", null]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e != null and (not (e.props.get("posicao") is Vector3) or (e.props["posicao"] as Vector3).y <= 0.01))
	_op("fis.velocidade", "Física", "Velocidade", "Para onde e quão rápido (metros por segundo) a entidade está indo pela física.", [["entidade", "entidade", null]], [["velocidade", "ponto"], ["rapidez", "num"]], "", f_velocidade)
	_op("fis.parar", "Física", "Parar o movimento", "Zera a velocidade e as forças da entidade.", [["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String: var e := p.e("entidade"); p.sim.mudar(e, "velocidade", Vector3.ZERO); return "então")
	var FILA := ["fila", "texto", "Combate", {"dica": "fila"}]
	var fila_de := func(p: CowPasso) -> Dictionary: return p.sim.filas.get(p.t("fila"), {})
	_op("tur.criar", "Turnos", "Criar fila de turnos", "Uma fila de quem joga (combate por turnos, cartas, tabuleiro, estratégia, eventos). \"ordenar por\": uma propriedade (iniciativa, velocidade: maior primeiro), \"sorte\" ou vazio. Modo: um por vez, por grupos (o grupo todo joga junto) ou todos juntos (a vez acaba quando todos dizem \"Pronto\"). Fases: nomes com vírgula (mover, agir). Pontos de ação dados a cada vez (0 = nenhum). \"pausar quem espera\": quem não está na vez fica parado. \"acabar quando sobrar um grupo\": a fila acaba sozinha.", [FILA, ["participantes", "lista", []], ["ordenar por", "texto", "iniciativa", PROP], ["modo", "opcao", "um por vez", {"opcoes": CowTurnos.MODOS}], ["propriedade do grupo", "texto", "grupo", PROP], ["fases", "texto", ""], ["pontos por vez", "num", 0.0], ["propriedade dos pontos", "texto", "pontos_acao", PROP], ["pausar quem espera", "sim_nao", false], ["acabar quando sobrar um grupo", "sim_nao", false], ["começar já", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String:
		var fases := Array(p.t("fases").split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
		var lst: Variant = p.v("participantes")
		var f := CowTurnos.nova(p.t("fila"), (lst as Array).duplicate() if lst is Array else [], {"modo": p.t("modo"), "grupo_prop": p.t("propriedade do grupo"), "fases": fases,
			"pontos": p.n("pontos por vez"), "pontos_prop": p.t("propriedade dos pontos"), "pausar_quem_espera": p.v("pausar quem espera") == true, "fim_um_grupo": p.v("acabar quando sobrar um grupo") == true})
		CowTurnos.ordenar(p.sim, f, p.t("ordenar por"))
		p.sim.filas[p.t("fila")] = f
		if p.v("começar já") != false:
			p.sim.turnos_comecar(f)
		return "então")
	_op("tur.comecar", "Turnos", "Começar os turnos", "Começa (ou recomeça) a fila: rodada 1, a vez do primeiro.", [FILA], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_comecar(f)
		return "então")
	_op("tur.passar", "Turnos", "Passar a vez", "A vez vai para o próximo (ou o próximo grupo). Quando todos jogaram, começa outra rodada.", [FILA], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_passar(f)
		return "então")
	_op("tur.fase", "Turnos", "Próxima fase", "Vai para a próxima fase da vez (mover → agir → fim); depois da última, a vez passa.", [FILA], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_proxima_fase(f)
		return "então")
	_op("tur.pronto", "Turnos", "Pronto (terminei)", "Nos modos \"todos\" e \"grupos\": esta entidade terminou a vez dela; quando todos da vez terminarem, a vez passa sozinha (ações ao mesmo tempo).", [FILA, ["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_pronto(f, p.e("entidade"))
		return "então")
	_op("tur.parar", "Turnos", "Parar os turnos", "A fila acaba (fim do combate, da partida). Avisa \"Ao terminar os turnos\" com o vencedor que você disser.", [FILA, ["vencedor", "texto", ""]], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_parar(f, p.t("vencedor"))
		return "então")
	_op("tur.vez", "Turnos", "De quem é a vez", "Quem joga agora (no modo por grupos ou todos, \"todos da vez\" tem a lista), a rodada, a fase e o grupo.", [FILA], [["quem", "entidade"], ["todos da vez", "lista"], ["rodada", "num"], ["fase", "texto"], ["grupo", "texto"], ["ativa", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var f: Dictionary = fila_de.call(p)
		if f.is_empty():
			return {"quem": null, "todos da vez": [], "rodada": 0.0, "fase": "", "grupo": "", "ativa": false}
		var at := CowTurnos.ativos(p.sim, f)
		return {"quem": at[0] if not at.is_empty() else null, "todos da vez": at, "rodada": float(f["rodada"]), "fase": p.sim._nome_fase(f),
			"grupo": CowTurnos.grupo_de(p.sim, f, at[0]) if not at.is_empty() else "", "ativa": bool(f["ativa"])})
	_op("tur.e_vez", "Turnos", "É a vez dele?", "Se esta entidade está jogando agora nesta fila.", [FILA, ["entidade", "entidade", null]], [["é", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var f: Dictionary = fila_de.call(p)
		return not f.is_empty() and bool(f["ativa"]) and CowTurnos.ativos(p.sim, f).has(p.e("entidade")))
	_op("tur.gastar", "Turnos", "Gastar pontos de ação", "Tira pontos (de \"propriedade\") se tiver o bastante: sai por \"gastou\" ou \"faltou\" (andar custa 1, atacar custa 2...).", [["entidade", "entidade", null], ["quanto", "num", 1.0], ["propriedade", "texto", "pontos_acao", PROP]], [["sobrou", "num"]], ">gastou,faltou", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var tem := float(p.sim.ler(e, p.t("propriedade"))) if e and (p.sim.ler(e, p.t("propriedade")) is float) else 0.0
		if tem + 0.0001 < p.n("quanto"):
			p.sai("sobrou", tem)
			return "faltou"
		p.sim.mudar(e, p.t("propriedade"), tem - p.n("quanto"))
		p.sai("sobrou", tem - p.n("quanto"))
		return "gastou")
	_op("tur.entrar", "Turnos", "Entrar na fila", "Põe alguém na fila: no fim, logo depois de quem joga agora, ou na ordem da propriedade.", [FILA, ["entidade", "entidade", null], ["onde", "opcao", "no fim", {"opcoes": ["no fim", "em seguida", "na ordem"]}], ["ordenar por", "texto", "iniciativa", PROP]], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		var e := p.e("entidade")
		if f.is_empty() or e == null or (f["participantes"] as Array).has(e):
			return "então"
		var l: Array = f["participantes"]
		match p.t("onde"):
			"em seguida":
				l.insert(mini(int(f["vez"]) % maxi(l.size(), 1) + 1, l.size()), e)
			"na ordem":
				var atual: Variant = l[int(f["vez"]) % l.size()] if not l.is_empty() else null
				l.append(e)
				CowTurnos.ordenar(p.sim, f, p.t("ordenar por"))
				if atual != null:
					f["vez"] = l.find(atual)
			_:
				l.append(e)
		return "então")
	_op("tur.sair", "Turnos", "Sair da fila", "Tira alguém da fila (fugiu, foi derrotado). Se era a vez dele, a vez passa.", [FILA, ["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		var e := p.e("entidade")
		if f.is_empty() or e == null:
			return "então"
		var l: Array = f["participantes"]
		var i := l.find(e)
		if i < 0:
			return "então"
		var era := CowTurnos.ativos(p.sim, f).has(e) and str(f["modo"]) == "um por vez"
		l.remove_at(i)
		p.sim.pausados.erase(e.id)
		if i < int(f["vez"]) % maxi(l.size() + 1, 1):
			f["vez"] = int(f["vez"]) - 1
		if era and bool(f["ativa"]):
			f["vez"] = int(f["vez"]) - 1
			p.sim.turnos_passar(f)
		return "então")
	_op("tur.participantes", "Turnos", "Quem está na fila", "Os participantes vivos da fila (só de um grupo, se escrever) e quantos são.", [FILA, ["grupo", "texto", ""]], [["lista", "lista"], ["quantos", "num"]], "", func(p: CowPasso) -> Variant:
		var f: Dictionary = fila_de.call(p)
		var l := CowTurnos.vivos(f) if not f.is_empty() else []
		if p.t("grupo") != "":
			l = l.filter(func(e: CowEntidade) -> bool: return CowTurnos.grupo_de(p.sim, f, e) == p.t("grupo"))
		return {"lista": l, "quantos": float(l.size())})
	_op("tur.planejar", "Turnos", "Planejar ação", "Guarda uma ação para acontecer junto com as outras (todos escolhem, depois tudo acontece): \"Resolver as ações planejadas\" avisa cada uma, da maior prioridade para a menor.", [FILA, ["entidade", "entidade", null], ["ação", "texto", "atacar"], ["valor", "qualquer", null], ["prioridade", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			(f["planos"] as Array).append([p.n("prioridade"), p.e("entidade"), p.t("ação"), p.v("valor")])
		return "então")
	_op("tur.resolver", "Turnos", "Resolver as ações planejadas", "Tudo o que foi planejado acontece agora, em ordem de prioridade: \"Ao resolver ação planejada\" para cada uma.", [FILA], [], ">então", func(p: CowPasso) -> String:
		var f: Dictionary = fila_de.call(p)
		if not f.is_empty():
			p.sim.turnos_resolver(f)
		return "então")
	_op("tur.pausar", "Turnos", "Pausar coisas", "Para (ou solta) entidades: sem \"A cada\", \"A cada quadro\", mente, física e caminho, enquanto o resto do mundo continua (pausa seletiva).", [["entidade ou lista", "qualquer", null], ["pausar", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String:
		var alvo: Variant = p.v("entidade ou lista")
		var l: Array = alvo if alvo is Array else ([alvo] if alvo is CowEntidade else [p.q.eu])
		for e: Variant in l:
			if e is CowEntidade:
				if p.v("pausar") != false:
					p.sim.pausados[(e as CowEntidade).id] = true
				else:
					p.sim.pausados.erase((e as CowEntidade).id)
		return "então")
	_op("fis.ligar", "Física", "Ligar (física)", "Liga uma coisa a outra (ou a um ponto do mundo) e a ligação fica valendo sozinha: rígida (solda), corda, corrente (com elos de um modelo seu), mola, dobradiça (porta, ponte levadiça: eixo de pé ou deitado), eixo (roda, moinho), esférica (pêndulo), trilho e pistão (elevador). \"eixo\": vertical, x ou z. Motor: \"velocidade\" (graus/s ou m/s) e \"força\". Limites: graus na dobradiça, metros no trilho e no pistão. \"resistência\" > 0: a ligação rompe quando força demais (Ao romper a ligação). Sai a ligação (para o motor, o pistão e desfazer).", [["entidade", "entidade", null], ["tipo", "opcao", "dobradica", {"opcoes": CowLigacoes.TIPOS.map(func(t: Array) -> String: return str(t[0]))}], ["presa a", "qualquer", null], ["âncora", "ponto", null], ["eixo", "opcao", "vertical", {"opcoes": ["vertical", "x", "z"]}], ["comprimento", "num", -1.0], ["rigidez", "num", 20.0], ["amortecimento", "num", 2.0], ["velocidade", "num", 0.0], ["força", "num", 0.0], ["mínimo", "num", 0.0], ["máximo", "num", 0.0], ["resistência", "num", 0.0], ["peso", "sim_nao", false], ["elos", "num", 0.0], ["modelo dos elos", "texto", "", {"dica": "modelo"}]], [["ligação", "num"]], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var outro: Variant = p.v("presa a")
		var b: CowEntidade = outro if outro is CowEntidade and (outro as CowEntidade).viva else null
		var anc: Vector3
		if p.v("âncora") is Vector3:
			anc = p.v("âncora")
		elif outro is Vector3:
			anc = outro
		elif b:
			anc = b.props.get("posicao", Vector3.ZERO)
		else:
			anc = e.props.get("posicao", Vector3.ZERO) if e else Vector3.ZERO
		var eixo: Vector3 = {"vertical": Vector3.UP, "x": Vector3.RIGHT, "z": Vector3.BACK}.get(p.t("eixo"), Vector3.UP)
		var l := p.sim.ligar(p.t("tipo"), e, b, anc, {"eixo": eixo, "comprimento": p.n("comprimento"), "rigidez": p.n("rigidez"), "amortecimento": p.n("amortecimento"),
			"velocidade": p.n("velocidade"), "forca": p.n("força"), "min": p.n("mínimo"), "max": p.n("máximo"), "resistencia": p.n("resistência"), "peso": p.v("peso") == true,
			"elos": int(p.n("elos")), "modelo_elo": p.t("modelo dos elos")})
		p.sai("ligação", float(l.get("id", 0)))
		return "então")
	_op("fis.motor", "Física", "Motor da ligação", "Liga, muda ou desliga o motor de uma dobradiça ou eixo (graus por segundo; força 0 = solto) — abrir a porta, girar o moinho, baixar a ponte.", [["ligação", "num", 0.0], ["velocidade", "num", 90.0], ["força", "num", 300.0]], [], ">então", func(p: CowPasso) -> String:
		var l := p.sim.ligacao(int(p.n("ligação")))
		if not l.is_empty():
			l["velocidade"] = p.n("velocidade")
			l["forca"] = p.n("força")
		return "então")
	_op("fis.pistao", "Física", "Mover pistão", "Leva o pistão (ou elevador) até uma posição entre o mínimo (0) e o máximo (1), na velocidade escolhida (m/s).", [["ligação", "num", 0.0], ["até", "num", 1.0], ["velocidade", "num", 1.5]], [], ">então", func(p: CowPasso) -> String:
		var l := p.sim.ligacao(int(p.n("ligação")))
		if not l.is_empty():
			l["alvo"] = clampf(p.n("até"), 0.0, 1.0)
			l["velocidade"] = p.n("velocidade")
		return "então")
	_op("fis.ligacao_info", "Física", "Ligação: como está", "O ângulo (dobradiça, eixo), a extensão (trilho, pistão, em metros), o esforço de agora e se ela ainda existe.", [["ligação", "num", 0.0]], [["ângulo", "num"], ["extensão", "num"], ["esforço", "num"], ["existe", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var l := p.sim.ligacao(int(p.n("ligação")))
		return {"ângulo": float(l.get("angulo", 0.0)), "extensão": float(l.get("ext", 0.0)), "esforço": float(l.get("esforco", 0.0)), "existe": not l.is_empty()})
	_op("fis.desligar", "Física", "Desfazer ligação", "Solta (a corrente cai).", [["ligação", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var l := p.sim.ligacao(int(p.n("ligação")))
		if not l.is_empty():
			l["rompida"] = true
		return "então")
	_op("fis.corda", "Física", "Corda", "Prende a entidade a um ponto ou a outra entidade: se passar do comprimento, volta (corda, coleira, corrente, balanço). Use em \"A cada quadro\". \"puxa os dois\": a outra também é puxada.", [["entidade", "entidade", null], ["presa a", "qualquer", null], ["comprimento", "num", 3.0], ["puxa os dois", "sim_nao", false]], [], ">esticada,solta", f_corda)

	# --- IA: mentes, percepção, memória, relações, grupos e aprendizado ------------------
	var CMP := {"dica": "comportamento"}
	var ASS := {"dica": "assunto"}
	var GRP := {"dica": "grupo"}
	var REL := {"dica": "relacao"}
	_op("ev.perceber", "Eventos", "Ao perceber alguém", "Quando alguém entra no que a entidade vê ou ouve (a mente dela, no espaço IA, diz até onde e o que ela percebe).", [], [["quem", "entidade"], ["sentido", "texto"], ["metros", "num"]], "*então")
	_op("ev.perder", "Eventos", "Ao perder de vista", "Quando alguém que ela percebia sai do que ela vê e ouve.", [], [["quem", "entidade"]], "*então")
	_op("ev.saber", "Eventos", "Ao ficar sabendo", "Quando alguém conta uma lembrança para ela (caixinha \"Contar para quem está perto\").", [], [["assunto", "texto"], ["valor", "qualquer"], ["quem", "entidade"]], "*então")
	_op("ia.decidir", "IA", "Decidir agora", "A mente dá nota aos comportamentos e põe a entidade no estado do melhor, agora (sem esperar a próxima vez que ela pensa).", [["entidade", "entidade", null]], [["comportamento", "texto"]], ">então", f_decidir)
	_op("ia.comportamento", "IA", "O que está fazendo", "O comportamento (o estado) dela agora e a nota que ele teve na última decisão.", [["entidade", "entidade", null]], [["comportamento", "texto"], ["nota", "num"]], "", f_comportamento)
	_op("ia.nota", "IA", "Nota de um comportamento", "A nota que a mente deu a este comportamento na última decisão (de 0 a 1, vezes o peso dele).", [["entidade", "entidade", null], ["comportamento", "texto", "", CMP]], [["nota", "num"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return float(e.ia.get("pts", {}).get(p.t("comportamento"), 0.0)) if e else 0.0)
	_op("ia.ligar", "IA", "Ligar ou desligar a mente", "Desligada, a mente não escolhe comportamento (as necessidades e a percepção continuam). Para o jogador controlar alguém, ou para um estado posto pelas regras ficar.", [["entidade", "entidade", null], ["ligada", "sim_nao", true]], [], ">então", f_ligar_mente)
	_op("ia.percebe", "IA", "Percebe?", "Se a entidade está vendo ou ouvindo o alvo agora.", [["entidade", "entidade", null], ["alvo", "entidade", null]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e != null and CowIA.percebe(e, p.e("alvo")))
	_op("ia.percebidos", "IA", "Quem percebe", "Todos que a entidade vê ou ouve agora. Com modelo, só desse modelo.", [["entidade", "entidade", null], ["modelo", "texto", "", MOD]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return CowIA.percebidos(p.sim, e, p.t("modelo")) if e else [])
	_op("ia.lembrar", "IA", "Lembrar", "Guarda uma lembrança: um assunto com um valor (um lugar, alguém, um número). \"por\": quantos segundos ela dura (0 = para sempre). \"importância\": as menos importantes são esquecidas primeiro (limite e esquecimento da mente).", [["entidade", "entidade", null], ["assunto", "texto", "", ASS], ["valor", "qualquer", null], ["por", "num", 0.0], ["importância", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: CowIA.lembrar(p.sim, p.e("entidade"), p.t("assunto"), p.v("valor"), p.n("por"), p.n("importância")); return "então")
	_op("ia.lembranca", "IA", "Lembrança", "O que a entidade lembra deste assunto, há quantos segundos, com que certeza (1 = viu; menos = ouviu dizer) e quem contou.", [["entidade", "entidade", null], ["assunto", "texto", "", ASS]], [["tem", "sim_nao"], ["valor", "qualquer"], ["há", "num"], ["certeza", "num"], ["quem contou", "entidade"], ["importância", "num"]], "", f_lembranca)
	_op("ia.esquecer", "IA", "Esquecer", "Apaga a lembrança deste assunto.", [["entidade", "entidade", null], ["assunto", "texto", "", ASS]], [], ">então", f_esquecer)
	_op("ia.contar", "IA", "Contar para quem está perto", "Passa uma lembrança para quem tem mente (ou é do modelo) até tantos metros. Eles passam a lembrar (acreditando um pouco menos: certeza vezes \"confiança\") e recebem \"Ao ficar sabendo\". Boato, alarme, fofoca.", [["entidade", "entidade", null], ["assunto", "texto", "", ASS], ["raio", "num", 8.0], ["modelo", "texto", "", MOD], ["confiança", "num", 0.7]], [["ouviram", "num"]], ">então", func(p: CowPasso) -> String: var e := p.e("entidade"); p.sai("ouviram", float(CowIA.contar(p.sim, e, p.t("assunto"), p.n("raio"), p.t("modelo"), p.n("confiança"))) if e else 0.0); return "então")
	_op("ia.relacao", "IA", "Relação", "O que uma entidade sente pela outra, de −100 a 100, num tipo que você escolhe (amizade, medo, respeito, dívida...). Começa em 0.", [["de", "entidade", null], ["com", "entidade", null], ["tipo", "texto", "amizade", REL]], [["valor", "num"]], "", func(p: CowPasso) -> Variant: return CowIA.relacao(p.e("de"), p.e("com"), p.t("tipo")))
	_op("ia.mudar_relacao", "IA", "Mudar relação", "Soma na relação (ela fica entre −100 e 100). \"mútua\": muda nos dois sentidos.", [["de", "entidade", null], ["com", "entidade", null], ["tipo", "texto", "amizade", REL], ["quanto", "num", 10.0], ["mútua", "sim_nao", false]], [], ">então", func(p: CowPasso) -> String: CowIA.mudar_relacao(p.e("de"), p.e("com"), p.t("tipo"), p.n("quanto"), p.b("mútua")); return "então")
	_op("ia.preferido", "IA", "Quem mais (ou menos) sente", "Entre quem a entidade conhece, quem tem a relação maior neste tipo (ou a menor, sem \"mais\"). O melhor amigo, o maior inimigo.", [["entidade", "entidade", null], ["tipo", "texto", "amizade", REL], ["mais", "sim_nao", true]], [["entidade", "entidade"], ["valor", "num"]], "", f_preferido)
	_op("ia.entrar_grupo", "IA", "Entrar no grupo", "Põe a entidade num grupo com nome (bando, vila, time, família). Ela pode estar em vários.", [["entidade", "entidade", null], ["grupo", "texto", "", GRP]], [], ">então", func(p: CowPasso) -> String: CowIA.entrar_grupo(p.sim, p.e("entidade"), p.t("grupo")); return "então")
	_op("ia.sair_grupo", "IA", "Sair do grupo", "Tira a entidade do grupo.", [["entidade", "entidade", null], ["grupo", "texto", "", GRP]], [], ">então", func(p: CowPasso) -> String: CowIA.sair_grupo(p.sim, p.e("entidade"), p.t("grupo")); return "então")
	_op("ia.membros", "IA", "Membros do grupo", "Todas as entidades do grupo.", [["grupo", "texto", "", GRP]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowIA.membros(p.sim, p.t("grupo")))
	_op("ia.no_grupo", "IA", "Está no grupo?", "Se a entidade está no grupo.", [["entidade", "entidade", null], ["grupo", "texto", "", GRP]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e != null and (p.sim.grupos.get(p.t("grupo"), {}) as Dictionary).has(e.id))
	_op("ia.bando", "IA", "Andar em bando", "Um passo junto com o grupo: chega perto dos outros, não encosta (\"espaço\" em metros), vira para onde eles viram e, com alvo (ponto ou entidade), vai junto para lá. Use em \"A cada quadro\" ou \"A cada\".", [["entidade", "entidade", null], ["grupo", "texto", "", GRP], ["passo", "num", 0.1], ["vizinhos", "num", 8.0], ["espaço", "num", 1.5], ["alvo", "qualquer", null]], [], ">andou,parado", func(p: CowPasso) -> String: var e := p.e("entidade"); return "andou" if e and CowIA.bando(p.sim, e, p.t("grupo"), p.n("passo"), p.n("vizinhos"), p.n("espaço"), p.v("alvo")) else "parado")
	_op("ia.fugir", "IA", "Fugir de", "Um passo para longe de um ponto ou de alguém (sem atravessar paredes). Segue por \"longe\" quando já está a tantos metros.", [["entidade", "entidade", null], ["de", "qualquer", null], ["passo", "num", 0.2], ["distância", "num", 12.0]], [], ">fugindo,longe", f_fugir)
	_op("ia.reforcar", "IA", "Aprender", "A entidade passa a gostar mais (quanto > 0) ou menos (quanto < 0) de um comportamento: a nota dele vai vezes 1 + o que ela aprendeu. Ex.: comeu e passou mal, −0,3 em \"comer\".", [["entidade", "entidade", null], ["comportamento", "texto", "", CMP], ["quanto", "num", 0.1]], [], ">então", f_reforcar)
	_op("ia.terminar", "IA", "Terminar ação", "A ação que a mente mandou fazer (árvore, estados ou plano) acabou: deu certo ou falhou. Ponha no fim do que a regra faz em \"Ao entrar no estado\" (comeu, chegou, abriu a porta).", [["entidade", "entidade", null], ["deu certo", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String: CowDecisao.terminar(p.sim, p.e("entidade"), p.b("deu certo")); return "então")
	_op("ia.sinal", "IA", "Avisar a mente", "Dá um sinal para a mente (ouviu barulho, foi atacada, viu fogo): as condições \"sinal\" das árvores, estados e planos veem há quanto tempo, e ela pensa já.", [["entidade", "entidade", null], ["sinal", "texto", "barulho"]], [], ">então", func(p: CowPasso) -> String: CowIA.sinal(p.sim, p.e("entidade"), p.t("sinal")); return "então")
	_op("ia.dar_ordem", "IA", "Dar ordem ao grupo", "Uma ordem para todos do grupo (atacar, recuar, colher, voltar para a vila), com um alvo opcional (alguém ou um lugar). Vale até a próxima. As mentes veem pela condição \"ordem do grupo\" e podem andar até o alvo.", [["grupo", "texto", "", GRP], ["ordem", "texto", "atacar"], ["alvo", "qualquer", null], ["quem manda", "entidade", null]], [["receberam", "num"]], ">então", func(p: CowPasso) -> String: p.sai("receberam", float(CowIA.dar_ordem(p.sim, p.t("grupo"), p.t("ordem"), p.v("alvo"), p.e("quem manda")))); return "então")
	_op("ia.ordem", "IA", "Ordem que recebeu", "A ordem do grupo que vale para a entidade (a mais nova entre os grupos dela).", [["entidade", "entidade", null]], [["ordem", "texto"], ["alvo", "qualquer"], ["grupo", "texto"], ["há", "num"]], "", f_ordem)
	_op("ia.lider", "IA", "Líder do grupo", "Quem manda no grupo (o escolhido, ou o primeiro que entrou).", [["grupo", "texto", "", GRP]], [["entidade", "entidade"]], "", func(p: CowPasso) -> Variant: return CowIA.lider(p.sim, p.t("grupo")))
	_op("ia.escolher_lider", "IA", "Escolher líder", "Põe alguém como quem manda no grupo (ele entra no grupo se não estava).", [["grupo", "texto", "", GRP], ["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		if e and p.t("grupo") != "":
			CowIA.entrar_grupo(p.sim, e, p.t("grupo"))
			p.sim.lideres[p.t("grupo")] = e.id
		return "então")
	_op("ia.reputacao", "IA", "Reputação", "O que um grupo acha de alguém: a média da relação dos membros com ele (num tipo: amizade, respeito, medo...). Para vilas, reinos, guildas, facções.", [["alvo", "entidade", null], ["grupo", "texto", "", GRP], ["tipo", "texto", "amizade", REL]], [["valor", "num"]], "", func(p: CowPasso) -> Variant: return CowIA.reputacao(p.sim, p.e("alvo"), p.t("grupo"), p.t("tipo")))
	_op("ia.plano", "IA", "Plano dela", "O objetivo que a mente escolheu, as ações do plano e a da vez (mente com Plano).", [["entidade", "entidade", null]], [["objetivo", "texto"], ["ações", "lista"], ["agora", "texto"]], "", f_plano)
	_op("ia.estado_mente", "IA", "Estado da mente", "Em que estado da máquina de estados ela está (mente com Estados).", [["entidade", "entidade", null]], [["estado", "texto"], ["há", "num"]], "", func(p: CowPasso) -> Variant:
		var e := p.e("entidade")
		var st: Dictionary = e.ia.get("fsm", {}) if e and not e.ia.is_empty() else {}
		return {"estado": str(st.get("atual", "")), "há": p.sim.tempo - float(st.get("desde", p.sim.tempo))})
	_op("ia.ir_estado", "IA", "Mudar estado da mente", "Põe a máquina de estados dela neste estado agora (ignora as transições).", [["entidade", "entidade", null], ["estado", "texto", "", EST]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		if e:
			var c := CowDecisao.contexto(p.sim, e, p.sim.mente_do(e), func(_t: Dictionary) -> float: return 0.0)
			if not (c["d"] as Dictionary).has("fsm"):
				(c["d"] as Dictionary)["fsm"] = {}
			CowDecisao._entrar(c, p.t("estado"), "regra")
			e.ia["prox"] = p.sim.tempo
		return "então")
	_op("ia.por_que", "IA", "Por que está fazendo", "O caminho da decisão de agora (ex.: \"Prioridades › Fugir\") e a última coisa que ela decidiu.", [["entidade", "entidade", null]], [["motivo", "texto"], ["última", "texto"]], "", func(p: CowPasso) -> Variant:
		var e := p.e("entidade")
		if e == null or e.ia.is_empty():
			return {"motivo": "", "última": ""}
		var h: Array = e.ia.get("hist", [])
		return {"motivo": str(e.ia.get("mot", "")), "última": str(h[-1][1]) if not h.is_empty() else ""})
	_op("ia.por_quadro", "IA", "Mentes por quadro", "No máximo tantas mentes decidem em cada quadro (0 = sem limite); as outras esperam o próximo. Com milhares de entidades, segura os quadros pesados (ponha no Mundo, ao nascer).", [["quantas", "num", 150.0]], [], ">então", func(p: CowPasso) -> String: p.sim.ia_por_quadro = maxi(int(p.n("quantas")), 0); return "então")
	_op("ev.planejou", "Eventos", "Ao fazer um plano", "Quando a mente (com Plano) faz um plano novo: o objetivo e as ações em ordem.", [], [["objetivo", "texto"], ["passos", "lista"]], "*então")
	_op("ev.estado_mente", "Eventos", "Ao mudar o estado da mente", "Quando a máquina de estados da mente muda de estado (de \"antes\" para \"depois\").", [], [["antes", "texto"], ["depois", "texto"]], "*então")
	_op("ia.aprendido", "IA", "O que aprendeu", "Quanto a entidade aprendeu a gostar (+) ou não (−) de um comportamento.", [["entidade", "entidade", null], ["comportamento", "texto", "", CMP]], [["valor", "num"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return float(e.ia.get("apr", {}).get(p.t("comportamento"), 0.0)) if e else 0.0)
	_op("ev.fim_cena", "Eventos", "Ao terminar a cena", "Quando uma cena chega no fim (ou é pulada). Ponha no Mundo ou em quem precisar saber.", [], [["cena", "texto"]], "*então")
	var MATC := {"dica": "material"}
	_op("con.parede", "Construção", "Construir parede", "Cria uma parede de um ponto a outro (para jogos com construção, ou geradores de casas). O jogo decide custos e regras antes de chamar.", [["de", "ponto", null], ["até", "ponto", null], ["altura", "num", 3.0], ["espessura", "num", 0.2], ["material", "texto", "Madeira", MATC], ["tinta", "num", 19.0]], [["parede", "entidade"]], ">então", f_con_parede)
	_op("con.piso", "Construção", "Construir piso", "Cria um piso retangular com o meio no ponto.", [["meio", "ponto", null], ["largura", "num", 4.0], ["fundo", "num", 4.0], ["material", "texto", "Madeira", MATC], ["tinta", "num", 18.0]], [["piso", "entidade"]], ">então", f_con_piso)
	_op("con.telhado", "Construção", "Construir telhado", "Cria um telhado de duas águas sobre um retângulo. \"altura\": onde ele começa (em cima das paredes).", [["meio", "ponto", null], ["largura", "num", 4.0], ["fundo", "num", 4.0], ["altura", "num", 3.0], ["inclinação", "num", 0.7], ["material", "texto", "Telha", MATC], ["tinta", "num", 16.0]], [["telhado", "entidade"]], ">então", f_con_telhado)
	_op("con.abertura", "Construção", "Abrir porta ou janela", "Abre um buraco na parede perto do ponto e põe uma porta (que abre com E) ou uma janela.", [["parede", "entidade", null], ["ponto", "ponto", null], ["tipo", "opcao", "porta", {"opcoes": ["porta", "janela"]}]], [["coisa", "entidade"]], ">então", f_con_abertura)
	_op("con.previa", "Construção", "Prévia de construção", "Mostra a peça que o jogador vai pôr, onde ela vai ficar (um fantasma, com um círculo verde se pode ou vermelho se não pode). Fica até mudar ou até \"modelo\" vazio. Para modos de construção nos jogos.", [["modelo", "texto", "", MOD], ["ponto", "ponto", null], ["giro", "num", 0.0], ["pode", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String:
		var mid := p.sim.projeto.resolver_modelo(p.t("modelo"))
		p.sim.previa_construcao = {} if mid == "" else {"modelo": mid, "ponto": p.p("ponto"), "giro": p.n("giro"), "pode": p.b("pode")}
		return "então")
	_op("con.grade", "Construção", "Ponto na grade", "O ponto arredondado para a grade (de tantos em tantos metros), no chão.", [["ponto", "ponto", null], ["grade", "num", 1.0]], [["ponto", "ponto"]], "", func(p: CowPasso) -> Variant:
		var pt := p.p("ponto")
		var g := maxf(p.n("grade"), 0.01)
		return Vector3(snappedf(pt.x, g), pt.y, snappedf(pt.z, g)))
	_op("con.conectar", "Construção", "Ponto de conexão", "Onde a peça deve ficar para grudar pelos pontos de conexão (encaixes \"conexão...\" do Esqueleto) numa peça vizinha, perto do ponto. \"achou\" diz se tinha conexão perto; se não, devolve o próprio ponto.", [["modelo", "texto", "", MOD], ["ponto", "ponto", null], ["giro", "num", 0.0], ["raio", "num", 2.0]], [["ponto", "ponto"], ["achou", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var pt := p.p("ponto")
		var viz: Array = []
		for e: CowEntidade in p.sim.perto(pt, 14.0):
			viz.append([e.modelo, e.props])
		var r: Variant = CowConstrucao.por_conexao(p.sim.projeto, p.sim.projeto.resolver_modelo(p.t("modelo")), pt, p.n("giro"), viz, func(x: float, z: float) -> float: return p.sim.terreno.altura_em(x, z) if p.sim.terreno else 0.0, p.n("raio"))
		return {"ponto": r if r != null else pt, "achou": r != null})
	_op("con.livre", "Construção", "Cabe aqui?", "Se uma coisa de tal raio cabe neste ponto sem bater em paredes, portas fechadas, coisas sólidas ou peças com forma sólida (na altura do ponto: em cima da ponte, no andar de cima).", [["ponto", "ponto", null], ["raio", "num", 0.3]], [["cabe", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.livre(null, p.p("ponto"), p.n("raio")))
	_op("con.onde_pisa", "Construção", "Onde pisa", "A altura em que se fica de pé neste ponto partindo da altura do ponto: o chão, ou o alto de um piso, escada, ponte, ilha ou chão de caverna que dá para alcançar subindo um degrau. \"em cima\" diz se não é o chão do terreno.", [["ponto", "ponto", null]], [["altura", "num"], ["em cima", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		var pt := p.p("ponto")
		var h := p.sim.apoio(pt.x, pt.z, pt.y)
		return {"altura": h, "em cima": h > 0.001})
	_op("con.coberto", "Construção", "Tem teto em cima?", "Se tem um teto em cima de quem está neste ponto (caverna, túnel, debaixo da ponte, andar de cima de cubinhos). Use para chuva que não molha, eco, escuro de caverna. \"altura do teto\": quantos metros acima do chão do terreno (0 se é céu aberto).", [["ponto", "ponto", null]], [["coberto", "sim_nao"], ["altura do teto", "num"]], "", func(p: CowPasso) -> Variant:
		var pt := p.p("ponto")
		var t := p.sim.teto(pt.x, pt.z, pt.y)
		return {"coberto": t < INF, "altura do teto": t if t < INF else 0.0})
	var CHAOS := {"opcoes": CowTerreno.TIPOS.map(func(t: Dictionary) -> String: return t["nome"])}
	var REG := {"dica": "regiao"}
	_op("ev.gerar", "Eventos", "Ao gerar o mundo", "Quando o mundo é gerado (botão Gerar no espaço Mundo). Ponha esta regra no Mundo. \"canto_a\" e \"canto_b\": a área sendo gerada.", [], [["semente", "num"], ["tamanho", "num"], ["canto_a", "ponto"], ["canto_b", "ponto"]], "*então")
	_op("ev.entrar_regiao", "Eventos", "Ao entrar na região", "Quando esta entidade (ou, na regra do Mundo, qualquer uma) entra na região desenhada no mapa.", [["região", "texto", "", {"dica": "regiao", "fixo": true}]], [["quem", "entidade"]], "*então")
	_op("ev.sair_regiao", "Eventos", "Ao sair da região", "Quando esta entidade (ou, na regra do Mundo, qualquer uma) sai da região.", [["região", "texto", "", {"dica": "regiao", "fixo": true}]], [["quem", "entidade"]], "*então")
	_op("ev.na_regiao", "Eventos", "Enquanto estiver na região", "Acontece de novo a cada 0,2 segundo enquanto esta entidade (ou, na regra do Mundo, qualquer uma) está na região: o veneno do pântano, a cura na fonte, o frio da montanha. \"há quanto tempo\": segundos desde que entrou.", [["região", "texto", "", {"dica": "regiao", "fixo": true}]], [["quem", "entidade"], ["há quanto tempo", "num"]], "*então")
	_op("ter.altura", "Terreno", "Altura do chão", "A altura do chão neste ponto.", [["ponto", "ponto", null]], [["altura", "num"]], "", func(p: CowPasso) -> Variant: return p.sim.terreno.altura_em(p.p("ponto").x, p.p("ponto").z) if p.sim.terreno else 0.0)
	_op("ter.chao", "Terreno", "Tipo de chão", "O nome do tipo de chão neste ponto (Grama, Terra, Areia...).", [["ponto", "ponto", null]], [["chão", "texto"]], "", func(p: CowPasso) -> Variant: return CowTerreno.TIPOS[p.sim.terreno.tipo_em(p.p("ponto").x, p.p("ponto").z)]["nome"] if p.sim.terreno else "")
	_op("ter.inclinacao", "Terreno", "Inclinação do chão", "0 = plano; 1 = 45 graus.", [["ponto", "ponto", null]], [["inclinação", "num"]], "", func(p: CowPasso) -> Variant: return p.sim.terreno.inclinacao_em(p.p("ponto").x, p.p("ponto").z) if p.sim.terreno else 0.0)
	_op("ter.ruido", "Terreno", "Ruído", "Um número de 0 a 1 que muda devagar pelo mundo: a base de morros, ilhas, biomas, temperatura e umidade. \"escala\": de quantos em quantos metros ele muda. Sementes diferentes dão mapas diferentes.", [["ponto", "ponto", null], ["escala", "num", 20.0], ["semente", "num", 1.0], ["camadas", "num", 4.0]], [["valor", "num"]], "", f_ruido)
	_op("ter.tamanho", "Terreno", "Tamanho do mundo", "Quantos metros o chão tem de lado.", [], [["metros", "num"]], "", func(p: CowPasso) -> Variant: return p.sim.terreno.n * p.sim.terreno.cel if p.sim.terreno else 0.0)
	_op("ter.mudar_altura", "Terreno", "Mudar altura do chão", "Muda a altura do chão em volta do ponto. \"modo\": definir, somar, no mínimo (só sobe) ou no máximo (só desce).", [["ponto", "ponto", null], ["altura", "num", 0.0], ["raio", "num", 0.0], ["modo", "opcao", "definir", {"opcoes": ["definir", "somar", "no mínimo", "no máximo"]}]], [], ">então", f_mudar_altura)
	_op("ter.pintar", "Terreno", "Pintar o chão", "Pinta o chão em volta do ponto (raio 0 = só a casa do ponto).", [["ponto", "ponto", null], ["chão", "opcao", "Grama", CHAOS], ["raio", "num", 0.0]], [], ">então", f_pintar_chao)
	_op("ter.gerar_biomas", "Terreno", "Gerar biomas", "Pinta o chão, o relevo e o bioma de cada casa da área com os seus biomas (espaço Mundo › Biomas) e põe a vegetação deles. Ligue em \"Ao gerar o mundo\" (canto_a, canto_b e semente). Sem cantos: o chão todo.", [["canto_a", "ponto", null], ["canto_b", "ponto", null], ["semente", "num", 1.0]], [["nasceram", "num"]], ">então", f_gerar_biomas)
	_op("ter.bioma", "Terreno", "Bioma em", "O bioma num ponto (o nome), e o clima de lá (temperatura e umidade, 0 a 1).", [["ponto", "ponto", null]], [["bioma", "texto"], ["temperatura", "num"], ["umidade", "num"]], "", f_bioma_em)
	_op("ter.valor_bioma", "Terreno", "Valor do bioma", "Uma propriedade sua do bioma num ponto (Mundo › Biomas › Propriedades): o tempo mais lento da Floresta Temporal, o frio da neve.", [["ponto", "ponto", null], ["propriedade", "texto", ""]], [["valor", "qualquer"]], "", f_valor_bioma)
	var LIQ := {"dica": "liquido"}
	_op("ter.liquido", "Terreno", "Líquido em", "O líquido num ponto (o nome: \"Água\" na água comum, vazio se não é água).", [["ponto", "ponto", null]], [["líquido", "texto"]], "", func(p: CowPasso) -> Variant:
		var t := p.sim.terreno
		var pt := p.p("ponto")
		if t == null or t.tipo_em(pt.x, pt.z) != CowTerreno.AGUA:
			return ""
		var id := t.liquido_em(pt.x, pt.z)
		return str(p.sim.projeto.liquidos.get(id, {}).get("nome", "Água")) if id != "" else "Água")
	_op("ter.valor_liquido", "Terreno", "Valor do líquido", "Uma propriedade sua do líquido num ponto (o dano da lava, o frio do rio). Fora de um líquido, ou sem essa propriedade: 0.", [["ponto", "ponto", null], ["propriedade", "texto", "dano"]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant:
		var pt := p.p("ponto")
		var id := p.sim.terreno.liquido_em(pt.x, pt.z) if p.sim.terreno else ""
		return (p.sim.projeto.liquidos.get(id, {}).get("propriedades", {}) as Dictionary).get(p.t("propriedade"), 0.0))
	_op("ter.pintar_liquido", "Terreno", "Pintar líquido", "Põe um líquido (e água no chão) em volta de um ponto: o rio que transborda, a lava que se espalha. Vazio = água comum.", [["ponto", "ponto", null], ["raio", "num", 3.0], ["líquido", "texto", "", LIQ]], [], ">então", func(p: CowPasso) -> String:
		if p.sim.terreno == null:
			return "então"
		p.sim.terreno.pintar(p.p("ponto"), maxf(p.n("raio"), 0.1), CowTerreno.AGUA, CowLiquido.achar(p.sim.projeto, p.t("líquido")))
		p.sim.terreno_versao += 1
		return "então")
	_op("ter.pintar_bioma", "Terreno", "Pintar bioma", "Muda o bioma (e o chão dele) em volta de um ponto.", [["ponto", "ponto", null], ["raio", "num", 3.0], ["bioma", "texto", "", {"dica": "bioma"}]], [], ">então", f_pintar_bioma)
	_op("ter.cada_casa", "Terreno", "Para cada casa do chão", "Passa por todo o chão de \"passo\" em \"passo\" metros e faz o que está em \"cada casa\" com o ponto de cada uma.", [["passo", "num", 1.0]], [["ponto", "ponto"]], ">cada casa,fim", f_cada_casa)
	_op("ter.pincel", "Terreno", "Usar pincel", "Passa um pincel de coisas do espaço Mundo neste ponto (para gerar florestas, vilas...).", [["ponto", "ponto", null], ["pincel", "texto", "", {"dica": "pincel"}], ["raio", "num", 6.0]], [["quantas", "num"]], ">então", f_usar_pincel)
	_op("ter.carimbo", "Terreno", "Usar carimbo", "Põe um carimbo do espaço Mundo neste ponto.", [["ponto", "ponto", null], ["carimbo", "texto", "", {"dica": "carimbo"}], ["giro", "num", 0.0]], [], ">então", f_usar_carimbo)
	_op("ter.cavar_rocha", "Terreno", "Cavar a rocha", "Tira a rocha escavável numa bola em volta do ponto, durante o jogo (minerar, abrir um túnel, buraco de explosão). Diz quantos cubinhos saíram e o que saiu: se acertou um veio pintado (Veio de ouro, Carvão...), o nome dele e quantos cubinhos dele; se não, a pedra mais comum (Pedra, Terra, Grama). O ponto é como \"posicao\": y acima do chão. Só vale na partida: o projeto não muda.", [["ponto", "ponto", null], ["raio", "num", 1.0]], [["cubinhos", "num"], ["material", "texto"], ["cor", "texto"], ["quantos desse", "num"]], ">então", f_cavar_rocha)
	_op("ter.por_rocha", "Terreno", "Pôr pedra", "Enche de rocha escavável uma bola em volta do ponto, durante o jogo (muro de pedra, tapar um buraco, magia de terra). No chão liso, nasce pedra nova. Só vale na partida.", [["ponto", "ponto", null], ["raio", "num", 1.0], ["pedra", "opcao", "Pedra", {"opcoes": ["Pedra", "Pedra escura", "Pedra clara", "Terra", "Areia", "Neve", "Grama", "Musgo", "Lama", "Cinzas", "Veio de ouro", "Veio de ferro", "Carvão", "Cristal"]}]], [["cubinhos", "num"]], ">então", f_por_rocha)
	_op("ter.tem_rocha", "Terreno", "Tem rocha?", "Se há rocha escavável neste ponto agora, e qual (Pedra, Veio de ouro...) e de que cor (para saber se a picareta vai acertar minério).", [["ponto", "ponto", null]], [["tem", "sim_nao"], ["material", "texto"], ["cor", "texto"]], "", f_tem_rocha)
	_op("ter.mudar_capim", "Terreno", "Mudar o capim", "Muda a altura do capim de traços num círculo: crescer, encurtar, cortar, altura exata (1 = a normal do Chão de grama, 0,5 = metade), queimar (corta e a grama vira cinzas) ou voltar ao normal. Com raio grande, o mundo todo (o capim que cresce a cada dia). Fica no save. \"casas\": quantas mudaram.", [["ponto", "ponto", null], ["raio", "num", 2.0], ["modo", "opcao", "Crescer", {"opcoes": ["Crescer", "Encurtar", "Cortar", "Altura exata", "Queimar", "Voltar ao normal"]}], ["quanto", "num", 0.2]], [["casas", "num"]], ">então", f_mudar_capim)
	_op("ter.capim", "Terreno", "Altura do capim aqui", "Como está o capim neste ponto: \"altura\" em relação à normal (1 = normal, 0 = cortado), em metros, e se tem capim (chão de grama, grama escura ou musgo, e não cortado).", [["ponto", "ponto", null]], [["altura", "num"], ["metros", "num"], ["tem", "sim_nao"]], "", f_capim)
	_op("reg.em", "Regiões", "Regiões no ponto", "As regiões que têm este ponto (a de maior prioridade primeiro).", [["ponto", "ponto", null]], [["regiões", "lista"], ["principal", "texto"]], "", f_regioes_em)
	_op("reg.dentro", "Regiões", "Está na região?", "Se a entidade está dentro da região.", [["entidade", "entidade", null], ["região", "texto", "", REG]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.e("entidade") != null and p.sim.regioes_de(p.e("entidade")).has(Catalogo.simples(p.t("região"))))
	_op("reg.quantos", "Regiões", "Quantos na região", "Quantas entidades estão dentro da região agora (só deste modelo, se escrever um; vale também o modelo de que ele herda). Sai também a lista.", [["região", "texto", "", REG], ["modelo", "texto", "", {"dica": "modelo"}]], [["quantos", "num"], ["quem", "lista"]], "", func(p: CowPasso) -> Variant:
		var l := p.sim.na_regiao(p.t("região"), p.t("modelo"))
		return {"quantos": float(l.size()), "quem": l})
	_op("reg.centro", "Regiões", "Centro da região", "O ponto do meio da região, no chão (para a câmera olhar, para chamar todo mundo, para nascer coisas).", [["região", "texto", "", REG]], [["ponto", "ponto"]], "", func(p: CowPasso) -> Variant:
		var rg := CowRegiao.achar(p.sim.regioes, p.t("região"))
		var c := CowRegiao.centro(rg)
		return Vector3(c.x, float(rg.get("baixo", 0.0)), c.y))
	_op("reg.valor", "Regiões", "Valor da região", "Lê uma propriedade escrita na região (no espaço Mundo › Regiões).", [["região", "texto", "", REG], ["propriedade", "texto", ""]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant: return CowRegiao.achar(p.sim.regioes, p.t("região")).get("props", {}).get(p.t("propriedade")))
	_op("ev.acertar", "Eventos", "Ao acertar", "Num projétil: quando ele acerta alguém (\"alvo\").", [], [["alvo", "entidade"]], "*então")
	_op("ev.ser_acertado", "Eventos", "Ao ser acertado", "Quando um projétil acerta esta entidade. \"dono\": quem lançou.", [], [["projétil", "entidade"], ["dono", "entidade"]], "*então")
	_op("ev.bater", "Eventos", "Ao bater", "Num projétil: quando ele bate numa parede, no chão ou chega no alcance. \"em\": a parede ou coisa sólida (se foi nela).", [], [["onde", "ponto"], ["em", "entidade"]], "*então")
	_op("esp.caminhar", "Espaço", "Ir até (contornando)", "Anda um passo até o destino achando caminho em volta de paredes e coisas sólidas (para NPCs dentro de casas e vilas). Use em \"A cada\". Segue por \"andando\", \"chegou\" ou \"sem caminho\".", [["entidade", "entidade", null], ["destino", "ponto", null], ["passo", "num", 0.2]], [], ">andando,chegou,sem caminho", f_caminhar)
	_op("cmb.lancar", "Combate", "Lançar", "Cria um projétil (flecha, bola de fogo, pedra, magia...) que voa e acerta coisas. Use \"Ao acertar\" e \"Ao bater\" no modelo dele para dizer o que acontece. Sem direção, vai para onde quem lança está olhando.", [["modelo", "texto", "", MOD], ["de", "entidade", null], ["direção", "ponto", null], ["velocidade", "num", 14.0], ["gravidade", "num", 0.0], ["alcance", "num", 20.0], ["raio", "num", 0.3], ["altura", "num", 1.2], ["atravessa", "sim_nao", false]], [["projétil", "entidade"]], ">então", f_lancar)
	_op("cmb.area", "Combate", "Quem está na área", "As entidades numa área de impacto: círculo em volta, cone na frente, linha reta ou quadrado. Para golpes, explosões, auras e magias.", [["forma", "opcao", "círculo", {"opcoes": ["círculo", "cone", "linha", "quadrado"]}], ["centro", "entidade", null], ["direção", "ponto", null], ["alcance", "num", 3.0], ["ângulo", "num", 90.0], ["largura", "num", 1.0], ["modelo", "texto", "", MOD], ["sem quem lança", "sim_nao", true]], [["entidades", "lista"], ["quantas", "num"]], "", f_area)
	_op("cmb.empurrar", "Combate", "Empurrar", "Dá um empurrão (força numa direção): a coisa desliza e para aos poucos, sem atravessar paredes. Quanto mais \"massa\", menos anda.", [["entidade", "entidade", null], ["direção", "ponto", null], ["força", "num", 8.0], ["para cima", "num", 0.0]], [], ">então", f_empurrar)
	_op("cmb.mudar_por", "Combate", "Mudar por um tempo", "Soma um valor numa propriedade por alguns segundos e depois tira (veneno, força extra, lentidão). Para sempre, use \"Somar\".", [["entidade", "entidade", null], ["propriedade", "texto", "", PROP], ["quanto", "num", 1.0], ["segundos", "num", 5.0]], [], ">então", f_mudar_por)
	_op("cmb.pronto", "Combate", "Recarga pronta?", "Uma habilidade só pode ser usada de tantos em tantos segundos. Segue por \"pode\" (e começa a recarga) ou \"ainda não\".", [["entidade", "entidade", null], ["habilidade", "texto", "golpe"], ["recarga", "num", 1.0]], [["falta", "num"]], ">pode,ainda não", f_pronto)
	_op("cmb.interromper", "Combate", "Interromper", "Cancela o que esta entidade estava esperando para fazer (golpe que ia sair, magia sendo carregada).", [["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String: p.sim.interromper(p.e("entidade")); return "então")
	_op("cmb.olhando", "Combate", "Para onde olha", "A direção para onde a entidade está virada.", [["entidade", "entidade", null]], [["direção", "ponto"]], "", func(p: CowPasso) -> Variant: return _frente(p.e("entidade")))
	_op("fis.girar", "Física", "Fazer girar", "Faz o corpo girar em pé (graus por segundo; negativo gira para o outro lado). O atrito vai parando. \"tombar\": deita a coisa de lado (barril caído, caixa virada), com o giro em graus.", [["entidade", "entidade", null], ["graus por segundo", "num", 360.0], ["tombar", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		if e:
			p.sim.mudar(e, "giro_vel", p.sim._np(e, "giro_vel", 0.0) + p.n("graus por segundo"))
			if p.n("tombar") != 0.0:
				p.sim.mudar(e, "tombo", Vector3(0, 0, p.n("tombar")))
			if not p.sim._moveis.has(e.id):
				p.sim.mudar(e, "velocidade", Vector3(0, -0.01 if p.sim._np(e, "gravidade", 0.0) > 0.0 else 0.0, 0.001))
		return "então")
	var DIST := {"opcoes": ["onda de choque", "calor", "redemoinho", "lente", "tremor"]}
	_op("fx.distorcer", "Visual", "Distorcer a tela", "Faz as letras em volta de um ponto ou de uma entidade virem de outro lugar: onda de choque (explosão, pisão), calor (fogo, deserto), redemoinho (portal), lente (bolha, tempo parado) ou tremor. Raio em metros. Com \"segundos\" 0 fica até \"Parar distorção\" (segue a entidade).", [["tipo", "opcao", "onda de choque", DIST], ["entidade", "entidade", null], ["ponto", "ponto", null], ["raio", "num", 3.0], ["força", "num", 1.0], ["segundos", "num", 0.6]], [], ">então", func(p: CowPasso) -> String:
		var e: Variant = p.v("entidade")
		var pt: Variant = p.v("ponto")
		p.sim.distorcoes.append({"tipo": p.t("tipo"), "ponto": pt if pt is Vector3 else null, "entidade": e if e is CowEntidade else (null if pt is Vector3 else p.e("entidade")), "raio": p.n("raio"), "forca": p.n("força"), "segundos": p.n("segundos")})
		return "então")
	var JEITO := {"opcoes": Catalogo.campos_numericos()}
	_op("fx.jeito_material", "Visual", "Mudar o jeito de um material", "Muda, durante o jogo, como um material é desenhado (para todo mundo que usa ele): letras ↔ superfície (intensidade), densidade, tamanho, espessura, saturação, contraste, luminosidade, destaque, silhueta, quanto da segunda cor, ondulação, cintilar, agitação, correnteza; nos chãos, cobertura e vento. Com \"segundos\", muda aos poucos (estação do ano, a pedra que esquenta, a maldição que chega). Ex.: a floresta amaldiçoada perde a cor (saturação 0.2). Volta ao normal quando o jogo para ou com \"Voltar o jeito do material\". Os chãos são \"chão de terra\" e \"chão de grama\".", [["material", "texto", "Folha", MAT], ["o quê", "opcao", "saturacao", JEITO], ["valor", "num", 1.0], ["segundos", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var id := _id_material_jeito(p.t("material"))
		if id > 0:
			p.sim.materiais_jeito.append([id, p.t("o quê"), p.n("valor"), p.n("segundos")])
		return "então")
	_op("ter.pintar_regras", "Terreno", "Pintar o chão pelas regras", "Pinta o chão do mundo pelas regras do espaço Mundo (Pintar o chão › Pintar por regras): areia na beira da água, pedra nas encostas, neve no alto, manchas. Use depois de gerar o relevo.", [], [], ">então", func(p: CowPasso) -> String:
		if p.sim.terreno and p.sim.projeto:
			var w: Dictionary = p.sim.projeto.mundos.get(p.sim.mundo_id, {})
			if CowMascaras.aplicar(p.sim.terreno, w.get("chao_regras", [])) > 0:
				p.sim.terreno_versao += 1
		return "então")
	_op("fx.cor_cena", "Visual", "Cor da cena", "Muda a cor da cena aos poucos, como num filme: exposição (1 normal), temperatura (-1 frio, 1 quente), saturação (0 cinza, 1 normal), contraste, vinheta (escurece os cantos) e névoa baixa (perto do chão). Ex.: a lembrança fica desbotada e quente; o chefe chega e tudo esfria e escurece. Fica assim até \"Cor da cena do lugar\".", [["exposição", "num", 1.0], ["temperatura", "num", 0.0], ["saturação", "num", 1.0], ["contraste", "num", 1.0], ["vinheta", "num", 0.15], ["névoa baixa", "num", 0.0], ["segundos", "num", 2.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.cor_regra = {"exposicao": p.n("exposição"), "temperatura": p.n("temperatura"), "saturacao": p.n("saturação"), "contraste": p.n("contraste"), "vinheta": p.n("vinheta"), "nevoa_baixa": p.n("névoa baixa"), "segundos": maxf(p.n("segundos"), 0.0)}
		return "então")
	_op("fx.cor_cena_lugar", "Visual", "Cor da cena do lugar", "Volta à cor da cena do bioma e do clima (aos poucos).", [["segundos", "num", 2.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.cor_regra = {}
		p.sim.ar_volta = maxf(p.n("segundos"), 0.0)
		return "então")
	_op("fx.grade_letras", "Visual", "Grade das letras", "Muda a grade das letras durante o jogo (só neste jogo; o projeto não muda): letras por metro, letras do mesmo tamanho na tela (a câmera separada da grade) e o tamanho delas na tela. Ex.: ao entrar numa cena de diálogo, letras maiores; num mapa grande, mais letras por metro.", [["letras por metro", "num", 3.5], ["mesmo tamanho na tela", "sim_nao", false], ["tamanho na tela", "num", 10.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.letras_regra = {"densidade": clampf(p.n("letras por metro"), 0.5, 12.0), "grade_tela": p.v("mesmo tamanho na tela") == true, "tamanho_tela": clampf(p.n("tamanho na tela"), 3.0, 40.0)}
		return "então")
	_op("jog.camera_angulo", "Jogador", "Ângulo da câmera", "Muda como a câmera olha, aos poucos: inclinação (35 = isométrico, 90 = de cima, 5 = de lado), perspectiva (o que está perto fica maior) e campo de visão (só com perspectiva).", [["inclinação", "num", 35.264], ["perspectiva", "sim_nao", false], ["campo de visão", "num", 45.0], ["segundos", "num", 1.0]], [], ">então", func(p: CowPasso) -> String:
		var de := CowCamera.agora(p.sim)
		var c := CowCamera.alvo(p.sim).duplicate(true)
		c["inclinacao"] = clampf(p.n("inclinação"), 1.0, 89.9)
		c["projecao"] = "perspectiva" if p.v("perspectiva") == true else "orto"
		c["fov"] = clampf(p.n("campo de visão"), 15.0, 100.0)
		CowCamera.trocar_alvo(p.sim, c)
		CowCamera.transicao(p.sim, de, maxf(p.n("segundos"), 0.0), "suave")
		return "então")
	var CURVA := ["curva", "opcao", "suave", {"opcoes": CowCamera.CURVAS}]
	_op("jog.usar_camera", "Câmera", "Usar câmera", "Passa para outra câmera aos poucos: uma das prontas (Isométrica, Terceira pessoa, Primeira pessoa, Vista superior, Lateral, Estratégica, Cinematográfica, Fixa, Livre) ou uma que você guardou em Mundo › Câmeras. \"prioridade\": se outra regra pedir outra câmera, vale a de maior prioridade. \"Voltar à câmera anterior\" desfaz. \"guardar a anterior\" desligado: troca a de agora por esta (para trocar de câmera numa tecla, sem ir empilhando).", [["câmera", "texto", "Terceira pessoa", {"dica": "camera"}], ["segundos", "num", 1.0], CURVA, ["prioridade", "num", 0.0], ["guardar a anterior", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String:
		var c := CowCamera.achar(p.sim.projeto, p.t("câmera"))
		if c.is_empty():
			p.sim.avisar("Não existe câmera chamada \"%s\" (Mundo › Câmeras)." % p.t("câmera"), p.q.grafo.id, p.no_id, p.q.eu)
			return "então"
		CowCamera.usar(p.sim, c, maxf(p.n("segundos"), 0.0), p.t("curva"), p.n("prioridade"), p.t("câmera"), p.v("guardar a anterior") != false)
		return "então")
	_op("jog.voltar_camera", "Câmera", "Voltar à câmera anterior", "Sai da última câmera pedida por \"Usar câmera\" e volta para a de antes, aos poucos. \"todas\": volta direto para a câmera do começo.", [["segundos", "num", 1.0], CURVA, ["todas", "sim_nao", false]], [], ">então", func(p: CowPasso) -> String:
		if p.v("todas") == true:
			CowCamera.voltar_tudo(p.sim, maxf(p.n("segundos"), 0.0), p.t("curva"))
		else:
			CowCamera.voltar(p.sim, maxf(p.n("segundos"), 0.0), p.t("curva"))
		return "então")
	_op("jog.mudar_camera", "Câmera", "Mudar a câmera", "Muda uma coisa da câmera que está valendo, aos poucos: inclinação, giro, zoom, distância, campo de visão, altura, deslocamento para o lado ou para a frente, suavidade, projeção (orto ou perspectiva), primeira pessoa, girar com o mouse, sensibilidade, o que fazer com o que tapa a vista (nada, transparente, contorno)...", [["o quê", "texto", "inclinacao", {"dica": "campo_camera"}], ["valor", "qualquer", 50.0], ["segundos", "num", 1.0], CURVA], [], ">então", func(p: CowPasso) -> String:
		var campo := CowCamera.campo(p.t("o quê"))
		if campo == "":
			p.sim.avisar("A câmera não tem \"%s\". Tem: %s." % [p.t("o quê"), ", ".join(CowCamera.PADRAO.keys())], p.q.grafo.id, p.no_id, p.q.eu)
			return "então"
		CowCamera.mudar(p.sim, campo, CowCamera.valor_do_campo(campo, p.v("valor")), maxf(p.n("segundos"), 0.0), p.t("curva"))
		return "então")
	_op("jog.ler_camera", "Câmera", "Câmera: valor", "O valor de agora de uma coisa da câmera (zoom, giro, inclinação, distância, projeção...).", [["o quê", "texto", "zoom", {"dica": "campo_camera"}]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant:
		var campo := CowCamera.campo(p.t("o quê"))
		return CowCamera.agora(p.sim).get(campo) if campo != "" else null)
	_op("jog.olhar_para", "Câmera", "Câmera olhar para", "A câmera vai até uma entidade ou um ponto e fica lá (mostrar a porta que abriu, o chefe que chegou, uma explosão longe). \"por quanto tempo\": depois disso volta sozinha para quem seguia (0 = até \"Câmera voltar a seguir\"). \"ida\": segundos para chegar lá.", [["entidade", "entidade", null], ["ponto", "ponto", null], ["por quanto tempo", "num", 2.0], ["ida", "num", 0.8]], [], ">então", func(p: CowPasso) -> String:
		var f := {"t0": p.sim.tempo, "ida": maxf(p.n("ida"), 0.0), "ate": (p.sim.tempo + p.n("por quanto tempo")) if p.n("por quanto tempo") > 0.0 else INF}
		# um ponto ligado ou escrito vale; senão, a entidade (sem nada: quem tem a regra)
		if p.v("ponto") is Vector3:
			f["ponto"] = p.v("ponto")
		else:
			var e := p.e("entidade")
			if e == null:
				return "então"
			f["entidade"] = e
		p.sim.camera["foco"] = f
		return "então")
	_op("jog.voltar_seguir", "Câmera", "Câmera voltar a seguir", "Depois de \"Câmera olhar para\": volta para quem a câmera segue (\"volta\": segundos).", [["volta", "num", 0.8]], [], ">então", func(p: CowPasso) -> String:
		if p.sim.camera.has("foco"):
			p.sim.camera["voltando"] = {"t0": p.sim.tempo, "dur": maxf(p.n("volta"), 0.0), "de": p.sim.camera.get("olhando", Vector3.ZERO)}
		p.sim.camera.erase("foco")
		p.sim.camera.erase("trilho")
		return "então")
	_op("jog.prender_mouse", "Câmera", "Prender ou soltar o mouse", "Prende o mouse no jogo (ele olha em volta sem botão, na câmera que deixa), solta (para clicar num menu) ou alterna.", [["como", "opcao", "soltar", {"opcoes": ["prender", "soltar", "alternar"]}]], [], ">então", func(p: CowPasso) -> String:
		p.sim.camera["mouse_pedido"] = p.t("como")
		return "então")
	_op("jog.mouse_preso", "Câmera", "O mouse está preso?", "Se o mouse está preso no jogo agora.", [], [["preso", "sim_nao"]], "", func(p: CowPasso) -> Variant:
		return p.sim.camera.get("mouse_preso", false) == true)
	_op("jog.limites_camera", "Câmera", "Limites da câmera", "A câmera não passa deste retângulo do mundo (de um canto ao outro): a sala, a arena, a borda do mapa. \"sem limite\" tira.", [["de", "ponto", Vector3(-20, 0, -20)], ["até", "ponto", Vector3(20, 0, 20)], ["sem limite", "sim_nao", false]], [], ">então", func(p: CowPasso) -> String:
		if p.v("sem limite") == true:
			CowCamera.mudar(p.sim, "limites", [], 0.0)
		else:
			var a: Vector3 = p.v("de") if p.v("de") is Vector3 else Vector3.ZERO
			var b: Vector3 = p.v("até") if p.v("até") is Vector3 else Vector3.ZERO
			CowCamera.mudar(p.sim, "limites", [minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z)], 0.0)
		return "então")
	_op("fx.visao", "Visual", "Mostrar ou esconder", "Muda como uma coisa aparece, aos poucos: normal, escondida, transparente (\"força\" de 0 a 1) ou só o contorno. Só a aparência: ela continua lá (colide, faz sombra, ouve as regras). Serve para telhados, paredes, copas de árvore, fantasmas, o que for.", [["entidade", "entidade", null], ["como", "opcao", "transparente", {"opcoes": ["normal", "escondido", "transparente", "contorno"]}], ["força", "num", 0.7], ["segundos", "num", 0.5]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		if e == null:
			return "então"
		var antes := CowCamera.transparencia(e.props.get("visao"), p.sim.tempo)
		p.sim.mudar(e, "visao", {"modo": p.t("como"), "forca": clampf(p.n("força"), 0.0, 0.95), "t0": p.sim.tempo, "dur": maxf(p.n("segundos"), 0.0), "de": antes})
		return "então")
	_op("fx.vento", "Visual", "Vento", "Muda o vento aos poucos: força (0 calmo, 1 forte, 1.5 vendaval) e direção em graus no mundo (0 = para +x, 90 = para +z). Balança o capim (com rajadas que atravessam o campo), as folhas e os panos. Fica assim até \"Vento do lugar\".", [["força", "num", 0.8], ["direção", "num", 20.0], ["segundos", "num", 3.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.vento_regra = {"vento": clampf(p.n("força"), 0.0, 1.5), "vento_dir": p.n("direção"), "segundos": maxf(p.n("segundos"), 0.0)}
		return "então")
	_op("fx.vento_lugar", "Visual", "Vento do lugar", "Volta ao vento do bioma e do clima (aos poucos).", [["segundos", "num", 3.0]], [], ">então", func(p: CowPasso) -> String:
		p.sim.vento_regra = {}
		p.sim.ar_volta = maxf(p.n("segundos"), 0.0)
		return "então")
	_op("fx.voltar_material", "Visual", "Voltar o jeito do material", "Desfaz o que \"Mudar o jeito de um material\" mudou neste material (aos poucos, com \"segundos\").", [["material", "texto", "Folha", MAT], ["segundos", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var id := _id_material_jeito(p.t("material"))
		if id > 0:
			p.sim.materiais_jeito.append([id, "", null, p.n("segundos")])
		return "então")
	_op("fx.parar_distorcao", "Visual", "Parar distorção", "Tira as distorções sem fim desta entidade (ou todas, sem entidade).", [["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String:
		var e2: Variant = p.v("entidade")
		p.sim.distorcoes.append({"parar": e2 if e2 is CowEntidade else null})
		return "então")
	_op("jog.tremer", "Jogador", "Tremer a câmera", "Treme a tela (golpe forte, explosão, terremoto).", [["força", "num", 0.4], ["segundos", "num", 0.4]], [], ">então", func(p: CowPasso) -> String: p.sim.camera["tremor"] = [p.n("força"), p.sim.tempo + p.n("segundos")]; return "então")
	var TELA := {"dica": "tela"}
	_op("ui.abrir", "Interface", "Abrir tela", "Mostra uma tela do Estúdio de Interfaces (inventário, menu, janela).", [["tela", "texto", "", TELA]], [], ">então", func(p: CowPasso) -> String: p.sim.telas_abertas[_id_tela(p)] = true; return "então")
	_op("ui.fechar", "Interface", "Fechar tela", "Esconde uma tela.", [["tela", "texto", "", TELA]], [], ">então", func(p: CowPasso) -> String: p.sim.telas_abertas.erase(_id_tela(p)); return "então")
	_op("ui.alternar", "Interface", "Abrir ou fechar tela", "Se está aberta, fecha; se está fechada, abre (para a tecla do inventário).", [["tela", "texto", "", TELA]], [], ">então", f_alternar_tela)
	_op("jog.ir_mundo", "Jogador", "Ir para o mundo", "Leva quem (e quem mais estiver em \"levar junto\") para outro mundo do projeto: entrar numa casa, descer na masmorra, atravessar o portal. O mundo de agora fica guardado como está; voltar encontra tudo igual. Chega perto da entidade \"chegada\" de lá (pelo nome), ou no ponto.", [["mundo", "texto", "", {"dica": "mundo"}], ["quem", "entidade", null], ["chegada", "texto", ""], ["ponto", "ponto", null], ["levar junto", "lista", []]], [], ">então", f_ir_mundo)
	_op("jog.mundo_atual", "Jogador", "Mundo atual", "O nome do mundo onde o jogo está agora.", [], [["mundo", "texto"]], "", func(p: CowPasso) -> Variant: return str(p.sim.projeto.mundos.get(p.sim.mundo_id, {}).get("nome", p.sim.mundo_id)))
	_op("ui.camada", "Interface", "Camada de interface", "Mostra, esconde ou deixa transparente uma camada inteira de telas (Telas › Camadas): o HUD some na cinemática, os menus escurecem. \"segundos\": quanto demora para mudar (0 = na hora).", [["camada", "texto", "HUD", {"dica": "camada_ui"}], ["aparece", "sim_nao", true], ["transparência", "num", 1.0], ["segundos", "num", 0.3]], [], ">então", f_camada_ui)
	_op("ui.parametro", "Interface", "Mudar parâmetro", "Muda um parâmetro de um componente numa tela (o texto de uma notificação, a cor de um botão). Elemento = o nome do elemento componente na tela.", [["tela", "texto", "", TELA], ["elemento", "texto", ""], ["parâmetro", "texto", "texto"], ["valor", "qualquer", ""]], [], ">então", f_parametro_ui)
	_op("ui.ler_parametro", "Interface", "Parâmetro do componente", "O valor de um parâmetro de um componente numa tela (o que as regras puseram, ou o do elemento).", [["tela", "texto", "", TELA], ["elemento", "texto", ""], ["parâmetro", "texto", "texto"]], [["valor", "texto"]], "", f_ler_parametro_ui)
	_op("ui.deslocar", "Interface", "Deslocar elemento", "Tira um elemento do lugar (em pixels da tela de 1920 por 1080): rolar uma lista dentro de um painel que recorta, andar um mapa, esconder um menu de lado. \"somar\": anda a partir de onde está. Segundos: vai devagar.", [["tela", "texto", "", TELA], ["elemento", "texto", ""], ["x", "num", 0.0], ["y", "num", 0.0], ["somar", "sim_nao", false], ["segundos", "num", 0.0]], [], ">então", func(p: CowPasso) -> String:
		var tid := _id_tela(p)
		var agora := p.sim.desloc_ui(tid, p.t("elemento"))
		var d: Variant = p.sim.ui_desloc.get(tid + "/" + p.t("elemento"))
		var base := Vector2(float(d[0]), float(d[1])) if (d is Array and p.b("somar")) else Vector2.ZERO
		var alvo := base + Vector2(p.n("x"), p.n("y"))
		p.sim.ui_desloc[tid + "/" + p.t("elemento")] = [alvo.x, alvo.y, agora.x, agora.y, p.sim.tempo, p.n("segundos")]
		return "então")
	_op("ui.aberta", "Interface", "Tela aberta?", "Se a tela está aparecendo.", [["tela", "texto", "", TELA]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.telas_abertas.has(_id_tela(p)))
	_op("ui.aviso", "Interface", "Aviso na tela", "Uma mensagem que aparece e some (missão concluída, item recebido).", [["texto", "texto", "Missão concluída!"], ["segundos", "num", 3.0]], [], ">então", func(p: CowPasso) -> String: p.sim.avisos_tela.append({"texto": p.t("texto"), "ate": p.sim.tempo + p.n("segundos")}); return "então")
	_op("ui.numero", "Interface", "Número que sobe", "Um texto curto que sobe e some em cima de uma entidade ou de um ponto: dano, cura, ouro ganho, \"Crítico!\". Cor como #ff5544.", [["entidade", "entidade", null], ["ponto", "ponto", null], ["texto", "qualquer", "-10"], ["cor", "texto", "#ff5544"], ["tamanho", "num", 22.0], ["segundos", "num", 1.0]], [], ">então", func(p: CowPasso) -> String:
		var usa_ponto: bool = p.ligada("ponto") or p.escrito("ponto", null) is Vector3
		var e := p.e("entidade")
		var onde: Variant = p.p("ponto") if usa_ponto else (e.props.get("posicao") if e else null)
		if not (onde is Vector3):
			return "então"
		var v: Variant = p.v("texto")
		var txt := CowTipos.texto(v) if not (v is float) else (str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v)
		if p.sim.numeros.size() < 200:
			p.sim.numeros.append({"ponto": onde, "texto": txt, "cor": p.t("cor"), "desde": p.sim.tempo, "ate": p.sim.tempo + maxf(p.n("segundos"), 0.1), "tam": p.n("tamanho"), "lado": p.sim.rng.randf_range(-0.4, 0.4)})
		return "então")
	_op("ui.balao", "Interface", "Balão de fala", "Um balão com texto em cima de uma entidade (conversas entre NPCs, comentários).", [["entidade", "entidade", null], ["texto", "texto", "Olá!"], ["segundos", "num", 3.0]], [], ">então", f_balao)
	_op("conv.iniciar", "Interface", "Começar conversa", "Abre uma conversa do Estúdio de Interfaces › Conversas entre esta entidade (quem fala) e o jogador.", [["conversa", "texto", "", {"dica": "conversa"}], ["com", "entidade", null], ["jogador", "entidade", null]], [], ">então", f_conversa)
	_op("conv.entre", "Interface", "Conversa entre NPCs", "Duas entidades conversam sozinhas, em balões em cima delas, com uma conversa de Telas › Conversas: \"npc\" nas falas é a primeira, \"jogador\" é a segunda. Onde há respostas, a segunda escolhe uma ao acaso (entre as que passam na condição). No fim avisa \"fim da conversa\" para as duas.", [["conversa", "texto", "", {"dica": "conversa"}], ["primeira", "entidade", null], ["segunda", "entidade", null], ["rapidez", "num", 1.0]], [], ">então", func(p: CowPasso) -> String:
		var c := CowConversa.achar(p.sim.projeto, p.t("conversa"))
		if c.is_empty():
			p.avisar("Conversa entre NPCs: não achei a conversa \"%s\"." % p.t("conversa"))
			return "então"
		CowConversa.comecar_entre(p.sim, c, p.e("primeira"), p.e("segunda"), p.n("rapidez"))
		return "então")
	_op("conv.falando", "Interface", "Em conversa?", "Se há uma conversa aberta agora.", [], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return not p.sim.conversa.is_empty())
	_op("jog.camera", "Jogador", "Câmera seguir", "A câmera passa a acompanhar esta entidade.", [["entidade", "entidade", null], ["zoom", "num", 14.0]], [], ">então", func(p: CowPasso) -> String: p.sim.camera["seguir"] = p.e("entidade"); p.sim.camera["zoom"] = p.n("zoom"); return "então")
	_op("jog.aparencia", "Jogador", "Mudar aparência", "Troca a peça de cubinhos que desenha a entidade (ex.: árvore vira toco). Vazio volta para a do modelo.", [["entidade", "entidade", null], ["peça", "texto", "", {"dica": "peca"}]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar(p.e("entidade"), "aparencia", p.t("peça")); return "então")

	# --- Comunicação ---------------------------------------------------------------
	_op("com.emitir", "Comunicação", "Emitir evento", "Avisa um evento com este nome. \"para\" vazio = todos; uma entidade ou uma lista = só eles. Com atraso, acontece depois.", [["evento", "texto", "", EVT], ["para", "qualquer", null], ["valor", "qualquer", null], ["dados", "tabela", {}], ["atraso", "num", 0.0]], [], ">então", f_emitir)
	_op("com.registrar", "Comunicação", "Mostrar no registro", "Escreve no registro do laboratório. Bom para descobrir o que está acontecendo.", [["texto", "qualquer", ""]], [], ">então", func(p: CowPasso) -> String: p.sim.registrar(CowTipos.texto(p.v("texto")), p.q.eu); return "então")

	# --- Matemática ----------------------------------------------------------------
	var ab := [["a", "num", 0.0], ["b", "num", 0.0]]
	var R := [["resultado", "num"]]
	_op("mat.numero", "Matemática", "Número", "Um número escrito.", [["valor", "num", 0.0]], R, "", func(p: CowPasso) -> Variant: return p.n("valor"))
	_op("mat.somar", "Matemática", "Somar", "a + b", ab, R, "", func(p: CowPasso) -> Variant: return p.n("a") + p.n("b"))
	_op("mat.subtrair", "Matemática", "Subtrair", "a − b", ab, R, "", func(p: CowPasso) -> Variant: return p.n("a") - p.n("b"))
	_op("mat.multiplicar", "Matemática", "Multiplicar", "a × b", ab, R, "", func(p: CowPasso) -> Variant: return p.n("a") * p.n("b"))
	_op("mat.dividir", "Matemática", "Dividir", "a ÷ b (dividir por zero dá zero).", ab, R, "", func(p: CowPasso) -> Variant: var d := p.n("b"); return p.n("a") / d if d != 0.0 else 0.0)
	_op("mat.resto", "Matemática", "Resto", "O que sobra da divisão de a por b.", ab, R, "", func(p: CowPasso) -> Variant: var d := p.n("b"); return fposmod(p.n("a"), d) if d != 0.0 else 0.0)
	_op("mat.potencia", "Matemática", "Potência", "a elevado a b.", ab, R, "", func(p: CowPasso) -> Variant: return pow(p.n("a"), p.n("b")))
	_op("mat.raiz", "Matemática", "Raiz quadrada", "", [["valor", "num", 0.0]], R, "", func(p: CowPasso) -> Variant: return sqrt(maxf(p.n("valor"), 0.0)))
	_op("mat.abs", "Matemática", "Sem sinal", "O número sem o sinal de menos.", [["valor", "num", 0.0]], R, "", func(p: CowPasso) -> Variant: return absf(p.n("valor")))
	_op("mat.arredondar", "Matemática", "Arredondar", "Para o inteiro mais perto. \"modo\": perto, para baixo ou para cima.", [["valor", "num", 0.0], ["modo", "opcao", "perto", {"opcoes": ["perto", "para baixo", "para cima"]}]], R, "", f_arredondar)
	_op("mat.min", "Matemática", "Menor dos dois", "", ab, R, "", func(p: CowPasso) -> Variant: return minf(p.n("a"), p.n("b")))
	_op("mat.max", "Matemática", "Maior dos dois", "", ab, R, "", func(p: CowPasso) -> Variant: return maxf(p.n("a"), p.n("b")))
	_op("mat.limitar", "Matemática", "Limitar", "Prende o valor entre o mínimo e o máximo.", [["valor", "num", 0.0], ["mínimo", "num", 0.0], ["máximo", "num", 100.0]], R, "", func(p: CowPasso) -> Variant: return clampf(p.n("valor"), p.n("mínimo"), p.n("máximo")))
	_op("mat.interpolar", "Matemática", "Misturar", "De a até b pela fração t (0 = a, 1 = b, 0,5 = metade).", [["a", "num", 0.0], ["b", "num", 1.0], ["t", "num", 0.5]], R, "", func(p: CowPasso) -> Variant: return lerpf(p.n("a"), p.n("b"), p.n("t")))
	_op("mat.porcentagem", "Matemática", "Porcentagem de", "Quanto é tantos porcento do valor.", [["porcento", "num", 10.0], ["de", "num", 100.0]], R, "", func(p: CowPasso) -> Variant: return p.n("de") * p.n("porcento") / 100.0)
	_op("mat.mapear", "Matemática", "Converter faixa", "Leva o valor de uma faixa para outra (ex.: 0–100 para 0–1).", [["valor", "num", 0.0], ["de mín", "num", 0.0], ["de máx", "num", 100.0], ["para mín", "num", 0.0], ["para máx", "num", 1.0]], R, "", func(p: CowPasso) -> Variant: return remap(p.n("valor"), p.n("de mín"), p.n("de máx"), p.n("para mín"), p.n("para máx")))
	_op("mat.aleatorio", "Matemática", "Número sorteado", "Um número sorteado entre \"de\" e \"até\". Com \"inteiro\", só números inteiros.", [["de", "num", 1.0], ["até", "num", 6.0], ["inteiro", "sim_nao", true]], R, "", f_aleatorio)
	_op("mat.sorte", "Matemática", "Sorte de", "Sim com esta chance em porcento.", [["porcento", "num", 50.0]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.rng.randf() * 100.0 < p.n("porcento"))
	_op("mat.formula", "Matemática", "Fórmula", "Escreva uma conta usando a, b, c e d. Ex.: a * 2 + b / 3, max(a, b), pow(a, 2), sqrt(a).", [["fórmula", "texto", "a + b", {"fixo": true}], ["a", "num", 0.0], ["b", "num", 0.0], ["c", "num", 0.0], ["d", "num", 0.0]], R, "", f_formula)

	# --- Lógica --------------------------------------------------------------------
	_op("log.comparar", "Lógica", "Comparar", "Compara a com b.", [["a", "qualquer", 0.0], ["comparação", "opcao", ">", OPS], ["b", "qualquer", 0.0]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return comparar(p.v("a"), p.t("comparação"), p.v("b")))
	_op("log.e", "Lógica", "E", "Sim quando os dois são sim.", [["a", "sim_nao", false], ["b", "sim_nao", false]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.b("a") and p.b("b"))
	_op("log.ou", "Lógica", "Ou", "Sim quando pelo menos um é sim.", [["a", "sim_nao", false], ["b", "sim_nao", false]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.b("a") or p.b("b"))
	_op("log.nao", "Lógica", "Não", "Troca sim por não e não por sim.", [["valor", "sim_nao", false]], [["resultado", "sim_nao"]], "", func(p: CowPasso) -> Variant: return not p.b("valor"))
	_op("log.entre", "Lógica", "Está entre", "Sim se o valor está entre o mínimo e o máximo (incluindo eles).", [["valor", "num", 0.0], ["mínimo", "num", 0.0], ["máximo", "num", 10.0]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: var x := p.n("valor"); return x >= p.n("mínimo") and x <= p.n("máximo"))
	_op("log.vazio", "Lógica", "Está vazio", "Sim se não há nada: nenhum valor, texto vazio, lista vazia ou entidade que não existe.", [["valor", "qualquer", null]], [["sim", "sim_nao"]], "", f_vazio)
	_op("log.sim_nao", "Lógica", "Sim ou não", "Um sim ou não escrito.", [["valor", "sim_nao", true]], [["valor", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.b("valor"))

	# --- Texto ---------------------------------------------------------------------
	_op("txt.texto", "Texto", "Texto", "Um texto escrito.", [["texto", "texto", ""]], [["texto", "texto"]], "", func(p: CowPasso) -> Variant: return p.t("texto"))
	_op("txt.juntar", "Texto", "Juntar textos", "Junta os pedaços num texto só (números e entidades viram texto).", [["a", "qualquer", ""], ["b", "qualquer", ""], ["c", "qualquer", ""], ["d", "qualquer", ""]], [["texto", "texto"]], "", f_juntar)
	_op("txt.contem", "Texto", "Texto contém", "Sim se o texto tem este pedaço.", [["texto", "texto", ""], ["pedaço", "texto", ""]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.t("texto").contains(p.t("pedaço")))

	# --- Coleções ------------------------------------------------------------------
	_op("col.lista", "Coleções", "Lista", "Uma lista com os itens ligados (os vazios ficam de fora).", [["a", "qualquer", null], ["b", "qualquer", null], ["c", "qualquer", null], ["d", "qualquer", null]], [["lista", "lista"]], "", f_lista)
	_op("col.mais", "Coleções", "Lista com mais um", "A lista com o item no fim.", [["lista", "lista", []], ["item", "qualquer", null]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: var r := p.l("lista").duplicate(); r.append(p.v("item")); return r)
	_op("col.menos", "Coleções", "Lista sem o item", "A lista sem nenhuma cópia do item.", [["lista", "lista", []], ["item", "qualquer", null]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: var it: Variant = p.v("item"); return p.l("lista").filter(func(x: Variant) -> bool: return not (typeof(x) == typeof(it) and x == it)))
	_op("col.tamanho", "Coleções", "Tamanho", "Quantos itens tem a lista (ou a tabela).", [["lista", "qualquer", []]], [["tamanho", "num"]], "", func(p: CowPasso) -> Variant: var x: Variant = p.v("lista"); return float(x.size()) if (x is Array or x is Dictionary) else 0.0)
	_op("col.item", "Coleções", "Item na posição", "O item na posição (a primeira é 1). Posição negativa conta do fim.", [["lista", "lista", []], ["posição", "num", 1.0]], [["item", "qualquer"]], "", f_item)
	_op("col.contem", "Coleções", "Lista contém", "Sim se o item está na lista.", [["lista", "lista", []], ["item", "qualquer", null]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.l("lista").has(p.v("item")))
	_op("col.posicao", "Coleções", "Posição do item", "Em que posição o item está (0 se não está).", [["lista", "lista", []], ["item", "qualquer", null]], [["posição", "num"]], "", func(p: CowPasso) -> Variant: return float(p.l("lista").find(p.v("item")) + 1))
	_op("col.sortear", "Coleções", "Sortear item", "Um item qualquer da lista, sorteado.", [["lista", "lista", []]], [["item", "qualquer"]], "", func(p: CowPasso) -> Variant: var l := p.l("lista"); return null if l.is_empty() else l[p.sim.rng.randi() % l.size()])
	_op("col.embaralhar", "Coleções", "Embaralhar", "A lista em ordem sorteada.", [["lista", "lista", []]], [["lista", "lista"]], "", f_embaralhar)
	_op("col.juntar", "Coleções", "Juntar listas", "Os itens de a seguidos dos de b.", [["a", "lista", []], ["b", "lista", []]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return p.l("a") + p.l("b"))
	_op("col.sem_repetir", "Coleções", "Sem repetidos", "A lista sem itens repetidos (um conjunto).", [["lista", "lista", []]], [["lista", "lista"]], "", f_sem_repetir)
	_op("col.ordenar", "Coleções", "Ordenar", "Do menor para o maior. Para entidades, escreva a propriedade que decide a ordem.", [["lista", "lista", []], ["propriedade", "texto", "", PROP], ["do maior para o menor", "sim_nao", false]], [["lista", "lista"]], "", f_ordenar)
	_op("col.soma", "Coleções", "Somar a lista", "A soma e a média dos números da lista.", [["lista", "lista", []]], [["soma", "num"], ["média", "num"]], "", f_soma)
	# Itens: ferramentas de inventário (as regras montam o inventário de cada jogo)
	var INV := ["lista", "texto", "inventario", PROP]
	_op("it.guardar", "Itens", "Guardar item", "Põe um item (tabela com nome e o que quiser, entidade, ou só o nome) na lista de uma entidade: completa as pilhas, abre casas novas. Limites (0 = sem limite): tamanho da pilha, número de casas, peso máximo. \"sobrou\": o que não coube.", [["entidade", "entidade", null], INV, ["item", "qualquer", ""], ["quantidade", "num", 1.0], ["pilha", "num", 99.0], ["casas", "num", 0.0], ["peso máximo", "num", 0.0], ["campo do peso", "texto", "peso"]], [["guardou", "num"], ["sobrou", "num"]], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var item: Variant = p.v("item")
		var r := CowItens.guardar(p.sim, _lista_de(p, e), item, p.n("quantidade") if not (item is CowEntidade) else CowItens.qtd_de(item), p.n("pilha"), p.n("casas"), p.n("peso máximo"), p.t("campo do peso"))
		if float(r["guardou"]) > 0.0:
			p.sim.mudar(e, p.t("lista"), r["lista"])
		p.sai("guardou", r["guardou"])
		p.sai("sobrou", r["sobrou"])
		return "então")
	_op("it.tirar", "Itens", "Tirar item", "Tira uma quantidade de um item da lista (das últimas pilhas primeiro). \"itens\": o que saiu (para pôr em outro lugar ou soltar no chão).", [["entidade", "entidade", null], INV, ["nome", "texto", ""], ["quantidade", "num", 1.0]], [["tirou", "num"], ["itens", "lista"]], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var r := CowItens.tirar(p.sim, _lista_de(p, e), p.t("nome"), p.n("quantidade"))
		if float(r["tirou"]) > 0.0:
			p.sim.mudar(e, p.t("lista"), r["lista"])
		p.sai("tirou", r["tirou"])
		p.sai("itens", r["itens"])
		return "então")
	_op("it.quantos", "Itens", "Quantos tem", "Quantos daquele item a lista tem (somando as pilhas).", [["entidade", "entidade", null], INV, ["nome", "texto", ""]], [["quantidade", "num"]], "", func(p: CowPasso) -> Variant: return CowItens.quantos(p.sim, _lista_de(p, p.e("entidade")), p.t("nome")))
	_op("it.peso", "Itens", "Peso da lista", "O peso de tudo (o campo de peso de cada item vezes a quantidade).", [["entidade", "entidade", null], INV, ["campo do peso", "texto", "peso"]], [["peso", "num"]], "", func(p: CowPasso) -> Variant: return CowItens.peso(p.sim, _lista_de(p, p.e("entidade")), p.t("campo do peso")))
	_op("it.passar", "Itens", "Passar item", "Passa um item de uma entidade para outra (do baú para o jogador, para a loja), só o que couber em quem recebe (com os limites dele).", [["de", "entidade", null], ["lista de", "texto", "inventario", PROP], ["para", "entidade", null], ["lista para", "texto", "inventario", PROP], ["nome", "texto", ""], ["quantidade", "num", 1.0], ["pilha", "num", 99.0], ["casas", "num", 0.0], ["peso máximo", "num", 0.0]], [["passou", "num"]], ">então", f_passar_item)
	_op("it.dividir", "Itens", "Dividir pilha", "Separa parte da pilha da posição (1 = a primeira) numa casa nova, no fim da lista.", [["entidade", "entidade", null], INV, ["posição", "num", 1.0], ["quantidade", "num", 1.0]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		p.sim.mudar(e, p.t("lista"), CowItens.dividir(_lista_de(p, e), int(p.n("posição")), p.n("quantidade")))
		return "então")
	_op("it.ordenar", "Itens", "Ordenar itens", "A lista em ordem de um campo (nome, quantidade, peso, raridade, valor...).", [["lista", "lista", []], ["campo", "texto", "nome"], ["do maior", "sim_nao", false]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowItens.ordenar(p.sim, p.l("lista"), p.t("campo"), p.b("do maior")))
	_op("it.filtrar", "Itens", "Filtrar itens", "Só os itens em que o campo compara com o valor (categoria = arma, peso < 5).", [["lista", "lista", []], ["campo", "texto", "categoria"], ["comparação", "opcao", "=", OPS], ["valor", "qualquer", ""]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowItens.filtrar(p.sim, p.l("lista"), p.t("campo"), p.t("comparação"), p.v("valor")))
	_op("it.tem_receita", "Itens", "Tem os ingredientes?", "Se a lista tem tudo da receita. Receita: texto (\"Madeira x2, Pedra\") ou lista de tabelas com nome e quantidade (uma linha de banco de dados). \"falta\": o que falta, em texto.", [["entidade", "entidade", null], INV, ["receita", "qualquer", "Madeira x2"]], [["sim", "sim_nao"], ["falta", "texto"]], "", func(p: CowPasso) -> Variant:
		var f := CowItens.falta(p.sim, _lista_de(p, p.e("entidade")), p.v("receita"))
		return {"sim": f == "", "falta": f})
	_op("it.gastar", "Itens", "Gastar ingredientes", "Tira da lista tudo o que a receita pede, se tiver tudo (senão não tira nada e sai por \"falta\").", [["entidade", "entidade", null], INV, ["receita", "qualquer", "Madeira x2"]], [], ">gastou,falta", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var l := _lista_de(p, e)
		if CowItens.falta(p.sim, l, p.v("receita")) != "":
			return "falta"
		for ing: Array in CowItens.ingredientes(p.v("receita")):
			l = CowItens.tirar(p.sim, l, ing[0], float(ing[1]))["lista"]
		p.sim.mudar(e, p.t("lista"), l)
		return "gastou")
	_op("col.pedaco", "Coleções", "Pedaço da lista", "Os itens da posição \"de\" até \"até\".", [["lista", "lista", []], ["de", "num", 1.0], ["até", "num", 3.0]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return p.l("lista").slice(maxi(int(p.n("de")) - 1, 0), maxi(int(p.n("até")), 0)))
	_op("tab.nova", "Coleções", "Tabela", "Uma tabela com até três pares de nome e valor.", [["nome 1", "texto", ""], ["valor 1", "qualquer", null], ["nome 2", "texto", ""], ["valor 2", "qualquer", null], ["nome 3", "texto", ""], ["valor 3", "qualquer", null]], [["tabela", "tabela"]], "", f_tabela)
	_op("tab.pegar", "Coleções", "Pegar da tabela", "O valor guardado com este nome na tabela.", [["tabela", "tabela", {}], ["nome", "texto", ""]], [["valor", "qualquer"]], "", func(p: CowPasso) -> Variant: return p.v("tabela").get(p.t("nome")) if p.v("tabela") is Dictionary else null)
	_op("tab.por", "Coleções", "Pôr na tabela", "A tabela com este nome valendo este valor.", [["tabela", "tabela", {}], ["nome", "texto", ""], ["valor", "qualquer", null]], [["tabela", "tabela"]], "", func(p: CowPasso) -> Variant: var tb: Dictionary = CowTipos.para("tabela", p.v("tabela")).duplicate(); tb[p.t("nome")] = p.v("valor"); return tb)
	_op("tab.nomes", "Coleções", "Nomes da tabela", "A lista dos nomes guardados na tabela.", [["tabela", "tabela", {}]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return CowTipos.para("tabela", p.v("tabela")).keys())

	# --- Espaço --------------------------------------------------------------------
	_op("esp.ponto", "Espaço", "Ponto", "Um lugar: x para o lado, y para cima, z para a frente (em metros).", [["x", "num", 0.0], ["y", "num", 0.0], ["z", "num", 0.0]], [["ponto", "ponto"]], "", func(p: CowPasso) -> Variant: return Vector3(p.n("x"), p.n("y"), p.n("z")))
	_op("esp.partes", "Espaço", "Partes do ponto", "Separa x, y e z.", [["ponto", "ponto", null]], [["x", "num"], ["y", "num"], ["z", "num"]], "", func(p: CowPasso) -> Variant: var v := p.p("ponto"); return {"x": v.x, "y": v.y, "z": v.z})
	_op("esp.posicao", "Espaço", "Posição de", "Onde a entidade está (a propriedade \"posicao\").", [["entidade", "entidade", null]], [["ponto", "ponto"]], "", func(p: CowPasso) -> Variant: var e := p.e("entidade"); return e.props.get("posicao", Vector3.ZERO) if e else Vector3.ZERO)
	_op("esp.distancia", "Espaço", "Distância", "Entre dois pontos ou duas entidades, em metros.", [["a", "qualquer", null], ["b", "qualquer", null]], [["metros", "num"]], "", func(p: CowPasso) -> Variant: return p.p("a").distance_to(p.p("b")))
	_op("esp.direcao", "Espaço", "Direção para", "Para que lado fica \"para\" olhando de \"de\" (um ponto de tamanho 1).", [["de", "qualquer", null], ["para", "qualquer", null]], [["direção", "ponto"]], "", func(p: CowPasso) -> Variant: var d := p.p("para") - p.p("de"); d.y = 0.0; return d.normalized())
	_op("esp.somar", "Espaço", "Andar a partir de", "O ponto mais a direção vezes a distância.", [["ponto", "ponto", null], ["direção", "ponto", null], ["distância", "num", 1.0]], [["ponto", "ponto"]], "", func(p: CowPasso) -> Variant: return p.p("ponto") + p.p("direção") * p.n("distância"))
	_op("esp.perto", "Espaço", "Entidades perto", "As entidades a até tantos metros do centro (ponto ou entidade). Com modelo, só desse modelo.", [["centro", "qualquer", null], ["raio", "num", 5.0], ["modelo", "texto", "", MOD]], [["lista", "lista"]], "", func(p: CowPasso) -> Variant: return p.sim.perto(_centro(p), p.n("raio"), p.t("modelo"), p.v("centro") if p.v("centro") is CowEntidade else null))
	_op("esp.mais_perto", "Espaço", "A mais perto", "A entidade mais perto do centro, até o raio. Com modelo, só desse modelo.", [["centro", "qualquer", null], ["raio", "num", 20.0], ["modelo", "texto", "", MOD]], [["entidade", "entidade"], ["metros", "num"]], "", f_mais_perto)
	_op("esp.dentro", "Espaço", "Está na área", "Sim se o ponto está a até \"raio\" metros do centro.", [["ponto", "qualquer", null], ["centro", "qualquer", null], ["raio", "num", 5.0]], [["sim", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.p("ponto").distance_to(p.p("centro")) <= p.n("raio"))
	_op("esp.mover", "Espaço", "Mover", "Anda com a entidade nesta direção, esta distância.", [["entidade", "entidade", null], ["direção", "ponto", null], ["distância", "num", 1.0]], [], ">então", f_mover)
	_op("esp.ir_para", "Espaço", "Ir em direção a", "Anda um passo em direção ao destino. Segue por \"chegou\" quando estiver lá.", [["entidade", "entidade", null], ["destino", "qualquer", null], ["passo", "num", 1.0]], [], ">andando,chegou", f_ir_para)
	var CAM := ["caminho", "texto", "", {"dica": "caminho", "fixo": false}]
	_op("esp.seguir_caminho", "Espaço", "Seguir caminho", "Anda num caminho desenhado em Mundo › Caminhos (reta, curva, arco, espiral, órbita). Serve para gente, bicho, plataforma, elevador, projétil (ligue no \"projétil\" de Lançar), efeito. \"a partir de onde está\": a forma do caminho começa nela e vira para onde ela olha (bom para projéteis). \"duração\" (se > 0) troca a velocidade: o caminho inteiro nesse tempo. \"levar o fim até o alvo\": o fim do caminho vai atrás do alvo (teleguiado).", [["entidade", "entidade", null], CAM, ["velocidade", "num", 3.0], ["aceleração", "num", 0.0], ["duração", "num", 0.0], ["repetir", "opcao", "uma vez", {"opcoes": ["uma vez", "repetir", "vai e volta"]}], ["virar", "opcao", "caminho", {"opcoes": ["caminho", "alvo", "nada"]}], ["alvo", "entidade", null], ["levar o fim até o alvo", "sim_nao", false], ["se bater", "opcao", "atravessar", {"opcoes": ["atravessar", "parar", "desviar", "ricochetear", "evento"]}], ["a partir de onde está", "sim_nao", false]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		var c := CowCaminho.achar(p.sim.caminhos, p.t("caminho"))
		if c.is_empty():
			p.sim.avisar("Não existe caminho chamado \"%s\" neste mundo (Mundo › Caminhos)." % p.t("caminho"), p.q.grafo.id, p.no_id, p.q.eu)
			return "então"
		var al: Variant = p.v("alvo")
		p.sim.seguir_caminho(e, c, {"vel": p.n("velocidade"), "acel": p.n("aceleração"), "duracao": p.n("duração"), "repetir": p.t("repetir"), "orientar": p.t("virar"),
			"alvo": al if al is CowEntidade else null, "levar_ao_alvo": p.v("levar o fim até o alvo") == true, "obstaculo": p.t("se bater"), "relativo": p.v("a partir de onde está") == true})
		return "então")
	_op("esp.parar_caminho", "Espaço", "Parar de seguir caminho", "Para no lugar onde está.", [["entidade", "entidade", null]], [], ">então", func(p: CowPasso) -> String:
		p.sim.parar_caminho(p.e("entidade"))
		return "então")
	_op("esp.no_caminho", "Espaço", "Andando no caminho?", "Se a entidade está andando num caminho, e quanto já andou (metros e de 0 a 1).", [["entidade", "entidade", null]], [["andando", "sim_nao"], ["metros", "num"], ["fração", "num"]], "", func(p: CowPasso) -> Variant:
		var e := p.e("entidade")
		var est: Dictionary = p.sim._em_caminho.get(e.id, {}) if e else {}
		var L := CowCaminho.comprimento(est["c"]) if not est.is_empty() else 0.0
		return {"andando": not est.is_empty(), "metros": float(est.get("s", 0.0)), "fração": float(est.get("s", 0.0)) / L if L > 0.0 else 0.0})
	_op("esp.ponto_caminho", "Espaço", "Ponto do caminho", "Um ponto do caminho: na fração (0 = começo, 1 = fim) ou a tantos metros do começo. Sai também a direção e o tamanho do caminho.", [CAM, ["fração", "num", 0.5], ["em metros", "num", -1.0]], [["ponto", "ponto"], ["direção", "ponto"], ["tamanho", "num"]], "", func(p: CowPasso) -> Variant:
		var c := CowCaminho.achar(p.sim.caminhos, p.t("caminho"))
		var L := CowCaminho.comprimento(c)
		var s := p.n("em metros") if p.n("em metros") >= 0.0 else p.n("fração") * L
		return {"ponto": CowCaminho.ponto(c, s), "direção": CowCaminho.direcao(c, s), "tamanho": L})
	_op("jog.camera_caminho", "Câmera", "Câmera pelo caminho", "A câmera passa pelo caminho em tantos segundos olhando para alguém ou um ponto (sem ninguém: para quem ela segue) — o voo da câmera numa cena, a volta em torno do castelo. \"repetir\" para rodar sem parar; \"Câmera voltar a seguir\" sai.", [CAM, ["segundos", "num", 6.0], ["olhar para", "entidade", null], ["ponto", "ponto", null], ["repetir", "sim_nao", false]], [], ">então", func(p: CowPasso) -> String:
		var c := CowCaminho.achar(p.sim.caminhos, p.t("caminho"))
		if c.is_empty():
			return "então"
		var ol: Variant = p.v("olhar para")
		p.sim.camera["trilho"] = {"c": c, "t0": p.sim.tempo, "dur": maxf(p.n("segundos"), 0.1), "olhar": ol if ol is CowEntidade else (p.v("ponto") if p.v("ponto") is Vector3 else null), "repetir": p.v("repetir") == true}
		return "então")
	_op("ent.dar_nome", "Entidades", "Dar nome", "Muda o nome da entidade (o cavalo que o jogador batizou, o título que o herói ganhou). As caixinhas que acham pelo nome passam a achar pelo novo.", [["entidade", "entidade", null], ["nome", "texto", ""]], [], ">então", func(p: CowPasso) -> String:
		var e := p.e("entidade")
		if e:
			e.nome = p.t("nome")
			p.sim.mudados[e.id] = true
		return "então")
	_op("esp.virar_para", "Espaço", "Virar para", "Vira a entidade de frente para outra (o NPC olha para quem fala com ele, a torre mira o inimigo) ou para um ponto.", [["entidade", "entidade", null], ["para quem", "entidade", null], ["ponto", "ponto", null]], [["giro", "num"]], ">então", f_virar_para)
	_op("esp.colocar", "Espaço", "Pôr em", "Põe a entidade neste lugar.", [["entidade", "entidade", null], ["ponto", "ponto", null]], [], ">então", func(p: CowPasso) -> String: p.sim.mudar(p.e("entidade"), "posicao", p.p("ponto")); return "então")

	# --- Tempo ---------------------------------------------------------------------
	_op("tmp.agora", "Tempo", "Tempo de jogo", "Quantos segundos de jogo passaram desde o começo.", [], [["segundos", "num"]], "", func(p: CowPasso) -> Variant: return p.sim.tempo)
	_op("tmp.calendario", "Tempo", "Calendário", "Dia, hora, estação e ano de agora.", [], [["dia", "num"], ["hora", "num"], ["estação", "texto"], ["ano", "num"]], "", func(p: CowPasso) -> Variant: return {"dia": float(p.sim.dia()), "hora": float(p.sim.hora()), "estação": p.sim.estacao(), "ano": float(p.sim.ano())})
	_op("tmp.ir_hora", "Tempo", "Ir até a hora", "Adianta o relógio até a próxima vez que der esta hora (dormir até as 6, esperar a noite): hoje, se ainda não passou; senão, amanhã. A luz muda na hora e as viradas de hora e de dia acontecem. As esperas e os \"A cada\" não pulam.", [["hora", "num", 6.0]], [["horas passadas", "num"]], ">então", f_ir_hora)
	_op("tmp.pausar_jogo", "Tempo", "Pausar o jogo", "Para o tempo do jogo inteiro (menu de pausa, inventário aberto): nada anda, as mentes não pensam, as animações param; as telas e os botões continuam. Sim para pausar, não para continuar.", [["pausar", "sim_nao", true]], [], ">então", func(p: CowPasso) -> String: p.sim.jogo_pausado = p.b("pausar"); return "então")
	_op("tmp.pausado", "Tempo", "Jogo pausado?", "Se o jogo está pausado por \"Pausar o jogo\" (para o botão de pausa alternar).", [], [["pausado", "sim_nao"]], "", func(p: CowPasso) -> Variant: return p.sim.jogo_pausado)
	_op("tmp.velocidade", "Tempo", "Velocidade do jogo", "Deixa o jogo inteiro mais lento ou mais rápido: 0,3 = câmera lenta (o golpe final), 1 = normal, 2 = rápido. Vale até mudar de novo.", [["velocidade", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.velocidade_jogo = clampf(p.n("velocidade"), 0.0, 10.0); return "então")
	_op("jog.sair", "Jogador", "Sair do jogo", "Fecha o jogo (no Studio, para o teste). Para o botão \"Sair\" do menu.", [], [], ">então", func(p: CowPasso) -> String: p.sim.pedido = "sair"; return "então")
	_op("jog.novo_jogo", "Jogador", "Novo jogo", "Começa o jogo de novo do começo (o mundo inicial, como na primeira vez). Para o botão \"Novo jogo\" do menu; para continuar de onde parou, use \"Carregar o jogo\".", [], [], ">então", func(p: CowPasso) -> String: p.sim.pedido = "recomecar"; return "então")
	_op("tmp.passar", "Tempo", "Passar horas", "Adianta o relógio tantas horas (descansar, viajar). Como \"Ir até a hora\", mas contando.", [["horas", "num", 1.0]], [], ">então", func(p: CowPasso) -> String: p.sim.adiantar_relogio(p.n("horas")); return "então")


# --- implementações maiores --------------------------------------------------------

func f_virar_para(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var alvo: Variant = null
	var quem: Variant = p.v("para quem")
	if quem is CowEntidade and (quem as CowEntidade).viva:
		alvo = (quem as CowEntidade).props.get("posicao")
	elif p.ligada("ponto") or p.v("ponto") != null:
		alvo = p.p("ponto")
	var pe: Variant = e.props.get("posicao")
	if alvo is Vector3 and pe is Vector3:
		var d: Vector3 = (alvo as Vector3) - (pe as Vector3)
		if Vector2(d.x, d.z).length() > 0.001:
			var g := fposmod(rad_to_deg(atan2(d.x, d.z)), 360.0)
			p.sim.mudar(e, "giro", g)
			p.sai("giro", g)
	return "então"


## Nome do material e da cor de um valor de cubinho (material * 64 + tinta).
static func _mat_cor(v: int) -> Array:
	if v < 0:
		return ["", ""]
	@warning_ignore("integer_division")
	var id := v / 64 + 1
	var tt := Catalogo.tinta(v % 64)
	var nome := ""
	# o nome da pedra como no pincel da rocha (Pedra, Veio de ouro...), o do chão do mapa, ou o do material
	for mt: Array in CowRocha.MATERIAIS:
		if nome == "" and Modelo.valor(int(mt[1]), int(mt[2])) == v:
			nome = str(mt[0])
	for tp: Dictionary in CowTerreno.TIPOS:
		if nome == "" and int(tp["mat"]) == id and int(tp["tinta"]) == v % 64:
			nome = str(tp["nome"])
	if nome == "":
		nome = "Terra" if id == 61 else ("Grama" if id == 62 else str(Catalogo.material(id).get("nome", "")))
	return [nome, str(tt.get("nome", ""))]


## O ponto das regras (y acima do chão do terreno, como "posicao") no mundo de verdade.
static func _no_mundo(sim: CowSim, pt: Vector3) -> Vector3:
	if sim.terreno:
		pt.y += sim.terreno.altura_em(pt.x, pt.z)
	return pt


func f_cavar_rocha(p: CowPasso) -> String:
	var r := CowRocha.mexer_jogo(p.sim, _no_mundo(p.sim, p.p("ponto")), maxf(p.n("raio"), 0.1), "cavar", 0)
	var mc := _mat_cor(int(r["valor"]))
	p.sai("cubinhos", float(r["cubinhos"]))
	p.sai("material", mc[0])
	p.sai("cor", mc[1])
	p.sai("quantos desse", float(r["quantos"]))
	return "então"


func f_por_rocha(p: CowPasso) -> String:
	var nome := str(p.t("pedra"))
	var v := Modelo.valor(9, 2)
	for mt: Array in CowRocha.MATERIAIS:
		if Catalogo.simples(str(mt[0])) == Catalogo.simples(nome):
			v = Modelo.valor(int(mt[1]), int(mt[2]))
	var r := CowRocha.mexer_jogo(p.sim, _no_mundo(p.sim, p.p("ponto")), maxf(p.n("raio"), 0.1), "encher", v)
	p.sai("cubinhos", float(r["cubinhos"]))
	return "então"


func f_mudar_capim(p: CowPasso) -> String:
	if p.sim.terreno == null:
		p.sai("casas", 0.0)
		return "então"
	var modo := {"Crescer": "crescer", "Encurtar": "encurtar", "Cortar": "cortar", "Altura exata": "altura", "Queimar": "queimar", "Voltar ao normal": "normal"}.get(str(p.t("modo")), "crescer") as String
	var n := p.sim.terreno.mudar_capim(p.p("ponto"), maxf(p.n("raio"), 0.1), modo, p.n("quanto"))
	if n > 0:
		p.sim.terreno_versao += 1
	p.sai("casas", float(n))
	return "então"


func f_capim(p: CowPasso) -> Variant:
	var t := p.sim.terreno
	if t == null:
		return {"altura": 0.0, "metros": 0.0, "tem": false}
	var pt := p.p("ponto")
	var a := t.capim_em(pt.x, pt.z)
	var na_grama := CowTerreno.CAPIM_TIPOS.has(t.tipo_em(pt.x, pt.z))
	return {"altura": a, "metros": a * float(Catalogo.representacao(62, "tracos_altura")), "tem": na_grama and a > 0.04}


func f_tem_rocha(p: CowPasso) -> Variant:
	var v := CowRocha.em_jogo(p.sim, _no_mundo(p.sim, p.p("ponto")))
	var mc := _mat_cor(v)
	return {"tem": v >= 0, "material": mc[0], "cor": mc[1]}


func f_ir_hora(p: CowPasso) -> String:
	var hpd := float(p.sim.projeto.calendario["horas_por_dia"])
	var alvo := fposmod(p.n("hora"), hpd)
	var falta := fposmod(alvo - p.sim.hora_exata(), hpd)
	if falta < 0.001:
		falta = 0.0
	p.sim.adiantar_relogio(falta)
	p.sai("horas passadas", falta)
	return "então"


func f_trocar_material(p: CowPasso) -> String:
	var e: CowEntidade = p.e("entidade")
	var de := Catalogo.id_de(p.t("de"))
	var para := Catalogo.id_de(p.t("para"))
	if e == null or de == 0 or para == 0:
		p.avisar("Trocar material: não achei o material \"%s\"." % (p.t("de") if de == 0 else p.t("para")))
		return "então"
	var t: Dictionary = (e.props.get("troca_material", {}) as Dictionary).duplicate() if e.props.get("troca_material") is Dictionary else {}
	if de == para:
		t.erase(str(de))
	else:
		t[str(de)] = para
	p.sim.mudar(e, "troca_material", t)
	return "então"


func f_mostrar_efeito(p: CowPasso) -> String:
	var nome := p.t("efeito")
	if p.sim.projeto.resolver_efeito(nome).is_empty():
		p.avisar("Mostrar efeito: não achei o efeito \"%s\" (veja o espaço Efeitos)." % nome)
		return "então"
	var pedido := {"efeito": nome, "duracao": p.n("duração"), "seguir": p.b("seguir")}
	var pt: Variant = p.v("ponto")
	if p.ligada("ponto") and pt is Vector3:
		pedido["ponto"] = pt
	else:
		var e: CowEntidade = p.e("entidade")
		if e:
			pedido["entidade"] = e
			pedido["ponto"] = e.props.get("posicao", Vector3.ZERO)
	p.sim.visuais.append(pedido)
	if p.sim.visuais.size() > 500:
		p.sim.visuais.pop_front()
	return "então"


func f_equipar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var d: Dictionary = (e.props.get("equipar", {}) as Dictionary).duplicate() if e.props.get("equipar") is Dictionary else {}
	if p.t("peça") == "":
		d.erase(p.t("encaixe"))
	else:
		d[p.t("encaixe")] = p.t("peça")
	p.sim.mudar(e, "equipar", d)
	return "então"


func f_desequipar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var d: Dictionary = (e.props.get("equipar", {}) as Dictionary).duplicate() if e.props.get("equipar") is Dictionary else {}
	if p.t("encaixe") == "":
		d.clear()
	else:
		d.erase(p.t("encaixe"))
	p.sim.mudar(e, "equipar", d)
	return "então"


func f_gerar_biomas(p: CowPasso) -> String:
	var t := p.sim.terreno
	if t == null:
		return "então"
	var area := Rect2()
	if p.ligada("canto_a") and p.ligada("canto_b"):
		var a := p.p("canto_a")
		var b := p.p("canto_b")
		area = Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))
	if p.sim.projeto.biomas.is_empty():
		p.avisar("Gerar biomas: o projeto ainda não tem biomas (espaço Mundo › Biomas).")
	p.sai("nasceram", float(CowBioma.gerar(p.sim, area, int(p.n("semente")))))
	return "então"


func f_bioma_em(p: CowPasso) -> Variant:
	var pt := p.p("ponto")
	var id := p.sim.terreno.bioma_em(pt.x, pt.z) if p.sim.terreno else ""
	var c := CowBioma.clima(int(p.sim.projeto.mundos.get(p.sim.mundo_id, {}).get("aberto", {}).get("semente", 1)), pt.x, pt.z)
	return {"bioma": str(p.sim.projeto.biomas.get(id, {}).get("nome", "")), "temperatura": c.x, "umidade": c.y}


func f_valor_bioma(p: CowPasso) -> Variant:
	var pt := p.p("ponto")
	var id := p.sim.terreno.bioma_em(pt.x, pt.z) if p.sim.terreno else ""
	var b: Dictionary = p.sim.projeto.biomas.get(id, {})
	var props: Dictionary = b.get("propriedades", {})
	var alvo := Catalogo.simples(p.t("propriedade"))
	for k: String in props:
		if Catalogo.simples(k) == alvo:
			return props[k]
	return null


func f_pintar_bioma(p: CowPasso) -> String:
	if p.sim.terreno == null:
		return "então"
	CowBioma.pintar(p.sim.projeto, p.sim.terreno, p.p("ponto"), maxf(p.n("raio"), 0.1), CowBioma.achar(p.sim.projeto, p.t("bioma")))
	p.sim.terreno_versao += 1
	return "então"


func f_ir_mundo(p: CowPasso) -> String:
	var quem := p.e("quem")
	var vai: Array = [quem] if quem != null else []
	var lv: Variant = p.v("levar junto")
	if lv is Array:
		for x: Variant in lv:
			if x is CowEntidade and not vai.has(x):
				vai.append(x)
	var pt: Variant = p.v("ponto") if p.ligada("ponto") else null
	p.sim.pedido_mundo = {"mundo": p.t("mundo"), "viajantes": vai, "chegada": p.t("chegada"), "ponto": pt}
	return "então"


func f_tocar_nota(p: CowPasso) -> String:
	var nome := p.t("som")
	if CowSom.achar(p.sim.projeto.sons, nome).is_empty():
		p.avisar("Tocar nota: não achei o som \"%s\" (veja o espaço Som)." % nome)
		return "então"
	var semis := float(maxi(CowSom.NOTAS.find(p.t("nota")), 0)) + 12.0 * roundf(p.n("oitava"))
	p.sim.pedir_som(nome, p.e("entidade"), null, p.n("volume"), semis)
	return "então"


func f_volume_pista(p: CowPasso) -> String:
	if not (p.sim.musica.get("pistas") is Dictionary):
		p.sim.musica["pistas"] = {}
	var k := Catalogo.simples(p.t("pista"))
	if p.n("volume") < 0.0:
		(p.sim.musica["pistas"] as Dictionary).erase(k)
	else:
		p.sim.musica["pistas"][k] = clampf(p.n("volume"), 0.0, 1.0)
	return "então"


func f_tocar_som(p: CowPasso) -> String:
	var nome := p.t("som")
	if CowSom.achar(p.sim.projeto.sons, nome).is_empty():
		p.avisar("Tocar som: não achei o som \"%s\" (veja o espaço Som)." % nome)
		return "então"
	var pt: Variant = p.v("ponto")
	if p.ligada("ponto") and pt is Vector3:
		p.sim.pedir_som(nome, null, pt, p.n("volume"), p.n("tom"))
	else:
		p.sim.pedir_som(nome, p.e("entidade"), null, p.n("volume"), p.n("tom"))
	return "então"


func f_tocar_animacao(p: CowPasso) -> String:
	var r := p.t("repetir")
	var rep: Variant = null
	if r == "sim":
		rep = true
	elif r == "não":
		rep = false
	p.sim.tocar_animacao(p.e("entidade"), p.t("animação"), p.n("velocidade") if p.n("velocidade") > 0.0 else -1.0, rep)
	return "então"


func f_tocando_animacao(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	if e == null:
		return false
	var id := str(p.sim.projeto.resolver_animacao(p.t("animação")).get("id", ""))
	return not CowAnimacao.tocando(e.anim, id).is_empty()


func f_tempo_animacao(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	var anim := p.sim.projeto.resolver_animacao(p.t("animação"))
	if e == null or anim.is_empty():
		return {"segundos": 0.0, "fração": 0.0}
	var ent := CowAnimacao.tocando(e.anim, str(anim["id"]))
	if ent.is_empty():
		return {"segundos": 0.0, "fração": 0.0}
	var dur := maxf(float(anim.get("duracao", 1.0)), 0.001)
	var t := CowAnimacao.tempo_de(ent, dur, p.sim.tempo)
	return {"segundos": t, "fração": t / dur}


func f_mexer_parte(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var canal: String = {"giro": "giro", "posição": "posicao", "tamanho": "tamanho"}.get(p.t("o que"), "giro")
	CowAnimacao.mexer(e.anim, p.t("parte"), canal, Vector3(p.n("x"), p.n("y"), p.n("z")), p.sim.tempo, p.n("segundos"))
	p.sim._animados[e.id] = e
	return "então"


func f_soltar_parte(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null or not e.anim.has("extra"):
		return "então"
	var parte := p.t("parte")
	var ex: Dictionary = e.anim["extra"]
	for n: String in ex:
		if parte != "" and Catalogo.simples(n) != Catalogo.simples(parte):
			continue
		for canal: String in ex[n]:
			CowAnimacao.mexer(e.anim, n, canal, Vector3.ONE if canal == "tamanho" else Vector3.ZERO, p.sim.tempo, p.n("segundos"))
	return "então"


func _construir(p: CowPasso, modelo: String, props: Dictionary) -> CowEntidade:
	CowConstrucao.preparar(p.sim.projeto)
	return p.sim.criar(modelo, props)


func f_con_parede(p: CowPasso) -> String:
	var a := p.p("de")
	var b := p.p("até")
	var d := Vector2(b.x - a.x, b.z - a.z)
	if d.length() < 0.05:
		p.avisar("Construir parede: os dois pontos são iguais.")
		return "então"
	var e := _construir(p, "parede", {"posicao": Vector3((a.x + b.x) * 0.5, a.y, (a.z + b.z) * 0.5), "giro": rad_to_deg(atan2(-d.y, d.x)),
		"comprimento": d.length(), "altura": p.n("altura"), "espessura": p.n("espessura"), "material": float(maxi(Catalogo.id_de(p.t("material")), 1)), "tinta": p.n("tinta")})
	p.sai("parede", e)
	return "então"


func f_con_piso(p: CowPasso) -> String:
	var e := _construir(p, "piso", {"posicao": p.p("meio"), "largura": p.n("largura"), "fundo": p.n("fundo"),
		"material": float(maxi(Catalogo.id_de(p.t("material")), 1)), "tinta": p.n("tinta")})
	p.sai("piso", e)
	return "então"


func f_con_telhado(p: CowPasso) -> String:
	var m := p.p("meio")
	var e := _construir(p, "telhado", {"posicao": Vector3(m.x, m.y + p.n("altura"), m.z), "largura": p.n("largura"), "fundo": p.n("fundo"),
		"inclinacao": p.n("inclinação"), "material": float(maxi(Catalogo.id_de(p.t("material")), 1)), "tinta": p.n("tinta")})
	p.sai("telhado", e)
	return "então"


func f_con_abertura(p: CowPasso) -> String:
	var w := p.e("parede")
	if w == null:
		p.avisar("Abrir porta ou janela: ligue uma parede.")
		return "então"
	var r := CowConstrucao.abrir(p.sim.projeto, w.props, p.p("ponto"), p.t("tipo"))
	if r.is_empty():
		p.avisar("Abrir porta ou janela: não cabe nesse lugar da parede.")
		return "então"
	p.sim.mudar(w, "aberturas", r["aberturas"])
	var e := _construir(p, r["modelo"], r["props"])
	p.sai("coisa", e)
	return "então"


static var _ruidos := {}
## O mundo aberto gera regiões noutras linhas (threads): as guardas de ruídos e fórmulas são trancadas.
static var _trava := Mutex.new()

func f_ruido(p: CowPasso) -> Variant:
	var sem := int(p.n("semente"))
	var cam := clampi(int(p.n("camadas")), 1, 8)
	var k := Vector2i(sem, cam)
	_trava.lock()
	var r: FastNoiseLite = _ruidos.get(k)
	if r == null:
		r = FastNoiseLite.new()
		r.seed = sem
		r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		r.fractal_octaves = cam
		r.frequency = 1.0
		_ruidos[k] = r
	_trava.unlock()
	var pt := p.p("ponto")
	var esc := maxf(p.n("escala"), 0.01)
	return clampf(r.get_noise_2d(pt.x / esc, pt.z / esc) * 0.5 + 0.5, 0.0, 1.0)


func f_mudar_altura(p: CowPasso) -> String:
	var t := p.sim.terreno
	if t == null:
		return "então"
	var pt := p.p("ponto")
	var r := maxf(p.n("raio"), t.cel * 0.72)
	var h := p.n("altura")
	var modo := p.t("modo")
	var i0 := clampi(int(floor((pt.x - r - t.canto.x) / t.cel)), 0, t.n)
	var i1 := clampi(int(ceil((pt.x + r - t.canto.x) / t.cel)), 0, t.n)
	var j0 := clampi(int(floor((pt.z - r - t.canto.y) / t.cel)), 0, t.n)
	var j1 := clampi(int(ceil((pt.z + r - t.canto.y) / t.cel)), 0, t.n)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if Vector2(t.canto.x + i * t.cel - pt.x, t.canto.y + j * t.cel - pt.z).length() > r:
				continue
			var k := j * (t.n + 1) + i
			match modo:
				"somar":
					t.alturas[k] += h
				"no mínimo":
					t.alturas[k] = maxf(t.alturas[k], h)
				"no máximo":
					t.alturas[k] = minf(t.alturas[k], h)
				_:
					t.alturas[k] = h
	p.sim.terreno_versao += 1
	return "então"


func f_pintar_chao(p: CowPasso) -> String:
	var t := p.sim.terreno
	if t == null:
		return "então"
	var tipo := 0
	for i in CowTerreno.TIPOS.size():
		if Catalogo.simples(CowTerreno.TIPOS[i]["nome"]) == Catalogo.simples(p.t("chão")):
			tipo = i
	var pt := p.p("ponto")
	if p.n("raio") <= 0.0:
		if t.dentro(pt.x, pt.z):
			var c := t.casa_de(pt.x, pt.z)
			t.chao[clampi(c.y, 0, t.n - 1) * t.n + clampi(c.x, 0, t.n - 1)] = tipo
	else:
		t.pintar_pincel(pt, p.n("raio"), tipo, "redondo", 0.0)
	p.sim.terreno_versao += 1
	return "então"


func f_cada_casa(p: CowPasso) -> String:
	var t := p.sim.terreno
	if t == null:
		return "fim"
	var passo := maxf(p.n("passo"), t.cel * 0.25)
	# gerando só uma parte (uma região do mundo aberto, a área marcada): só as casas dela
	var area := Rect2(t.canto, Vector2(t.lado(), t.lado()))
	if p.sim.area_gerando.size != Vector2.ZERO:
		area = area.intersection(p.sim.area_gerando)
	# a grade dos pontos segue o mundo (não o chão): regiões vizinhas de um mundo aberto se encaixam
	var ox := floorf(area.position.x / passo) * passo
	var oz := floorf(area.position.y / passo) * passo
	var ni := int(ceil((area.end.x - ox) / passo))
	var n := int(ceil((area.end.y - oz) / passo))
	for j in n:
		p.sim.progresso = float(j) / float(n)
		if p.sim.cancelar:
			p.sim.abortado = true
			return "fim"
		for i in ni:
			var pt := Vector3(ox + (i + 0.5) * passo, 0.0, oz + (j + 0.5) * passo)
			if pt.x < area.position.x or pt.z < area.position.y or pt.x > area.end.x or pt.z > area.end.y:
				continue
			p.sai("ponto", pt)
			p.seguir("cada casa")
			if p.q.interromper or p.sim.abortado:
				p.q.interromper = false
				return "fim"
	p.sim.progresso = 1.0
	return "fim"


func f_usar_pincel(p: CowPasso) -> String:
	var pc: Dictionary = {}
	for k: String in p.sim.projeto.pinceis:
		var x: Dictionary = p.sim.projeto.pinceis[k]
		if k == p.t("pincel") or Catalogo.simples(str(x.get("nome", ""))) == Catalogo.simples(p.t("pincel")):
			pc = x
	if pc.is_empty():
		p.avisar("Usar pincel: não achei o pincel \"%s\"." % p.t("pincel"))
		return "então"
	var pt := p.p("ponto")
	var perto := []
	for e: CowEntidade in p.sim.perto(pt, p.n("raio") + float(pc.get("espaco", 1.5)) + 1.0):
		perto.append({"props": {"posicao": e.props["posicao"]}})
	var novas := CowPincel.planejar(p.sim.projeto, pc, p.sim.terreno, perto, pt, p.n("raio"), p.sim)
	for d: Dictionary in novas:
		p.sim.criar(d["modelo"], d["props"])
	p.sai("quantas", float(novas.size()))
	return "então"


func f_usar_carimbo(p: CowPasso) -> String:
	var c: Dictionary = {}
	for k: String in p.sim.projeto.carimbos:
		var x: Dictionary = p.sim.projeto.carimbos[k]
		if k == p.t("carimbo") or Catalogo.simples(str(x.get("nome", ""))) == Catalogo.simples(p.t("carimbo")):
			c = x
	if c.is_empty():
		p.avisar("Usar carimbo: não achei o carimbo \"%s\"." % p.t("carimbo"))
		return "então"
	var pt := p.p("ponto")
	if p.sim.terreno and is_zero_approx(p.n("giro")) and not (c.get("terreno", {}) as Dictionary).is_empty():
		var tam: Array = c["tam"]
		p.sim.terreno.colar_regiao(c["terreno"], Vector2(pt.x, pt.z) - Vector2(float(tam[0]), float(tam[1])) * 0.5)
		p.sim.terreno_versao += 1
	for d: Dictionary in CowCarimbo.planejar(c, Vector2(pt.x, pt.z), p.n("giro"), 1.0, p.sim.rng.randi()):
		p.sim.criar(d["modelo"], d["props"], str(d.get("nome", "")))
	return "então"


func f_regioes_em(p: CowPasso) -> Variant:
	var pt := p.p("ponto")
	var l := CowRegiao.em(p.sim.regioes, Vector2(pt.x, pt.z))
	return {"regiões": l, "principal": l[0] if not l.is_empty() else ""}


static func _frente(e: CowEntidade) -> Vector3:
	if e == null:
		return Vector3(0, 0, 1)
	var g := deg_to_rad(float(e.props.get("giro", 0.0)) if e.props.get("giro") is float else 0.0)
	return Vector3(sin(g), 0, cos(g))


func f_lancar(p: CowPasso) -> String:
	var de := p.e("de")
	if de == null:
		return "então"
	var modelo := p.sim.projeto.resolver_modelo(p.t("modelo"))
	if modelo == "":
		p.avisar("Lançar: não achei o modelo \"%s\" do projétil." % p.t("modelo"))
		return "então"
	var dir := p.p("direção") if p.ligada("direção") or p.escrito("direção", null) != null else _frente(de)
	if dir.length() < 0.0001:
		dir = _frente(de)
	dir = dir.normalized()
	var pos: Vector3 = de.props.get("posicao", Vector3.ZERO)
	var inicio := pos + Vector3(0, p.n("altura"), 0) + Vector3(dir.x, 0, dir.z).normalized() * 0.6
	var pr := p.sim.criar(modelo, {"posicao": inicio, "velocidade": dir * p.n("velocidade"), "gravidade": p.n("gravidade"), "alcance": p.n("alcance"),
		"raio": p.n("raio"), "acerta": true, "atravessa": p.b("atravessa"), "dono": de, "_origem": inicio, "giro": rad_to_deg(atan2(dir.x, dir.z))})
	p.sai("projétil", pr)
	return "então"


func f_area(p: CowPasso) -> Variant:
	var c := p.e("centro")
	var centro: Vector3 = c.props.get("posicao", Vector3.ZERO) if c else Vector3.ZERO
	var dir := p.p("direção") if p.ligada("direção") or p.escrito("direção", null) != null else _frente(c)
	var d2 := Vector2(dir.x, dir.z).normalized() if Vector2(dir.x, dir.z).length() > 0.0001 else Vector2(0, 1)
	var alc := p.n("alcance")
	var forma := p.t("forma")
	var modelo := p.sim.projeto.resolver_modelo(p.t("modelo")) if p.t("modelo") != "" else ""
	var r := []
	for e: CowEntidade in p.sim.perto(centro, alc + 1.0, modelo):
		if p.b("sem quem lança") and e == c:
			continue
		if e.props.get("acerta", false):
			continue
		var ep: Vector3 = e.props["posicao"]
		var rel := Vector2(ep.x - centro.x, ep.z - centro.z)
		var dentro := false
		match forma:
			"cone":
				dentro = rel.length() <= alc and (rel.length() < 0.01 or absf(rad_to_deg(d2.angle_to(rel))) <= p.n("ângulo") * 0.5)
			"linha":
				var ao := rel.dot(d2)
				dentro = ao >= 0.0 and ao <= alc and absf(rel.dot(Vector2(-d2.y, d2.x))) <= p.n("largura") * 0.5
			"quadrado":
				dentro = absf(rel.x) <= alc and absf(rel.y) <= alc
			_:
				dentro = rel.length() <= alc
		if dentro:
			r.append(e)
	if p.sim.depurar:
		p.sim.marcas.append({"tipo": "area", "forma": forma, "centro": centro, "dir": d2, "alcance": alc, "angulo": p.n("ângulo"), "largura": p.n("largura"), "ate": p.sim.tempo + 0.6})
	return {"entidades": r, "quantas": float(r.size())}


func f_empurrar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var d := p.p("direção")
	d.y = 0.0
	if d.length() < 0.0001:
		d = _frente(e)
	var m := maxf(p.sim._np(e, "massa", 1.0), 0.01)
	var v: Vector3 = e.props.get("velocidade", Vector3.ZERO) if e.props.get("velocidade") is Vector3 else Vector3.ZERO
	p.sim.mudar(e, "velocidade", v + (d.normalized() * p.n("força") + Vector3(0, p.n("para cima"), 0)) / m)
	return "então"


func f_mudar_por(p: CowPasso) -> String:
	var e := p.e("entidade")
	var nome := p.t("propriedade")
	if e == null or nome == "":
		return "então"
	var q := p.n("quanto")
	var sim: CowSim = p.sim  # o passo é reaproveitado; a função de depois guarda o simulador
	sim.mudar(e, nome, float(sim.ler(e, nome) if sim.ler(e, nome) is float else 0.0) + q)
	sim.depois(p.n("segundos"), func() -> void:
		if e.viva:
			sim.mudar(e, nome, float(sim.ler(e, nome) if sim.ler(e, nome) is float else 0.0) - q))
	return "então"


func f_pronto(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "ainda não"
	var chave := "_recarga_" + p.t("habilidade")
	var quando := float(e.get_meta(chave, -INF))
	if p.sim.tempo >= quando:
		e.set_meta(chave, p.sim.tempo + p.n("recarga"))
		p.sai("falta", 0.0)
		return "pode"
	p.sai("falta", quando - p.sim.tempo)
	return "ainda não"


static func _id_tela(p: CowPasso) -> String:
	var t := p.t("tela")
	if p.sim.projeto.telas.has(t):
		return t
	for k: String in p.sim.projeto.telas:
		if Catalogo.simples(str(p.sim.projeto.telas[k].get("nome", ""))) == Catalogo.simples(t):
			return k
	return t


func f_camada_ui(p: CowPasso) -> String:
	var nome := Catalogo.simples(p.t("camada"))
	var agora := 1.0
	for c: Dictionary in p.sim.projeto.camadas_ui:
		if Catalogo.simples(str(c.get("nome", ""))) == nome:
			agora = CowTela.alfa_camada(p.sim.projeto, p.sim, {"grupo": c.get("nome", "")})
	p.sim.camadas_ui[nome] = {"de": agora, "para": clampf(p.n("transparência"), 0.0, 1.0) if p.b("aparece") else 0.0, "desde": p.sim.tempo, "segundos": maxf(p.n("segundos"), 0.0)}
	return "então"


## A lista de itens de uma entidade (vazia se a propriedade não é lista).
func _lista_de(p: CowPasso, e: CowEntidade) -> Array:
	var l: Variant = p.sim.ler(e, p.t("lista")) if e else null
	return l if l is Array else []


func f_passar_item(p: CowPasso) -> String:
	var de := p.e("de")
	var para := p.e("para")
	if de == null or para == null:
		p.sai("passou", 0.0)
		return "então"
	var l_de: Variant = p.sim.ler(de, p.t("lista de"))
	var l_para: Variant = p.sim.ler(para, p.t("lista para"))
	var origem: Array = l_de if l_de is Array else []
	var destino: Array = l_para if l_para is Array else []
	var tem := CowItens.quantos(p.sim, origem, p.t("nome"))
	var quer := minf(p.n("quantidade"), tem)
	var passou := 0.0
	var tirado := CowItens.tirar(p.sim, origem, p.t("nome"), quer)
	for it: Variant in tirado["itens"]:
		var g := CowItens.guardar(p.sim, destino, it, CowItens.qtd_de(it), p.n("pilha"), p.n("casas"), p.n("peso máximo"))
		destino = g["lista"]
		passou += float(g["guardou"])
	# o que não coube volta para quem deu
	var volta := quer - passou
	var nova_origem: Array = tirado["lista"]
	if volta > 0.0 and not (tirado["itens"] as Array).is_empty():
		nova_origem = CowItens.guardar(p.sim, nova_origem, tirado["itens"][0], volta)["lista"]
	p.sim.mudar(de, p.t("lista de"), nova_origem)
	p.sim.mudar(para, p.t("lista para"), destino)
	p.sai("passou", passou)
	return "então"


func f_parametro_ui(p: CowPasso) -> String:
	var chave := _id_tela(p) + "/" + p.t("elemento")
	if not p.sim.ui_valores.has(chave):
		p.sim.ui_valores[chave] = {}
	var v: Variant = p.v("valor")
	p.sim.ui_valores[chave][p.t("parâmetro")] = CowTipos.texto(v) if not (v is float) else (str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v)
	return "então"


func f_ler_parametro_ui(p: CowPasso) -> Variant:
	var tid := _id_tela(p)
	var nome := p.t("parâmetro")
	var sobre: Dictionary = p.sim.ui_valores.get(tid + "/" + p.t("elemento"), {})
	if sobre.has(nome):
		return str(sobre[nome])
	for el: Dictionary in p.sim.projeto.telas.get(tid, {}).get("elementos", []):
		if str(el.get("id", "")) == p.t("elemento") and str(el.get("tipo", "")) == "componente":
			var comp: Dictionary = p.sim.projeto.componentes.get(CowTela.achar_componente(p.sim.projeto, str(el.get("componente", ""))), {})
			return str(CowTela.valores(el, comp).get(nome, ""))
	return ""


func f_alternar_tela(p: CowPasso) -> String:
	var id := _id_tela(p)
	if p.sim.telas_abertas.has(id):
		p.sim.telas_abertas.erase(id)
	else:
		p.sim.telas_abertas[id] = true
	return "então"


func f_balao(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e:
		p.sim.baloes = p.sim.baloes.filter(func(b: Dictionary) -> bool: return b["ent"] != e)
		p.sim.baloes.append({"ent": e, "texto": CowTela.preencher(p.t("texto"), e, p.sim), "ate": p.sim.tempo + p.n("segundos")})
	return "então"


func f_conversa(p: CowPasso) -> String:
	var c := CowConversa.achar(p.sim.projeto, p.t("conversa"))
	if c.is_empty():
		p.avisar("Começar conversa: não achei a conversa \"%s\"." % p.t("conversa"))
		return "então"
	var jog: CowEntidade = p.e("jogador") if p.ligada("jogador") else (p.sim.camera.get("seguir") if p.sim.camera.get("seguir") is CowEntidade else null)
	CowConversa.comecar(p.sim, c, p.e("com"), jog)
	return "então"


func _missao(p: CowPasso) -> Dictionary:
	var m := CowMissao.achar(p.sim.projeto.missoes, p.t("missão"))
	if m.is_empty() and p.t("missão") != "":
		p.sim.avisar("Não existe missão chamada \"%s\" (Telas › Missões)." % p.t("missão"), p.q.grafo.id, p.no_id, p.q.eu)
	return m


func f_cumprir(p: CowPasso) -> String:
	var q: Variant = p.v("objetivo")
	if q is float or q is int:
		q = int(q) - 1
	return "cumpriu" if CowMissao.cumprir(p.sim, _missao(p), q) else "não"


func f_missao_estado(p: CowPasso) -> Variant:
	var m := _missao(p)
	var est := CowMissao.estado(p.sim, m)
	var st: Dictionary = p.sim.missoes.get(str(m.get("id", "")), {})
	var objs: Array = m.get("objetivos", [])
	var obrig := objs.filter(func(o: Dictionary) -> bool: return not bool(o.get("opcional", false))).size()
	var feitos := 0
	for i in objs.size():
		if not bool(objs[i].get("opcional", false)) and st.get("feitos", {}).has(str(i)):
			feitos += 1
	var prog := 1.0 if est == "concluída" else (float(feitos) / obrig if obrig > 0 else 0.0)
	return {"estado": est, "ativa": est == "ativa", "concluída": est == "concluída", "objetivo": CowMissao.atual(p.sim, m) if est == "ativa" else "", "progresso": prog}


func f_impulso(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var d := p.p("direção")
	d.y = 0.0
	if d.length() < 0.0001 and p.n("para cima") == 0.0:
		d = _frente(e)
	var m := maxf(p.sim._np(e, "massa", 1.0), 0.01)
	var v: Vector3 = e.props.get("velocidade", Vector3.ZERO) if e.props.get("velocidade") is Vector3 else Vector3.ZERO
	var dd := d.normalized() if d.length() > 0.0001 else Vector3.ZERO
	p.sim.mudar(e, "velocidade", v + (dd * p.n("força") + Vector3(0, p.n("para cima"), 0)) / m)
	return "então"


func f_forca(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "então"
	var f := p.p("força") * p.n("vezes")
	var antes: Vector3 = e.props.get("_forca", Vector3.ZERO) if e.props.get("_forca") is Vector3 else Vector3.ZERO
	e.props["_forca"] = antes + f
	p.sim._moveis[e.id] = e
	return "então"


func f_pular(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null or not (e.props.get("posicao") is Vector3):
		return "no ar"
	if (e.props["posicao"] as Vector3).y > 0.01:
		return "no ar"
	var g := p.sim._np(e, "gravidade", 0.0)
	if g <= 0.0:
		g = float(p.sim.projeto.fisica.get("gravidade", 20.0))
		p.sim.mudar(e, "gravidade", g)  # sem gravidade ela nunca voltaria
	var v: Vector3 = e.props.get("velocidade", Vector3.ZERO) if e.props.get("velocidade") is Vector3 else Vector3.ZERO
	v.y = sqrt(2.0 * g * maxf(p.n("altura"), 0.0))
	p.sim.mudar(e, "velocidade", v)
	return "pulou"


func f_velocidade(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	var v: Vector3 = e.props.get("velocidade", Vector3.ZERO) if e and e.props.get("velocidade") is Vector3 else Vector3.ZERO
	return {"velocidade": v, "rapidez": v.length()}


func f_corda(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null or not (e.props.get("posicao") is Vector3):
		return "solta"
	var ancora: Variant = p.v("presa a")
	var outro: CowEntidade = ancora if ancora is CowEntidade and (ancora as CowEntidade).viva else null
	var ap: Vector3 = outro.props.get("posicao", Vector3.ZERO) if outro else (ancora if ancora is Vector3 else CowTipos.para("ponto", ancora))
	var pos: Vector3 = e.props["posicao"]
	var dif := Vector3(pos.x - ap.x, 0, pos.z - ap.z)
	var L := maxf(p.n("comprimento"), 0.0)
	var d := dif.length()
	if d <= L or d < 0.0001:
		return "solta"
	var dir := dif / d
	var sobra := d - L
	var dois := p.b("puxa os dois") and outro != null
	var meu := sobra * (0.5 if dois else 1.0)
	p.sim.mudar(e, "posicao", p.sim.mover_sem_atravessar(e, pos, pos - dir * meu))
	if dois:
		var op: Vector3 = outro.props["posicao"]
		p.sim.mudar(outro, "posicao", p.sim.mover_sem_atravessar(outro, op, op + dir * (sobra - meu)))
	# tira a parte da velocidade que puxava para longe
	var v: Variant = e.props.get("velocidade")
	if v is Vector3:
		var fora := (v as Vector3).dot(dir)
		if fora > 0.0:
			p.sim.mudar(e, "velocidade", (v as Vector3) - dir * fora)
	return "esticada"


func f_mira(p: CowPasso) -> Variant:
	var st: Vector2 = p.sim.eixos.get("mirar", Vector2.ZERO)
	if st.length() > 0.05:
		return {"direção": CowControles.para_o_mundo(st, float(p.sim.camera.get("giro", 45.0))).normalized(), "mirando": true, "força": minf(st.length(), 1.0)}
	var seg: Variant = p.sim.camera.get("seguir")
	var mm: Variant = p.sim.mouse.get("mundo")
	if seg is CowEntidade and mm is Vector3 and (seg as CowEntidade).props.get("posicao") is Vector3:
		var sp: Vector3 = (seg as CowEntidade).props["posicao"]
		var d := Vector3(mm.x - sp.x, 0, mm.z - sp.z)
		if d.length() > 0.05:
			return {"direção": d.normalized(), "mirando": true, "força": 1.0}
	return {"direção": Vector3.ZERO, "mirando": false, "força": 0.0}


func f_mouse(p: CowPasso) -> Variant:
	var mm: Variant = p.sim.mouse.get("mundo")
	var quem: CowEntidade = null
	if mm is Vector3:
		var md := 1.5
		for o: CowEntidade in p.sim.perto(mm, 1.5):
			var op: Vector3 = o.props["posicao"]
			var dd := Vector2(op.x - mm.x, op.z - mm.z).length()
			if dd < md:
				md = dd
				quem = o
	return {"ponto": mm if mm is Vector3 else Vector3.ZERO, "no chão": mm is Vector3, "entidade": quem,
		"esquerdo": bool(p.sim.mouse.get("esquerdo", false)), "direito": bool(p.sim.mouse.get("direito", false))}


func f_girar_camera(p: CowPasso) -> String:
	var g := float(p.sim.camera.get("giro", 45.0))
	p.sim.camera["giro"] = fposmod(g + p.n("graus") if p.t("modo") == "somar" else p.n("graus"), 360.0)
	return "então"


func _banco(p: CowPasso) -> Dictionary:
	var b := CowBanco.achar(p.sim.projeto.bancos, p.t("banco"))
	if b.is_empty() and p.t("banco") != "":
		p.sim.avisar("Não existe banco de dados chamado \"%s\" (Lógica › Bancos de dados)." % p.t("banco"), p.q.grafo.id, p.no_id, p.q.eu)
	return b


func f_banco_valor(p: CowPasso) -> Variant:
	var b := _banco(p)
	var l := CowBanco.achar_linha(b, "", p.v("linha"))
	if l.is_empty() or not l.has(p.t("coluna")):
		return {"valor": null, "achou": false}
	return {"valor": l[p.t("coluna")], "achou": true}


func f_banco_linha(p: CowPasso) -> Variant:
	var l := CowBanco.achar_linha(_banco(p), p.t("coluna"), p.v("valor"))
	return {"linha": l, "achou": not l.is_empty()}


func f_banco_linhas(p: CowPasso) -> Variant:
	var todas := CowBanco.todas(_banco(p))
	var col := p.t("coluna")
	if col == "":
		return todas
	var op := p.t("comparação")
	var val: Variant = p.v("valor")
	return todas.filter(func(l: Dictionary) -> bool: return l.has(col) and comparar(l[col], op, val))


func f_banco_sortear(p: CowPasso) -> Variant:
	var todas := CowBanco.todas(_banco(p))
	if todas.is_empty():
		return {"linha": {}, "achou": false}
	var col := p.t("peso")
	if col == "":
		return {"linha": todas[p.sim.rng.randi_range(0, todas.size() - 1)], "achou": true}
	var total := 0.0
	for l: Dictionary in todas:
		total += maxf(float(CowBanco.converter("num", l.get(col, 0.0))), 0.0)
	if total <= 0.0:
		return {"linha": {}, "achou": false}
	var r := p.sim.rng.randf() * total
	for l: Dictionary in todas:
		r -= maxf(float(CowBanco.converter("num", l.get(col, 0.0))), 0.0)
		if r <= 0.0:
			return {"linha": l, "achou": true}
	return {"linha": todas[-1], "achou": true}


func f_carregar_jogo(p: CowPasso) -> String:
	if not CowSalvar.existe(p.sim.projeto, p.t("espaço")):
		return "não existe"
	p.sim.pedido_carregar = p.t("espaço")
	return "vai carregar"


func f_save_info(p: CowPasso) -> Variant:
	var d := CowSalvar.ler(p.sim.projeto, p.t("espaço"))
	if d.is_empty():
		return {"existe": false, "descrição": "", "quando": "", "dia": 0.0, "hora": 0.0}
	return {"existe": true, "descrição": str(d.get("descricao", "")), "quando": str(d.get("quando", "")).replace("T", " "), "dia": float(d.get("dia", 1)), "hora": float(d.get("hora", 0))}


func f_anotar(p: CowPasso) -> String:
	p.sim.historico.append({"tempo": p.sim.tempo, "dia": float(p.sim.dia()), "hora": float(p.sim.hora()), "texto": p.t("texto"), "dados": p.v("dados")})
	if p.sim.historico.size() > 5000:  # o histórico não cresce sem fim
		p.sim.historico = p.sim.historico.slice(p.sim.historico.size() - 5000)
	return "então"


func f_historico(p: CowPasso) -> Variant:
	var tem := p.t("tem")
	var l: Array = p.sim.historico if tem == "" else p.sim.historico.filter(func(x: Dictionary) -> bool: return str(x["texto"]).containsn(tem))
	var n := maxi(int(p.n("quantos")), 0)
	l = l.slice(maxi(l.size() - n, 0))
	return {"lista": l.map(func(x: Dictionary) -> Dictionary: return x.duplicate()), "frases": l.map(func(x: Dictionary) -> String: return "Dia %d, %02d h: %s" % [int(x["dia"]), int(x["hora"]), x["texto"]])}


func f_decidir(p: CowPasso) -> String:
	var e := p.e("entidade")
	var m := p.sim.mente_do(e) if e else {}
	if m.is_empty():
		p.sai("comportamento", str(e.props.get("estado", "")) if e else "")
		return "então"
	p.sai("comportamento", CowIA.decidir(p.sim, e, m))
	return "então"


func f_ligar_mente(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e:
		CowIA.dados(e)["ligada"] = p.b("ligada")
	return "então"


func f_esquecer(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e and not e.ia.is_empty():
		(e.ia["mem"] as Dictionary).erase(p.t("assunto"))
	return "então"


func f_reforcar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e:
		var apr: Dictionary = CowIA.dados(e)["apr"]
		var k := p.t("comportamento")
		apr[k] = clampf(float(apr.get(k, 0.0)) + p.n("quanto"), -1.0, 5.0)
	return "então"


func f_comportamento(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	if e == null:
		return {"comportamento": "", "nota": 0.0}
	var est := str(e.props.get("estado", ""))
	return {"comportamento": est, "nota": float(e.ia.get("pts", {}).get(est, 0.0))}


func f_lembranca(p: CowPasso) -> Variant:
	var l := CowIA.lembranca(p.sim, p.e("entidade"), p.t("assunto"))
	if l.is_empty():
		return {"tem": false, "valor": null, "há": 0.0, "certeza": 0.0, "quem contou": null, "importância": 0.0}
	var f := int(l.get("fonte", -1))
	return {"tem": true, "valor": l["valor"], "há": p.sim.tempo - float(l["quando"]), "certeza": float(l.get("cert", 1.0)),
		"quem contou": p.sim.achar(f) if f >= 0 else null, "importância": float(l.get("imp", 1.0))}


func f_ordem(p: CowPasso) -> Variant:
	var o := CowIA.ordem_de(p.sim, p.e("entidade"))
	if o.is_empty():
		return {"ordem": "", "alvo": null, "grupo": "", "há": 0.0}
	return {"ordem": str(o["ordem"]), "alvo": o.get("alvo"), "grupo": str(o["grupo"]), "há": p.sim.tempo - float(o["quando"])}


func f_plano(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	var gp: Dictionary = e.ia.get("gp", {}) if e and not e.ia.is_empty() else {}
	if gp.is_empty():
		return {"objetivo": "", "ações": [], "agora": ""}
	var acoes: Array = (p.sim.mente_do(e).get("plano", {}) as Dictionary).get("acoes", [])
	var nomes: Array = (gp.get("passos", []) as Array).map(func(i: int) -> String: return str(acoes[i].get("nome", "")) if i < acoes.size() else "")
	var i := int(gp.get("i", 0))
	return {"objetivo": str(gp.get("objetivo", "")), "ações": nomes, "agora": str(nomes[i]) if i < nomes.size() else ""}


func f_preferido(p: CowPasso) -> Variant:
	var e := p.e("entidade")
	var o := CowIA.preferido(p.sim, e, p.t("tipo"), p.b("mais"))
	return {"entidade": o, "valor": CowIA.relacao(e, o, p.t("tipo")) if o else 0.0}


func f_fugir(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null or not (e.props.get("posicao") is Vector3):
		return "longe"
	var pos: Vector3 = e.props["posicao"]
	var de: Variant = p.v("de")
	var origem: Vector3 = (de as CowEntidade).props.get("posicao", pos) if de is CowEntidade else (de if de is Vector3 else pos)
	var fora := Vector3(pos.x - origem.x, 0, pos.z - origem.z)
	if fora.length() >= p.n("distância"):
		return "longe"
	if fora.length() < 0.01:
		fora = Vector3(p.sim.rng.randf() - 0.5, 0, p.sim.rng.randf() - 0.5)
	var dir := fora.normalized()
	var novo := p.sim.mover_sem_atravessar(e, pos, pos + dir * p.n("passo"))
	if novo.is_equal_approx(pos):  # encurralado na parede: tenta de lado
		for ang: float in [PI * 0.5, -PI * 0.5]:
			novo = p.sim.mover_sem_atravessar(e, pos, pos + dir.rotated(Vector3.UP, ang) * p.n("passo"))
			if not novo.is_equal_approx(pos):
				break
	p.sim.mudar(e, "posicao", novo)
	var andou := novo - pos
	if andou.length() > 0.001:
		p.sim.mudar(e, "giro", rad_to_deg(atan2(andou.x, andou.z)))
	return "fugindo"


func f_caminhar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return "sem caminho"
	return passo_ate(p.sim, e, p.p("destino"), p.n("passo"))


## Um passo até o destino, achando caminho em volta de paredes ("andando", "chegou" ou "sem caminho").
static func passo_ate(sim: CowSim, e: CowEntidade, destino: Vector3, passo: float) -> String:
	var alvo := destino
	var pos: Vector3 = e.props.get("posicao", Vector3.ZERO)
	var quer := alvo  # com a altura: em cima do piso ou embaixo dele são lugares diferentes
	alvo.y = pos.y
	if pos.distance_to(alvo) <= passo and (sim._volumes.is_empty() or absf(pos.y - sim.apoio(quer.x, quer.z, quer.y, e)) <= 0.6):
		sim.mudar(e, "posicao", alvo)
		if e.has_meta("_caminho"):
			e.remove_meta("_caminho")
		return "chegou"
	var m: Dictionary = e.get_meta("_caminho", {})
	if m.is_empty() or (m["alvo"] as Vector3).distance_to(quer) > 1.0:
		m = {"alvo": quer, "pts": sim.caminho(e, pos, quer if not sim._volumes.is_empty() else alvo), "i": 0}
		e.set_meta("_caminho", m)
	var pts: Array = m["pts"]
	if pts.is_empty():
		return "sem caminho"
	var i: int = m["i"]
	var prox: Vector3 = pts[mini(i, pts.size() - 1)]
	prox.y = pos.y
	var d := prox - pos
	if d.length() <= passo:
		m["i"] = i + 1
		sim.mudar(e, "posicao", sim.mover_sem_atravessar(e, pos, prox))
		return "andando"
	var novo := sim.mover_sem_atravessar(e, pos, pos + d.normalized() * passo)
	if novo.is_equal_approx(pos):
		e.remove_meta("_caminho")  # travou: acha outro caminho na próxima vez
	sim.mudar(e, "posicao", novo)
	sim.mudar(e, "giro", rad_to_deg(atan2(d.x, d.z)))
	return "andando"


func f_zoom(p: CowPasso) -> String:
	var z := float(p.sim.camera.get("zoom", 16.0))
	var x := maxf(p.n("valor"), 0.01)
	match p.t("modo"):
		"aproximar":
			z /= x
		"afastar":
			z *= x
		_:
			z = x
	var l: Dictionary = p.sim.projeto.letras
	p.sim.camera["zoom"] = clampf(z, float(l.get("perto", 4.0)), maxf(float(l.get("longe", 90.0)), float(l.get("perto", 4.0))))
	return "então"


func f_se(p: CowPasso) -> String:
	return "sim" if p.b("condição") else "não"


func f_escolher(p: CowPasso) -> String:
	var x := p.t("valor")
	for c in str(p.escrito("casos", "")).split("|", false):
		if c.strip_edges() == x:
			return c.strip_edges()
	return "outro"


func f_repetir(p: CowPasso) -> String:
	var n := mini(int(p.n("vezes")), 100000)
	for i in n:
		p.sai("volta", float(i + 1))
		p.seguir("cada vez")
		if p.q.interromper or p.sim.abortado:
			break
	p.q.interromper = false
	return "fim"


func f_para_cada(p: CowPasso) -> String:
	var l := p.l("lista").duplicate()
	for i in l.size():
		p.sai("item", l[i])
		p.sai("posição", float(i + 1))
		p.seguir("cada item")
		if p.q.interromper or p.sim.abortado:
			break
	p.q.interromper = false
	return "fim"


func f_enquanto(p: CowPasso) -> String:
	var i := 0
	while p.b("condição") and not p.sim.abortado:
		i += 1
		if i > 10000:
			p.avisar("\"Enquanto\" deu 10.000 voltas e foi parado. A condição nunca ficou \"não\"?")
			break
		p.sai("volta", float(i))
		p.seguir("cada vez")
		if p.q.interromper:
			break
	p.q.interromper = false
	return "fim"


func f_esperar(p: CowPasso) -> String:
	p.sim.continuar_depois(p.q, p.no_id, "depois", maxf(p.n("segundos"), 0.0))
	return ""


func f_sequencia(p: CowPasso) -> String:
	p.seguir("primeiro")
	p.seguir("segundo")
	return "terceiro"


func f_apagar(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e:
		e.props.erase(p.t("propriedade"))
	return "então"


func f_uma_vez(p: CowPasso) -> String:
	var k := p.q.grafo.id + "|" + p.no_id
	if p.q.eu.feitos.has(k):
		return ""
	p.q.eu.feitos[k] = true
	return "então"


func f_somar_prop(p: CowPasso) -> String:
	var e := p.e("entidade")
	var nome := p.t("propriedade")
	var novo := 0.0
	if e:
		novo = CowTipos.para("num", p.sim.ler(e, nome)) + p.n("quanto")
		p.sim.mudar(e, nome, novo)
		novo = CowTipos.para("num", e.props.get(nome, novo))
	p.sai("novo", novo)
	return "então"


func f_criar(p: CowPasso) -> String:
	var props: Dictionary = CowTipos.para("tabela", p.v("propriedades")).duplicate()
	if p.ligada("posição") or p.escrito("posição", null) != null:
		props["posicao"] = p.p("posição")
	var e := p.sim.criar(p.t("modelo"), props, p.t("nome"))
	p.sai("nova", e)
	return "então"


func f_filtrar(p: CowPasso) -> Variant:
	var nome := p.t("propriedade")
	var op := p.t("comparação")
	var alvo: Variant = p.v("valor")
	var r := []
	for x in p.l("lista"):
		if x is CowEntidade and x.viva and comparar(p.sim.ler(x, nome), op, alvo):
			r.append(x)
	return r


func _extremo(p: CowPasso, maior: bool) -> Variant:
	var nome := p.t("propriedade")
	var melhor: CowEntidade = null
	var mv := 0.0
	for x in p.l("lista"):
		if x is CowEntidade and x.viva:
			var v: float = CowTipos.para("num", p.sim.ler(x, nome))
			if melhor == null or (v > mv if maior else v < mv):
				melhor = x
				mv = v
	return melhor


func f_interagir(p: CowPasso) -> String:
	var alvo: Variant = p.v("alvo")
	if alvo is CowEntidade and alvo.viva:
		p.sim.interagir(p.e("quem"), alvo)
	return "então"


func f_emitir(p: CowPasso) -> String:
	var para: Variant = p.v("para")
	if para is String and para == "":
		para = null
	p.sim.emitir(p.t("evento"), p.v("valor"), CowTipos.para("tabela", p.v("dados")), para, p.n("atraso"), p.q.eu)
	return "então"


func f_arredondar(p: CowPasso) -> Variant:
	match p.t("modo"):
		"para baixo":
			return floorf(p.n("valor"))
		"para cima":
			return ceilf(p.n("valor"))
	return roundf(p.n("valor"))


func f_aleatorio(p: CowPasso) -> Variant:
	var a := p.n("de")
	var b := p.n("até")
	if p.b("inteiro"):
		return float(p.sim.rng.randi_range(int(minf(a, b)), int(maxf(a, b))))
	return p.sim.rng.randf_range(minf(a, b), maxf(a, b))


func f_formula(p: CowPasso) -> Variant:
	var txt: String = str(p.escrito("fórmula", "a + b"))
	# cada linha (thread) tem a sua: uma Expression não pode calcular em duas ao mesmo tempo
	var chave := txt if OS.get_thread_caller_id() == OS.get_main_thread_id() else "%d|%s" % [OS.get_thread_caller_id(), txt]
	_trava.lock()
	var ex: Expression = _formulas.get(chave)
	_trava.unlock()
	if ex == null:
		ex = Expression.new()
		if ex.parse(txt, ["a", "b", "c", "d"]) != OK:
			p.avisar("A fórmula \"%s\" tem um erro: %s" % [txt, ex.get_error_text()])
			return 0.0
		_trava.lock()
		_formulas[chave] = ex
		_trava.unlock()
	var r: Variant = ex.execute([p.n("a"), p.n("b"), p.n("c"), p.n("d")], null, false)
	if ex.has_execute_failed():
		p.avisar("A fórmula \"%s\" não conseguiu calcular." % txt)
		return 0.0
	return CowTipos.para("num", r)


func f_vazio(p: CowPasso) -> Variant:
	var x: Variant = p.v("valor")
	if x == null:
		return true
	if x is String or x is Array or x is Dictionary:
		return x.is_empty()
	if x is CowEntidade:
		return not x.viva
	return false


func f_juntar(p: CowPasso) -> Variant:
	var s := ""
	for k in ["a", "b", "c", "d"]:
		var x: Variant = p.v(k)
		if x != null:
			s += x if x is String else CowTipos.texto(x)
	return s


func f_lista(p: CowPasso) -> Variant:
	var r := []
	for k in ["a", "b", "c", "d"]:
		var x: Variant = p.v(k)
		if x != null and not (x is String and x == ""):
			r.append(x)
	return r


func f_item(p: CowPasso) -> Variant:
	var l := p.l("lista")
	var i := int(p.n("posição"))
	if l.is_empty() or i == 0:
		return null
	i = i - 1 if i > 0 else l.size() + i
	return l[i] if i >= 0 and i < l.size() else null


func f_embaralhar(p: CowPasso) -> Variant:
	var l := p.l("lista").duplicate()
	for i in range(l.size() - 1, 0, -1):
		var j := p.sim.rng.randi_range(0, i)
		var t: Variant = l[i]
		l[i] = l[j]
		l[j] = t
	return l


func f_sem_repetir(p: CowPasso) -> Variant:
	var r := []
	for x in p.l("lista"):
		if not r.has(x):
			r.append(x)
	return r


func f_ordenar(p: CowPasso) -> Variant:
	var l := p.l("lista").duplicate()
	var nome := p.t("propriedade")
	var desc := p.b("do maior para o menor")
	var sim := p.sim
	var chave := func(x: Variant) -> float:
		if x is CowEntidade:
			return CowTipos.para("num", sim.ler(x, nome))
		return CowTipos.para("num", x)
	l.sort_custom(func(a: Variant, b: Variant) -> bool: return chave.call(a) > chave.call(b) if desc else chave.call(a) < chave.call(b))
	return l


func f_soma(p: CowPasso) -> Variant:
	var s := 0.0
	var l := p.l("lista")
	for x in l:
		s += CowTipos.para("num", x)
	return {"soma": s, "média": s / l.size() if not l.is_empty() else 0.0}


func f_tabela(p: CowPasso) -> Variant:
	var r := {}
	for i in [1, 2, 3]:
		var k := p.t("nome %d" % i)
		if k != "":
			r[k] = p.v("valor %d" % i)
	return r


func _centro(p: CowPasso) -> Vector3:
	return p.p("centro") if p.v("centro") != null else (p.q.eu.props.get("posicao", Vector3.ZERO) as Vector3)


func f_mais_perto(p: CowPasso) -> Variant:
	var c := _centro(p)
	var quem: Variant = p.v("centro")
	var lista: Array = p.sim.perto(c, p.n("raio"), p.t("modelo"), quem if quem is CowEntidade else p.q.eu)
	var melhor: CowEntidade = null
	var md := INF
	for x: CowEntidade in lista:
		var d: float = c.distance_to(x.props.get("posicao", Vector3.ZERO))
		if d < md:
			md = d
			melhor = x
	return {"entidade": melhor, "metros": md if melhor else 0.0}


func f_mover(p: CowPasso) -> String:
	var e := p.e("entidade")
	var d := p.p("direção")
	if e and d.length() > 0.0001:
		var pos: Vector3 = e.props.get("posicao", Vector3.ZERO)
		p.sim.mudar(e, "posicao", p.sim.mover_sem_atravessar(e, pos, pos + d.normalized() * p.n("distância")))
		p.sim.mudar(e, "giro", rad_to_deg(atan2(d.x, d.z)))
	return "então"


func f_direcao_teclado(p: CowPasso) -> Variant:
	var ctl: Dictionary = p.sim.projeto.controles
	var v := CowControles.andar_teclas(ctl, p.sim.teclas)
	var st: Vector2 = p.sim.eixos.get("andar", Vector2.ZERO)
	if st.length() > v.length():
		v = st
	if v.length() < 0.001:
		return {"direção": Vector3.ZERO, "andando": false, "força": 0.0}
	# a tela olha na direção do giro: "para cima" na tela é para longe da câmera
	return {"direção": CowControles.para_o_mundo(v, float(p.sim.camera.get("giro", 45.0))).normalized(), "andando": true, "força": minf(v.length(), 1.0)}


func f_ir_para(p: CowPasso) -> String:
	var e := p.e("entidade")
	if e == null:
		return ""
	var pos: Vector3 = e.props.get("posicao", Vector3.ZERO)
	var alvo := p.p("destino")
	alvo.y = pos.y
	var falta := pos.distance_to(alvo)
	var passo := p.n("passo")
	if falta <= passo:
		p.sim.mudar(e, "posicao", alvo)
		return "chegou"
	var dir := (alvo - pos).normalized()
	p.sim.mudar(e, "posicao", p.sim.mover_sem_atravessar(e, pos, pos + dir * passo))
	p.sim.mudar(e, "giro", rad_to_deg(atan2(dir.x, dir.z)))
	return "andando"


## O material de "Mudar o jeito de um material": pelo nome, ou os dois chãos.
static func _id_material_jeito(nome: String) -> int:
	var n := Catalogo.simples(nome)
	if n == "chao de terra":
		return 61
	if n == "chao de grama":
		return 62
	return Catalogo.id_de(nome)
