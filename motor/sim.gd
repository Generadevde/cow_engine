class_name CowSim
extends RefCounted
## O motor da lógica: guarda as entidades, entrega os eventos e roda as regras.
## Funciona igual no Cow Studio (para testar) e no jogo exportado.

const LIMITE_PASSOS := 200000  ## caixinhas por acontecimento antes de parar (protege de repetição sem fim)
var limite_passos := LIMITE_PASSOS  ## a geração de mundos usa um limite maior
const LIMITE_GERACOES := 64  ## eventos que disparam eventos que disparam eventos...
const LIMITE_PROFUNDIDADE := 64  ## caixinhas personalizadas uma dentro da outra
const CEL := 4.0  ## tamanho da casa do índice de espaço, em metros
const LIMITE_ENTIDADES := 100000  ## proteção contra criar entidades sem parar

signal registrou(texto: String)
signal avisou(aviso: Dictionary)

var projeto: CowProjeto
var tempo := 0.0
var relogio := 0.0  ## segundos que o relógio do dia está na frente do tempo (dormir, "Ir até a hora"): hora, dia e estação contam com ele
var entidades := {}  ## id -> CowEntidade
var mundo: CowEntidade
var rng := RandomNumberGenerator.new()
var registro: Array = []  ## mensagens de "Mostrar no registro"
var avisos: Array = []  ## problemas: {"tempo", "texto", "grafo", "no", "entidade"}
var abortado := false

## O que o jogador está apertando (o jogo preenche a cada quadro) e o que a câmera faz.
var teclas := {}  ## nome da tecla em maiúsculas -> true (e as ações que elas acionam)
var historico_teclas: Array = []  ## [[nome em maiúsculas, tempo]] das últimas teclas e ações apertadas (combos)
var eixos := {"andar": Vector2.ZERO, "mirar": Vector2.ZERO}  ## os analógicos do controle (-1 a 1)
var mouse := {"mundo": null, "esquerdo": false, "direito": false}  ## onde o mouse aponta no chão
var vibrar := {}  ## pedido para o controle tremer: {"fraca", "forte", "segundos"}
## Pedidos de distorção da tela para a vista: {"tipo", "ponto", "entidade", "raio", "forca", "segundos"} ou {"parar": entidade}
var distorcoes: Array = []
var materiais_jeito: Array = []  ## pedidos de "Mudar o jeito de um material": [id, campo, valor] (a vista aplica)
var _mapa_ctl: Variant = null
var camera := {"seguir": null, "zoom": 14.0, "giro": 45.0}
## Pedidos para a tela (efeitos para mostrar uma vez). Quem desenha lê e esvazia.
var visuais: Array = []
## Pedidos de som ({"som", "entidade" ou "ponto", "volume", "tom"} ou {"parar", "entidade"}) e a música
## tocando ({"id", "desde", "trans"}). Quem toca lê e esvazia os pedidos.
var sons: Array = []
var musica := {}
## Quem mudou desde que quem desenha olhou (id -> true): só essas são redesenhadas.
var mudados := {}
var mundo_id := ""  ## o mundo em que o jogo começou (o save guarda)
var historico: Array = []  ## "Anotar no histórico": {"tempo", "dia", "hora", "texto", "dados"}
var contagens := {}  ## "Contar": nome -> número
var pedido_carregar := ""
var missoes := {}  ## estado das missões no jogo: id -> {"estado", "inicio", "base", "feitos", "eventos", "ordem"} (veja CowMissao)
var _ordem_missao := 0
var _t_missoes := 0.0
var conversas_feitas: Array = []  ## [id da conversa, tempo] de cada conversa que terminou  ## "Carregar jogo" pede; carrega no começo do próximo quadro
## A cena tocando (veja CowCena), a legenda na tela e a transição (escurecer, clarear).
var cena := {}
var legenda := {}  ## {"texto", "ate"}
var transicao := {}  ## {"tipo", "cor", "de", "dur"}
var _aparencias := {}
## O chão do mundo (para as caixinhas de Terreno). Quem desenha olha terreno_versao para saber se mudou.
var terreno: CowTerreno
var terreno_versao := 0
## Mundo aberto (maior que a memória): as regiões em volta do jogador; null num mundo comum.
var aberto: CowMundoAberto = null
## Os mundos por onde o jogo já passou e que ficaram para trás (casas, masmorras, outras dimensões):
## mundo -> {"entidades": [como no save], "terreno": chão ou null, "aberto": {"centro"} ou null}.
var mundos_guardados := {}
## Pedido de "Ir para o mundo" (feito no começo do próximo passo): {"mundo", "viajantes", "chegada", "ponto"}.
var pedido_mundo := {}
var _t_povoar := 0.0
## As regiões do mundo (veja CowRegiao) e em quais cada entidade está.
var regioes: Array = []
var _dentro := {}  ## id -> {nome: true}
var _entrou_em := {}  ## id -> {nome: tempo em que entrou}
var caminhos: Array = []  ## os caminhos do mundo (CowCaminho)
var ligacoes: Array = []  ## as ligações físicas (CowLigacoes)
var filas := {}  ## nome -> fila de turnos (CowTurnos)
var pausados := {}  ## id -> true: parados (sem "A cada", "A cada quadro", mente, física, caminho)
var jogo_pausado := false  ## "Pausar o jogo": o tempo não anda (menu de pausa, inventário); as telas continuam
var velocidade_jogo := 1.0  ## "Velocidade do jogo": 0,3 = câmera lenta; 2 = rápido
var pedido := ""  ## "sair" ou "recomecar": quem roda o jogo (Studio ou o jogo exportado) atende e limpa
var _prox_ligacao := 1
var _em_caminho := {}  ## id -> o estado de quem anda num caminho
var origem_def := {}  ## id -> a posição em "Quem existe no começo" do mundo (para testar só uma parte)
var _prox_na_regiao := 0.0
## Gerando o mundo (editor): as coisas criadas não rodam as regras delas. "progresso" (0 a 1) é
## posto pelas caixinhas que passam pelo mundo todo; "cancelar" (posto por quem espera) para tudo.
var gerando := false
## Mundo com fim: ninguém passa desta área (x e z, em metros); vazia = sem parede.
var limites := Rect2()
## A parte do mundo sendo gerada agora (vazio = tudo): "Para cada casa do chão" só passa por ela.
var area_gerando := Rect2()
var progresso := 0.0
var cancelar := false
## Interface: telas abertas (id -> true), avisos na tela, balões de fala e a conversa em andamento.
var telas_abertas := {}
## Camadas de interface mudadas pelas regras: nome simples -> {"de", "para", "desde", "segundos"}.
var camadas_ui := {}
## Luz e ar (cor da luz, névoa, efeito no ar): o do bioma onde a câmera está, ou o pedido pelas regras
## ("Luz e ar"). "ar" é o de agora (a vista usa); "ar_regra" fica salvo (vazio = o do bioma).
var ar := {}
var vento_regra := {}
var cor_regra := {}
var letras_regra := {}  ## mudanças na grade das letras pedidas pela caixinha "Grade das letras" (a vista aplica e esvazia)  ## a cor da cena pedida pela caixinha "Cor da cena" (vazio = a do lugar)  ## o vento pedido pela caixinha "Vento" ({"vento", "vento_dir", "segundos"}; vazio = o do lugar)
var ar_regra := {}
var _ar_de := {}
var _ar_para := {}
var _ar_t := 1.0
var _ar_dur := 3.0
var _t_ar := 0.0
var _ar_bioma := {}
var ar_volta := -1.0  ## "Voltar à luz do bioma": em quantos segundos
## O clima de agora (CowClima): o id ("" = limpo), até quando, e se foi uma regra que mandou.
var clima := ""
var clima_ate := 0.0
var clima_regra := false
var _t_clima := 0.0
var _clima_visto := ""
## Parâmetros de componentes mudados pelas regras: "tela/elemento" -> {parâmetro: valor}.
var ui_valores := {}
## "Deslocar elemento": "tela/elemento" -> [x, y, de_x, de_y, começo, segundos] (pixels da tela de 1920).
var ui_desloc := {}
var avisos_tela: Array = []  ## {"texto", "ate"}
var baloes: Array = []  ## {"ent", "texto", "ate"}
var numeros: Array = []  ## números que sobem e somem (dano, cura, ouro): {"ponto", "texto", "cor", "desde", "ate", "tam"}
var conversa := {}  ## {"id", "fala", "npc", "jogador"} ou vazio
var conversa_acabou := -1.0  ## quando a última conversa acabou (para a cena continuar do instante certo)
var conversas_npc: Array = []  ## conversas entre NPCs em balões (CowConversa.comecar_entre)
## "Prévia de construção": a peça fantasma que o jogador vai pôr {"modelo", "ponto", "giro", "pode"} (ou vazio).
var previa_construcao := {}
## Coisas que se movem sozinhas (propriedade "velocidade"): projéteis, empurrões, quedas.
var _moveis := {}
## Com depurar ligado, as regras deixam marcas para ver (áreas, trajetórias, números que mudam).
var depurar := false
var marcas: Array = []  ## {"tipo": "area"|"rastro"|"numero", ..., "ate": tempo}  ## modelo -> aparência (para colisão com construções)

## Animação: quem tem animação tocando (para tirar as que acabaram e aplicar faixas de propriedades)
## e quem tem movimentos automáticos no modelo (andar quando anda, parado quando para...).
var _animados := {}
var _mentes := {}  ## id -> entidade com mente (veja CowIA)
var _ia_mov := {}  ## id -> entidade numa ação da mente que anda sozinha (CowDecisao.passo_mover)
var ordens := {}  ## grupo -> {"ordem", "alvo", "de", "quando"}: a ordem do grupo (CowIA.dar_ordem)
var lideres := {}  ## grupo -> id de quem manda nele
var _ia_vez := 0  ## quem anda neste quadro, quando muitos andam (CowDecisao.passo_mover)
var ia_por_quadro := 0  ## no máximo tantas mentes decidem por quadro (0 = sem limite); as outras esperam o próximo
var _mente_cache := {}  ## modelo -> mente
var grupos := {}  ## nome do grupo -> {id: entidade}
var _auto := {}
var _movs_cache := {}
## Simulação por distância: modelos que rodam mais devagar (ou param) longe do jogador.
var _longe_cache := {}
var _tem_longe := false
var _pulos := {}  ## "entidade:grafo:caixinha" -> [vezes puladas, tempo da última vez que rodou]

## Para o laboratório
var rastrear := false
var acompanhar := false  ## o painel de teste quer ver os eventos
var eventos_vistos: Array = []  ## [tempo, nome, para quem] (os últimos 300)
var rastro: Array = []  ## [{"grafo", "no", "ent", "lidos", "saidas"}]
var estat := {"regras": {}}  ## regras: grafo_id -> {"vezes", "us"}

var _proximo_id := 1
var _por_modelo := {}  ## modelo -> {id: ent}
var _globais := {}  ## chave -> [[ent, grafo, no], ...]
var _fila: Array = []  ## [chave, saidas, alvo, geracao]
var _baldes := {}  ## milissegundo -> [[tempo, tipo, a, b, c, d], ...] (o que acontece naquele instante)
var _chaves: Array[int] = []  ## os milissegundos com algo marcado, em monte (o menor no topo)
var _geracao := 0
var _passos := 0
var _espaco := {}  ## Vector3i -> {id: ent}
var _solidos := {}  ## id -> [entidade, casa]: paredes, portas, coisas "solido" (veja _ver_solido)
var _esp_solidos := {}  ## Vector3i -> {id: ent}: o índice de espaço só dos sólidos (bater e ver ficam rápidos)
var _volumes := {}  ## id -> ent: pisos, escadas e peças com "forma sólida" (dá para subir e entrar; CowVolume)
var _volumes_grandes := {}  ## os volumes maiores que a grade de sólidos (ilhas, cavernas grandes)
var _desc_cache := {}
var _pool: Array[CowPasso] = []
const _NADA := {}
var _esquemas := {}  ## modelo -> {nome da propriedade: descrição}
var n_eventos := 0
var n_caixinhas := 0
var _dia_visto := -1
var _hora_vista := -1
var _estacao_vista := ""


func _init(p: CowProjeto, semente := 1) -> void:
	projeto = p
	for m: Dictionary in p.modelos.values():
		var l: Variant = m.get("longe")
		if l is Dictionary and str(l.get("modo", "igual")) != "igual":
			_tem_longe = true
	rng.seed = semente
	tempo = float(p.calendario.get("hora_inicial", 0.0)) * float(p.calendario["segundos_por_hora"])
	mundo = _nova_entidade(CowProjeto.MUNDO, {}, "Mundo")


## Põe no mundo as entidades da cena inicial e dispara "Ao nascer" em todas.
func iniciar(mundo_id := "") -> void:
	if mundo_id == "":
		mundo_id = projeto.mundo_inicial
	self.mundo_id = mundo_id
	var w: Dictionary = projeto.mundos.get(mundo_id, {})
	if w.has("terreno"):
		terreno = CowTerreno.de_json(w["terreno"])
	regioes = w.get("regioes", [])
	caminhos = w.get("caminhos", [])
	var aberto_ligado := CowMundoAberto.ligado(w)
	if aberto_ligado:
		aberto = CowMundoAberto.new(self, mundo_id)
		aberto.iniciar()
	var idx_def := -1
	for d: Dictionary in w.get("entidades", []):
		idx_def += 1
		if aberto_ligado and d.get("props", {}).get("posicao") is Vector3:
			continue  # no mundo aberto, o que tem lugar vem com a região dele
		for i in int(d.get("quantidade", 1)):
			var mid := projeto.resolver_modelo(str(d.get("modelo", "")))
			if mid == "" or mid == CowProjeto.MUNDO:
				avisar("No começo do jogo há uma entidade do modelo \"%s\", que não existe mais. Tire ela de \"Quem existe no começo\" ou crie o modelo." % d.get("modelo", ""))
				continue
			var nova := _nova_entidade(mid, d.get("props", {}).duplicate(true), str(d.get("nome", "")))
			if nova:
				origem_def[nova.id] = idx_def
	_ligacoes_do_mundo(w)
	_fila.append(["_nascer", {}, mundo, 0])
	for id in entidades.keys():
		_fila.append(["_nascer", {}, entidades[id], 0])
	for k: String in projeto.telas:
		if bool(projeto.telas[k].get("comeca_aberta", true)):
			telas_abertas[k] = true
	_calendario(true)
	_despachar()


# --- entidades ---------------------------------------------------------------------

func _nova_entidade(modelo: String, props: Dictionary, nome := "", id_fixo := -1) -> CowEntidade:
	var e := CowEntidade.new()
	if id_fixo >= 0:  # carregando um save: a entidade volta com o número que tinha
		e.id = id_fixo
	else:
		e.id = 0 if modelo == CowProjeto.MUNDO else _proximo_id
		if modelo != CowProjeto.MUNDO:
			_proximo_id += 1
	e.modelo = modelo
	e.nome = nome
	for pr: Dictionary in projeto.propriedades_de(modelo):
		var v: Variant = pr.get("inicial", CowTipos.padrao(pr.get("tipo", "num"), pr.get("opcoes", [])))
		e.props[pr["nome"]] = CowTipos.para(pr.get("tipo", "qualquer"), v) if v != null else null
		if v is Array or v is Dictionary:
			e.props[pr["nome"]] = v.duplicate(true)
	if e.id != 0:
		var mt := mente_do_modelo(modelo)
		if not mt.is_empty():
			CowIA.nascer(self, e, mt, props)
			_mentes[e.id] = e
	for k in props:
		e.props[k] = props[k]
	if e.id != 0:
		entidades[e.id] = e
		mudados[e.id] = true
	if not _por_modelo.has(modelo):
		_por_modelo[modelo] = {}
	_por_modelo[modelo][e.id] = e
	_ligar_ouvintes(e)
	if e.id != 0 and not movimentos(modelo).is_empty():
		_auto[e.id] = e
	if e.props.get("velocidade") is Vector3 and (e.props["velocidade"] as Vector3).length() > 0.0001:
		_moveis[e.id] = e
	if e.props.get("posicao") is Vector3:
		_espaco_por(e)
		if not regioes.is_empty():
			var d := {}
			for nm: String in CowRegiao.em(regioes, Vector2(e.props["posicao"].x, e.props["posicao"].z), e.props["posicao"].y):
				d[Catalogo.simples(nm)] = true
			_dentro[e.id] = d
			var dd := {}
			for nm2: String in d:
				dd[nm2] = tempo
			_entrou_em[e.id] = dd
	if e.id != 0:
		_ver_solido(e)
	return e


func criar(modelo: String, props := {}, nome := "") -> CowEntidade:
	var id := projeto.resolver_modelo(modelo)
	if id == "" or id == CowProjeto.MUNDO:
		avisar("Não existe modelo de entidade chamado \"%s\". Confira o nome ou crie o modelo com \"+ Modelo\"." % modelo)
		return null
	modelo = id
	if entidades.size() >= LIMITE_ENTIDADES:
		avisar("Já existem %d entidades: não criei mais para o jogo não travar. Alguma regra está criando entidades sem parar?" % LIMITE_ENTIDADES)
		return null
	var e := _nova_entidade(modelo, props, nome)
	_fila.append(["_nascer", {}, e, _geracao + 1])
	return e


func copiar(e: CowEntidade) -> CowEntidade:
	if e == null or e == mundo:
		return null
	var props := {}
	for k in e.props:
		var v: Variant = e.props[k]
		props[k] = v.duplicate(true) if (v is Array or v is Dictionary) else v
	return criar(e.modelo, props, e.nome)


## Mundo aberto: a entidade vai dormir no disco com a região dela. Sai de tudo sem "Ao ser destruída".
## Quem apontava para ela continua com um objeto vazio (viva = não) até ela acordar.
func adormecer(e: CowEntidade) -> void:
	adormecer_lista([e])


## Várias de uma vez (uma região inteira): os ouvintes globais são limpos uma vez só, não um por um.
func adormecer_lista(lista: Array) -> void:
	var ids := {}
	var chaves := {}
	for e: CowEntidade in lista:
		if e == null or not e.viva or e == mundo:
			continue
		ids[e.id] = true
		for k in e.ouvintes:
			chaves[k] = true
		_adormecer_uma(e)
	for k in chaves:
		if _globais.has(k):
			_globais[k] = _globais[k].filter(func(o: Array) -> bool: return not ids.has((o[0] as CowEntidade).id) or o[0] == mundo)


func _adormecer_uma(e: CowEntidade) -> void:
	e.viva = false
	entidades.erase(e.id)
	mudados[e.id] = true
	_animados.erase(e.id)
	_auto.erase(e.id)
	_mentes.erase(e.id)
	_ia_mov.erase(e.id)
	_moveis.erase(e.id)
	_dentro.erase(e.id)
	_entrou_em.erase(e.id)
	_em_caminho.erase(e.id)
	if _solidos.has(e.id):
		_ver_solido(e)
	if not e.ia.is_empty():
		for g: String in (e.ia["grupos"] as Dictionary).keys():
			CowIA.sair_grupo(self, e, g)
	if _por_modelo.has(e.modelo):
		_por_modelo[e.modelo].erase(e.id)
	_espaco_tirar(e)
	e.props = {}
	e.ia = {}
	e.ouvintes = {}
	e.anim = {}


# --- viajar entre mundos ------------------------------------------------------------

## O id de um mundo pelo id ou pelo nome ("" se não existe).
func achar_mundo(texto: String) -> String:
	if projeto.mundos.has(texto):
		return texto
	for k: String in projeto.mundos:
		if Catalogo.simples(str(projeto.mundos[k].get("nome", ""))) == Catalogo.simples(texto):
			return k
	return ""


## Vai para outro mundo (uma casa por dentro, uma masmorra, outra dimensão). O mundo de agora fica
## guardado como está (volta igual) e quem viaja chega em "chegada" (o nome de uma entidade lá) ou em
## "ponto". Coisas sem lugar (itens num inventário, o Mundo) vão junto sempre.
func ir_para_mundo(texto: String, viajantes: Array, chegada := "", ponto: Variant = null) -> bool:
	var mid := achar_mundo(texto)
	if mid == "":
		avisar("Ir para o mundo: não achei o mundo \"%s\" (veja o espaço Mundo)." % texto)
		return false
	var vai := {}
	for v: Variant in viajantes:
		if v is CowEntidade and (v as CowEntidade).viva:
			vai[(v as CowEntidade).id] = v
	var de := mundo_id
	if mid != de:
		# 1. o mundo de agora fica guardado
		var guardado := {"entidades": [], "terreno": null, "aberto": null}
		if aberto != null:
			aberto.dormir_tudo(vai)
			guardado["aberto"] = aberto.para_save()
		var ficam: Array = []
		for e: CowEntidade in entidades.values():
			if e.props.get("posicao") is Vector3 and not vai.has(e.id):
				ficam.append(e)
		guardado["entidades"] = ficam.map(func(e: CowEntidade) -> Dictionary: return CowSalvar._ent_json(e))
		if terreno != null and aberto == null:
			guardado["terreno"] = terreno.para_json()
		mundos_guardados[de] = guardado
		adormecer_lista(ficam)
		aberto = null
		# 2. o outro mundo: como ficou, ou como começa
		mundo_id = mid
		var w: Dictionary = projeto.mundos[mid]
		regioes = w.get("regioes", [])
		var novas: Array = []
		var g: Dictionary = mundos_guardados.get(mid, {})
		mundos_guardados.erase(mid)
		if not g.is_empty():
			terreno = CowTerreno.de_json(g["terreno"]) if g.get("terreno") is Dictionary else CowTerreno.de_json(w.get("terreno"))
			var voltaram := CowSalvar.restaurar(self, g.get("entidades", []))
			trocar_referencias(voltaram)
			if g.get("aberto") is Dictionary and CowMundoAberto.ligado(w):
				aberto = CowMundoAberto.new(self, mid)
				aberto.entrar(CowMundoAberto.v2i(g["aberto"].get("centro", [0, 0])))
		else:
			terreno = CowTerreno.de_json(w.get("terreno"))  # sem chão desenhado: o chão padrão (como no editor)
			var antes := {}
			for id: int in entidades:
				antes[id] = true
			var ligado := CowMundoAberto.ligado(w)
			if ligado:
				aberto = CowMundoAberto.new(self, mid)
				aberto.iniciar()
			for d: Dictionary in w.get("entidades", []):
				if ligado and d.get("props", {}).get("posicao") is Vector3:
					continue
				var mdl := projeto.resolver_modelo(str(d.get("modelo", "")))
				if mdl == "" or mdl == CowProjeto.MUNDO:
					continue
				for i in int(d.get("quantidade", 1)):
					_nova_entidade(mdl, d.get("props", {}).duplicate(true), str(d.get("nome", "")))
			for id2: int in entidades:
				if not antes.has(id2):
					novas.append(entidades[id2])
			for e2: CowEntidade in novas:
				_fila.append(["_nascer", {}, e2, 0])
		terreno_versao += 1
	# 3. quem viaja chega
	var onde: Variant = ponto if ponto is Vector3 else null
	if onde == null and chegada != "":
		var alvo := achar_nome(chegada)
		if alvo != null and not vai.has(alvo.id) and alvo.props.get("posicao") is Vector3:
			onde = alvo.props["posicao"]
		else:
			avisar("Ir para o mundo: no mundo \"%s\" não achei \"%s\" para chegar perto; ficou no meio." % [projeto.mundos[mid].get("nome", mid), chegada])
	if onde == null:
		onde = Vector3(terreno.centro().x, 0, terreno.centro().y) if terreno else Vector3.ZERO
	var i := 0
	for v2: CowEntidade in vai.values():
		var desl := Vector3.ZERO if i == 0 else Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 1.2
		mudar(v2, "posicao", (onde as Vector3) + desl + (Vector3(0, 0, 1.0) if chegada != "" and ponto == null else Vector3.ZERO))
		v2.props.erase("velocidade")
		i += 1
	if aberto != null:
		var c := CowMundoAberto.regiao_de((onde as Vector3).x, (onde as Vector3).z, aberto.R, aberto.cel)
		if c != aberto.centro:
			aberto.mover_para(c)
			aberto.terminar_pendentes()
	var info := {"de": str(projeto.mundos.get(de, {}).get("nome", de)), "mundo": str(projeto.mundos[mid].get("nome", mid))}
	for v3: CowEntidade in vai.values():
		_fila.append(["_chegar_mundo", info, v3, 0])
	_fila.append(["_chegar_mundo", info, mundo, 0])
	_despachar()
	return true


## Quem estava apontando para uma entidade que dormia (o dono de um cachorro, o baú de uma casa, o
## item de uma missão noutro mundo) passa a apontar para ela de novo, agora que ela voltou.
func trocar_referencias(novas: Array) -> void:
	var por_id := {}
	for e: CowEntidade in novas:
		por_id[e.id] = e
	if por_id.is_empty():
		return
	var troca := func(v: Variant, f: Callable) -> Variant:
		if v is CowEntidade:
			var x: CowEntidade = v
			if por_id.has(x.id) and por_id[x.id] != x:
				return por_id[x.id]
			return x
		if v is Array:
			var a: Array = v
			for i in a.size():
				a[i] = f.call(a[i], f)
			return a
		if v is Dictionary:
			var d: Dictionary = v
			for k: Variant in d.keys():
				d[k] = f.call(d[k], f)
			return d
		return v
	var todos: Array = entidades.values()
	todos.append(mundo)
	for e: CowEntidade in todos:
		for k: String in e.props:
			var v: Variant = e.props[k]
			if v is CowEntidade or v is Array or v is Dictionary:
				e.props[k] = troca.call(v, troca)
		if not e.ia.is_empty():
			for l: Dictionary in (e.ia["mem"] as Dictionary).values():
				l["valor"] = troca.call(l["valor"], troca)
	var s: Variant = camera.get("seguir")
	if s is CowEntidade and por_id.has((s as CowEntidade).id):
		camera["seguir"] = por_id[(s as CowEntidade).id]


## Uma entidade pelo número; se ela está dormindo numa região longe, um objeto vazio no lugar dela
## (que vira a entidade de verdade quando ela acordar).
func achar_ou_dormindo(id: int) -> CowEntidade:
	if id == 0:
		return mundo
	if entidades.has(id):
		return entidades[id]
	var x := CowEntidade.new()
	x.id = id
	x.viva = false
	return x


func destruir(e: CowEntidade, quieto := false) -> void:
	if e == null or not e.viva or e == mundo:
		return
	if not quieto:
		for o: Array in e.ouvintes.get("_morrer", []):
			_disparar(e, o[0], o[1], {})
	var era_volume := _volumes.has(e.id)
	e.viva = false
	entidades.erase(e.id)
	mudados[e.id] = true
	if era_volume:
		_volumes.erase(e.id)
		_volumes_grandes.erase(e.id)
		_acordar_em_cima(e)
	_animados.erase(e.id)
	_auto.erase(e.id)
	_mentes.erase(e.id)
	_ia_mov.erase(e.id)
	if _solidos.has(e.id):
		_ver_solido(e)
	if not e.ia.is_empty():
		for g: String in (e.ia["grupos"] as Dictionary).keys():
			CowIA.sair_grupo(self, e, g)
	if _por_modelo.has(e.modelo):
		_por_modelo[e.modelo].erase(e.id)
	_espaco_tirar(e)
	for k in e.ouvintes:
		if _globais.has(k):
			_globais[k] = _globais[k].filter(func(o: Array) -> bool: return o[0] != e)


func _desc(modelo: String) -> Array:
	if not _desc_cache.has(modelo):
		var id := projeto.resolver_modelo(modelo)
		_desc_cache[modelo] = projeto.descendentes(id) if id != "" else []
	return _desc_cache[modelo]


## Se a entidade é deste modelo (pelo nome ou id), ou de um que herda dele.
func do_modelo(e: CowEntidade, modelo: String) -> bool:
	return e != null and _desc(modelo).has(e.modelo)


func todas(modelo: String) -> Array:
	var r := []
	for m in _desc(modelo):
		if _por_modelo.has(m):
			r.append_array(_por_modelo[m].values())
	return r


func achar(id: int) -> CowEntidade:
	return mundo if id == 0 else entidades.get(id)


## A primeira entidade com este nome (sem ligar para maiúsculas e acentos), ou null.
func achar_nome(nome: String) -> CowEntidade:
	var a := Catalogo.simples(nome)
	for e: CowEntidade in entidades.values():
		if e.nome != "" and Catalogo.simples(e.nome) == a:
			return e
	return null


# --- propriedades ------------------------------------------------------------------

func ler(e: CowEntidade, nome: String) -> Variant:
	if e == null:
		return null
	var pr: Variant = _esquema(e.modelo).get(nome)
	if pr != null and pr.get("calculo", "") != "":
		return _calcular_caixinha(str(pr["calculo"]), e)
	return e.props.get(nome)


func mudar(e: CowEntidade, nome: String, valor: Variant) -> void:
	if e == null or not e.viva or nome == "":
		return
	var pr: Variant = _esquema(e.modelo).get(nome)
	if pr != null:
		var tipo: String = pr.get("tipo", "qualquer")
		valor = CowTipos.para(tipo, valor)
		if tipo == "num":
			if pr.has("min") and pr["min"] != null:
				valor = maxf(valor, float(pr["min"]))
			if pr.has("max") and pr["max"] != null:
				valor = minf(valor, float(pr["max"]))
	if nome == "posicao" and valor is Vector3 and limites.has_area():
		valor = Vector3(clampf(valor.x, limites.position.x, limites.end.x), valor.y, clampf(valor.z, limites.position.y, limites.end.y))
	var antes: Variant = e.props.get(nome)
	if typeof(antes) == typeof(valor) and antes == valor and not (valor is Array or valor is Dictionary):
		return
	e.props[nome] = valor
	mudados[e.id] = true
	if nome == "velocidade":
		if valor is Vector3 and (valor as Vector3).length() > 0.0001:
			_moveis[e.id] = e
		else:
			_moveis.erase(e.id)
	if depurar and (valor is float) and (antes is float) and nome != "posicao" and e.props.get("posicao") is Vector3:
		marcas.append({"tipo": "numero", "onde": e.props["posicao"], "texto": "%s %+.0f" % [nome, valor - antes] if absf(valor - antes) >= 1.0 else "%s %+.2f" % [nome, valor - antes], "ate": tempo + 1.2, "ent": e.id})
	if nome == "solido" or nome == "aparencia" or nome == "forma_solida":
		_ver_solido(e)
	if nome == "posicao" and valor is Vector3:
		_espaco_por(e)
		if _volumes.has(e.id) and antes is Vector3 and (antes as Vector3).distance_to(valor) > 0.001:
			_acordar_em_cima(e)
		if not regioes.is_empty():
			_checar_regioes(e, valor)
		if e.ouvintes.has("_bioma") and terreno != null:
			var bio := terreno.bioma_em(valor.x, valor.z)
			var bio_antes := str(e.get_meta("_bioma", ""))
			if bio != bio_antes:
				e.set_meta("_bioma", bio)
				_fila.append(["_bioma", {"bioma": str(projeto.biomas.get(bio, {}).get("nome", bio)), "antes": str(projeto.biomas.get(bio_antes, {}).get("nome", bio_antes))}, e, _geracao + 1])
	var k := "mud:" + nome
	if e.ouvintes.has(k):
		_fila.append([k, {"antes": antes, "depois": valor}, e, _geracao + 1])


func mudar_estado(e: CowEntidade, estado: String) -> void:
	if e == null:
		return
	var antes := str(e.props.get("estado", ""))
	if antes == estado:
		return
	e.props["estado"] = estado
	mudados[e.id] = true
	if antes != "" and e.ouvintes.has("sai:" + antes):
		_fila.append(["sai:" + antes, {"proximo": estado}, e, _geracao + 1])
	if e.ouvintes.has("entra:" + estado):
		_fila.append(["entra:" + estado, {"anterior": antes}, e, _geracao + 1])
	if e.ouvintes.has("mud:estado"):
		_fila.append(["mud:estado", {"antes": antes, "depois": estado}, e, _geracao + 1])


# --- eventos -----------------------------------------------------------------------

## A chave pela qual um nó de evento escuta.
func _chave(no: Dictionary) -> String:
	var v: Dictionary = no.get("v", {})
	match no["op"]:
		"ev.nascer":
			return "_nascer"
		"ev.chegar_mundo":
			return "_chegar_mundo"
		"ev.bioma":
			return "_bioma"
		"ev.clima":
			return "_clima"
		"ev.acordar":
			return "_acordar"
		"ev.morrer":
			return "_morrer"
		"ev.fim_caminho":
			return "_caminho_fim"
		"ev.romper":
			return "_romper"
		"ev.vez":
			return "_vez"
		"ev.rodada":
			return "_rodada"
		"ev.fase":
			return "_fase"
		"ev.fim_turnos":
			return "_fim_turnos"
		"ev.acao_plano":
			return "_acao_plano"
		"ev.bateu_caminho":
			return "_caminho_bateu"
		"ev.quadro":
			return "_quadro"
		"ev.receber":
			return "ev:" + str(v.get("evento", ""))
		"ev.mudou":
			return "mud:" + str(v.get("propriedade", ""))
		"ev.novo_dia":
			return "_dia"
		"ev.nova_hora":
			return "_hora"
		"ev.nova_estacao":
			return "_estacao"
		"ev.entrar_estado":
			return "entra:" + str(v.get("estado", ""))
		"ev.sair_estado":
			return "sai:" + str(v.get("estado", ""))
		"ev.interagir":
			return "_interagir"
		"ev.tecla":
			return "tecla:" + str(v.get("tecla", "")).to_upper()
		"ev.gerar":
			return "_gerar"
		"ev.acertar":
			return "_acertou"
		"ev.ser_acertado":
			return "_atingido"
		"ev.bater":
			return "_bateu"
		"ev.entrar_regiao":
			return "entra_reg:" + Catalogo.simples(str(v.get("região", "")))
		"ev.sair_regiao":
			return "sai_reg:" + Catalogo.simples(str(v.get("região", "")))
		"ev.na_regiao":
			return "na_reg:" + Catalogo.simples(str(v.get("região", "")))
		"ev.marca":
			return "marca:" + Catalogo.simples(str(v.get("marca", "")))
		"ev.fim_animacao":
			return "_fim_anim"
		"ev.fim_cena":
			return "_fim_cena"
		"ev.encostar":
			return "_encostou"
		"ev.carregar":
			return "_carregou"
		"ev.missao":
			return "missao:%s:%s" % [{"começa": "comeca", "é concluída": "conclui", "falha": "falha", "cumpre um objetivo": "objetivo"}.get(str(v.get("quando", "é concluída")), "conclui"), Catalogo.simples(str(v.get("missão", "")))]
		"ev.perceber":
			return "_perceber"
		"ev.perder":
			return "_perder"
		"ev.saber":
			return "_saber"
		"ev.planejou":
			return "_planejou"
		"ev.estado_mente":
			return "_estado_mente"
	return ""


func _ligar_ouvintes(e: CowEntidade) -> void:
	if gerando and e.modelo != CowProjeto.MUNDO:
		return
	for rid in projeto.regras_de(e.modelo):
		var g: CowGrafo = projeto.regras.get(rid)
		if g == null:
			continue
		for k: String in g.nos:
			var no: Dictionary = g.nos[k]
			if no["op"] == "ev.cada":
				var s := maxf(float(no["v"].get("segundos", 1.0)), 0.01)
				_agendar(tempo + s, 0, e, g, k, s)
				continue
			var ch := _chave(no)
			if ch == "":
				continue
			if not e.ouvintes.has(ch):
				e.ouvintes[ch] = []
			e.ouvintes[ch].append([g, k])
			if not _globais.has(ch):
				_globais[ch] = []
			_globais[ch].append([e, g, k])


## Emite um evento do usuário. para = null (todos), uma entidade, ou uma lista de entidades.
func emitir(nome: String, valor: Variant = null, dados := {}, para: Variant = null, atraso := 0.0, origem: CowEntidade = null) -> void:
	var saidas := {"valor": valor, "dados": dados, "origem": origem}
	if atraso > 0.0:
		_agendar(tempo + atraso, 2, "ev:" + nome, saidas, para, null)
		return
	_enfileirar("ev:" + nome, saidas, para)


func _enfileirar(chave: String, saidas: Dictionary, para: Variant) -> void:
	if not missoes.is_empty() and chave.begins_with("ev:"):
		CowMissao.ouviu(self, chave.substr(3))
	if para is Array:
		for x in para:
			if x is CowEntidade:
				_fila.append([chave, saidas, x, _geracao + 1])
	else:
		_fila.append([chave, saidas, para, _geracao + 1])


## Move o que tem velocidade: projéteis (que acertam coisas e batem em paredes e no chão) e
## coisas empurradas (que param aos poucos pelo atrito). Passos de no máximo 1/30 s.
func _fisica(dt: float) -> void:
	if _moveis.is_empty():
		return
	var resto := dt
	while resto > 0.00001:
		var h := minf(resto, 1.0 / 30.0)
		resto -= h
		for e: CowEntidade in _moveis.values():
			if not e.viva:
				_moveis.erase(e.id)
				continue
			if e.props.get("_some", false):
				_moveis.erase(e.id)
				destruir(e)
				continue
			if _em_caminho.has(e.id) or pausados.has(e.id):
				continue  # quem anda num caminho não cai nem é empurrado: o caminho manda (e quem está parado, para)
			var v: Vector3 = e.props.get("velocidade", Vector3.ZERO)
			var pos: Vector3 = e.props.get("posicao", Vector3.ZERO)
			v.y -= float(e.props.get("gravidade", 0.0)) * h
			var novo := pos + v * h
			var projetil := bool(e.props.get("acerta", false))
			if not projetil:
				# corpo: forças, empurrões e pulos; anda sem atravessar paredes, quica e para pelo atrito
				var f: Variant = e.props.get("_forca")
				var com_forca := f is Vector3 and (f as Vector3).length() > 0.0001
				if com_forca:
					v += (f as Vector3) / maxf(_np(e, "massa", 1.0), 0.01) * h
					novo = pos + v * h
				var quer := novo
				novo = mover_sem_atravessar(e, pos, novo)
				if _np(e, "massa", 0.0) > 0.0:
					var cb := _corpos_batem(e, novo, v)
					novo = cb[0]
					v = cb[1]
				var quica := clampf(_np(e, "quica", 0.0), 0.0, 1.0)
				var bx := absf(novo.x - quer.x) > 0.0001
				var bz := absf(novo.z - quer.z) > 0.0001
				if bx or bz:
					v.x = -v.x * quica if bx else v.x
					v.z = -v.z * quica if bz else v.z
					if not e.has_meta("_na_parede") and e.ouvintes.has("_bateu"):
						_fila.append(["_bateu", {"onde": novo, "em": bloqueio(e, quer)}, e, _geracao + 1])
					e.set_meta("_na_parede", true)
				elif e.has_meta("_na_parede"):
					e.remove_meta("_na_parede")
				var chao := 0.0
				if not _volumes.is_empty():
					var pes_novo := pos.y
					if terreno:
						pes_novo += terreno.altura_em(pos.x, pos.z) - terreno.altura_em(novo.x, novo.z)
					chao = apoio(novo.x, novo.z, maxf(pes_novo, 0.0), e)
					if v.y > 0.0:  # pulando debaixo de um teto (caverna, andar de cima): bate a cabeça
						var corpo := _np(e, "altura_corpo", CowVolume.CORPO)
						var t := teto(novo.x, novo.z, pos.y, corpo)
						if novo.y + corpo > t:
							novo.y = maxf(t - corpo, pos.y)
							v.y = -0.01  # começa a cair (zero tiraria da lista de quem se move)
				novo.y = maxf(novo.y, chao)
				if novo.y <= chao and v.y < 0.0:  # chegou no chão (ou no piso, na ponte...)
					var caiu := -v.y
					v.y = caiu * quica if quica > 0.0 and caiu > 1.0 else 0.0
					if caiu > 3.0 and e.ouvintes.has("_bateu"):
						_fila.append(["_bateu", {"onde": novo, "em": null}, e, _geracao + 1])
				# no chão (ou sem gravidade) o atrito freia; no ar, só o "arrasto" (0 se não tiver)
				var sem_gravidade := _np(e, "gravidade", 0.0) <= 0.0
				var no_chao := novo.y <= chao + 0.001 or sem_gravidade
				var freio := _np(e, "atrito", 4.0) if no_chao else _np(e, "arrasto", 0.0)
				if sem_gravidade:
					v = v * maxf(1.0 - freio * h, 0.0)
				else:
					var hz := Vector2(v.x, v.z) * maxf(1.0 - freio * h, 0.0)
					v.x = hz.x
					v.z = hz.y
				# girar (batidas, "Fazer girar") e rolar (barril, bola) com o caminho andado
				var gv := _np(e, "giro_vel", 0.0)
				if absf(gv) > 0.5:
					mudar(e, "giro", fposmod(_np(e, "giro", 0.0) + gv * h, 360.0))
					mudar(e, "giro_vel", gv * maxf(1.0 - ((2.0 + freio) if no_chao else 0.3) * h, 0.0))
				elif gv != 0.0:
					mudar(e, "giro_vel", 0.0)
				if bool(e.props.get("rola", false)) and no_chao:
					var andou := Vector3(novo.x - pos.x, 0, novo.z - pos.z)
					if andou.length() > 0.0005:
						var tb: Vector3 = e.props.get("tombo", Vector3.ZERO) if e.props.get("tombo") is Vector3 else Vector3.ZERO
						var q := Quaternion(Vector3.UP.cross(andou.normalized()), andou.length() / maxf(_np(e, "raio", 0.5), 0.05)) * Quaternion.from_euler(tb * PI / 180.0)
						mudar(e, "tombo", q.get_euler() * 180.0 / PI)
				var parado := no_chao and v.length() <= 0.05 and not com_forca and (novo.y <= chao + 0.001 or sem_gravidade) and absf(_np(e, "giro_vel", 0.0)) <= 0.5
				if parado and e.has_meta("_contatos"):
					e.remove_meta("_contatos")
				mudar(e, "velocidade", Vector3.ZERO if parado else v)
				mudar(e, "posicao", novo)
				if _globais.has("_encostou"):
					_encostos(e, novo)
				continue
			# projétil
			if depurar:
				marcas.append({"tipo": "rastro", "de": pos, "para": novo, "ate": tempo + 0.8})
			var dono: Variant = e.props.get("dono")
			var raio := float(e.props.get("raio", 0.3))
			var acertou: CowEntidade = null
			for o: CowEntidade in perto(novo, raio + 1.5, "", e):
				if o == dono or o.props.get("acerta", false) or _solido(o):
					continue
				var op: Vector3 = o.props["posicao"]
				var ro := float(o.props.get("raio", 0.5)) if o.props.get("raio") is float else 0.5
				if Vector2(op.x - novo.x, op.z - novo.z).length() <= raio + ro and novo.y >= op.y - 0.2 and novo.y <= op.y + float(o.props.get("altura_corpo", 2.0)):
					acertou = o
					break
			var parar := false
			if acertou:
				if e.ouvintes.has("_acertou"):
					_fila.append(["_acertou", {"alvo": acertou}, e, _geracao + 1])
				if acertou.ouvintes.has("_atingido"):
					_fila.append(["_atingido", {"projétil": e, "dono": dono}, acertou, _geracao + 1])
				parar = not bool(e.props.get("atravessa", false))
			else:
				var parede := bloqueio(e, novo, raio, novo.y)
				if novo.y < 0.0 or parede:
					if e.ouvintes.has("_bateu"):
						_fila.append(["_bateu", {"onde": novo, "em": parede}, e, _geracao + 1])
					if parede and parede.ouvintes.has("_atingido"):
						_fila.append(["_atingido", {"projétil": e, "dono": dono}, parede, _geracao + 1])
					parar = true
			var origem: Vector3 = e.props.get("_origem", pos)
			if not parar and float(e.props.get("alcance", 0.0)) > 0.0 and novo.distance_to(origem) > float(e.props["alcance"]):
				if e.ouvintes.has("_bateu"):
					_fila.append(["_bateu", {"onde": novo}, e, _geracao + 1])
				parar = true
			e.props["velocidade"] = v
			mudar(e, "posicao", novo)
			if parar:
				e.props["_some"] = true
				e.props["acerta"] = false
		_despachar()
	for e: CowEntidade in _moveis.values():  # forças valem só no quadro em que foram dadas
		e.props.erase("_forca")
	if depurar:
		marcas = marcas.filter(func(m: Dictionary) -> bool: return float(m["ate"]) > tempo)


## Um número das propriedades da entidade (o padrão se não tem ou não é número).
func _np(e: CowEntidade, nome: String, padrao: float) -> float:
	var v: Variant = e.props.get(nome)
	return float(v) if (v is float or v is int) else padrao


## "Ao encostar": um corpo em movimento chegou em outra coisa (não sólida) pelo raio das duas.
func _encostos(e: CowEntidade, pos: Vector3) -> void:
	var raio := _np(e, "raio", 0.5)
	var antes: Dictionary = e.get_meta("_contatos", {})
	var agora := {}
	for o: CowEntidade in perto(pos, raio + 1.5, "", e):
		if bool(o.props.get("acerta", false)) or _solido(o):
			continue
		var op: Vector3 = o.props["posicao"]
		if Vector2(op.x - pos.x, op.z - pos.z).length() > raio + _np(o, "raio", 0.5) or absf(op.y - pos.y) > 2.0:
			continue
		agora[o.id] = true
		if antes.has(o.id):
			continue
		if e.ouvintes.has("_encostou"):
			_fila.append(["_encostou", {"em": o}, e, _geracao + 1])
		if o.ouvintes.has("_encostou"):
			_fila.append(["_encostou", {"em": e}, o, _geracao + 1])
	e.set_meta("_contatos", agora)


## Roda as regras "Ao gerar o mundo" (no Mundo). area vazia = o mundo todo.
func gerar(semente: int, area := Rect2()) -> void:
	if terreno == null:
		terreno = CowTerreno.novo(48, 1.0)
	var t := terreno.n * terreno.cel
	var c := terreno.canto
	area_gerando = area
	_fila.append(["_gerar", {"semente": float(semente), "tamanho": t, "canto_a": Vector3(area.position.x, 0, area.position.y) if area.size != Vector2.ZERO else Vector3(c.x, 0, c.y),
		"canto_b": Vector3(area.end.x, 0, area.end.y) if area.size != Vector2.ZERO else Vector3(c.x + t, 0, c.y + t)}, mundo, 0])
	_despachar()
	area_gerando = Rect2()


func _checar_regioes(e: CowEntidade, pos: Vector3) -> void:
	var agora := {}
	for nm: String in CowRegiao.em(regioes, Vector2(pos.x, pos.z), pos.y):
		agora[Catalogo.simples(nm)] = true
	var antes: Dictionary = _dentro.get(e.id, {})
	if agora == antes:
		return
	_dentro[e.id] = agora
	var desde: Dictionary = _entrou_em.get(e.id, {})
	for nm: String in agora:
		if not antes.has(nm):
			desde[nm] = tempo
			_evento_regiao("entra_reg:" + nm, e)
	for nm: String in antes:
		if not agora.has(nm):
			desde.erase(nm)
			_evento_regiao("sai_reg:" + nm, e)
	_entrou_em[e.id] = desde


## "Enquanto estiver na região": a cada 0,2 s, para quem está dentro e tem quem ouça.
func _passo_na_regiao() -> void:
	if tempo < _prox_na_regiao or _dentro.is_empty():
		return
	# um passo grande (o jogo parado um tempo, um teste) conta as vezes que passaram, até 25
	var vezes := mini(int((tempo - _prox_na_regiao) / 0.2) + 1, 25)
	_prox_na_regiao = maxf(_prox_na_regiao + 0.2 * vezes, tempo + 0.001) if _prox_na_regiao > 0.0 else tempo + 0.2
	for _v in vezes:
		_na_regiao_agora()
		_despachar()


func _na_regiao_agora() -> void:
	for id: Variant in _dentro:
		var e: CowEntidade = entidades.get(id)
		if e == null or not e.viva:
			continue
		for nm: String in _dentro[id]:
			var k := "na_reg:" + nm
			if e.ouvintes.has(k) or (mundo and mundo.ouvintes.has(k)):
				_evento_regiao(k, e, {"há quanto tempo": tempo - float((_entrou_em.get(id, {}) as Dictionary).get(nm, tempo))})


## Quem está dentro da região agora (só deste modelo, se "modelo" não for vazio).
func na_regiao(nome: String, modelo := "") -> Array:
	var nm := Catalogo.simples(nome)
	var md := Catalogo.simples(modelo)
	var r := []
	for id: Variant in _dentro:
		if not (_dentro[id] as Dictionary).has(nm):
			continue
		var e: CowEntidade = entidades.get(id)
		if e == null or not e.viva:
			continue
		if md != "" and Catalogo.simples(e.modelo) != md and Catalogo.simples(str(projeto.modelos.get(e.modelo, {}).get("nome", ""))) != md and not projeto.cadeia(e.modelo).any(func(m: Dictionary) -> bool: return Catalogo.simples(str(m.get("nome", ""))) == md):
			continue
		r.append(e)
	return r


func _evento_regiao(chave: String, e: CowEntidade, mais := {}) -> void:
	var dados := {"quem": e}
	dados.merge(mais)
	if e.ouvintes.has(chave):
		_fila.append([chave, dados, e, _geracao + 1])
	if mundo and mundo != e and mundo.ouvintes.has(chave):
		_fila.append([chave, dados, mundo, _geracao + 1])


## As regiões em que uma entidade está agora (nomes simplificados).
func regioes_de(e: CowEntidade) -> Dictionary:
	return _dentro.get(e.id, {})


## A aparência de uma entidade (dela ou do modelo).
func aparencia_de(e: CowEntidade) -> String:
	var a: Variant = e.props.get("aparencia", "")
	if a is String and a != "":
		return a
	if not _aparencias.has(e.modelo):
		var r := ""
		for m: Dictionary in projeto.cadeia(e.modelo):
			if str(m.get("aparencia", "")) != "":
				r = str(m["aparencia"])
		_aparencias[e.modelo] = r
	return _aparencias[e.modelo]


## Se uma entidade de raio "raio" cabe neste ponto (sem bater em paredes, portas fechadas e
## coisas com a propriedade "solido").
func livre(quem: CowEntidade, pos: Vector3, raio := 0.3) -> bool:
	return bloqueio(quem, pos, raio) == null


## O sólido em que uma coisa de raio "raio" bateria neste ponto (parede, porta fechada, coisa "solido",
## um volume na altura do corpo), ou null. Sem "y", a altura é a dos pés ("posicao".y) e o corpo sobe um
## degrau; com "y" (projéteis), vale o ponto nessa altura.
func bloqueio(quem: CowEntidade, pos: Vector3, raio := 0.3, y := NAN) -> CowEntidade:
	var pt := Vector2(pos.x, pos.z)
	for o: CowEntidade in perto_solidos(pos, 12.0, quem):
		if _volumes.has(o.id):
			continue
		if CowConstrucao.bate(o.props, aparencia_de(o), pt, raio, (pos.y + 0.5) if is_nan(y) else y):
			return o
	if _volumes.is_empty():
		return null
	var pes := pos.y if is_nan(y) else y
	var corpo := (_np(quem, "altura_corpo", CowVolume.CORPO) if quem else CowVolume.CORPO) if is_nan(y) else 0.2
	var degrau := CowVolume.DEGRAU if is_nan(y) else 0.0
	var pes_mundo := (terreno.altura_em(pos.x, pos.z) if terreno else 0.0) + pes  # o corpo todo nesta altura
	for o2: CowEntidade in _volumes_perto(pos, raio, quem):
		var i := 0
		for am: Vector2 in [pt, pt + Vector2(raio, 0), pt - Vector2(raio, 0), pt + Vector2(0, raio), pt - Vector2(0, raio)]:
			# na beirada do corpo, uma escada de cubinhos pode estar um degrau mais alta: aceita a subida
			# de até 45 graus ali (o meio do corpo é que decide se o degrau é alto demais)
			var folga := degrau + (raio if i > 0 and degrau > 0.0 else 0.0)
			if CowVolume.bate_entre([_faixas_de(o2, am.x, am.y)], pes_mundo, corpo, folga):
				return o2
			i += 1
	return null


# --- turnos ---------------------------------------------------------------------------------------

func _evento_para(e: Variant, chave: String, dados: Dictionary) -> void:
	if e is CowEntidade and (e as CowEntidade).viva and (e as CowEntidade).ouvintes.has(chave):
		_fila.append([chave, dados, e, _geracao + 1])


func _evento_mundo(chave: String, dados: Dictionary) -> void:
	if mundo and mundo.ouvintes.has(chave):
		_fila.append([chave, dados, mundo, _geracao + 1])


## Começa (ou recomeça) a fila: rodada 1, a vez do primeiro.
func turnos_comecar(f: Dictionary) -> void:
	f["ativa"] = true
	f["rodada"] = 1
	f["vez"] = 0
	f["fase"] = 0
	filas[str(f["nome"])] = f
	_pular_mortos(f)
	_evento_mundo("_rodada", {"fila": str(f["nome"]), "rodada": 1.0})
	_comeca_vez(f)


func _pular_mortos(f: Dictionary) -> void:
	if str(f.get("modo", "")) != "um por vez":
		return
	var l: Array = f["participantes"]
	for i in l.size():
		var e: Variant = l[int(f["vez"]) % maxi(l.size(), 1)]
		if e is CowEntidade and (e as CowEntidade).viva:
			return
		f["vez"] = int(f["vez"]) + 1


func _comeca_vez(f: Dictionary) -> void:
	f["prontos"] = {}
	var at := CowTurnos.ativos(self, f)
	# pontos de ação de quem joga agora
	if float(f.get("pontos", 0.0)) > 0.0:
		for e: CowEntidade in at:
			mudar(e, str(f.get("pontos_prop", "pontos_acao")), float(f["pontos"]))
	# quem espera fica parado
	if bool(f.get("pausar_quem_espera", false)):
		for e2: CowEntidade in CowTurnos.vivos(f):
			if at.has(e2):
				pausados.erase(e2.id)
			else:
				pausados[e2.id] = true
	var dados := {"fila": str(f["nome"]), "rodada": float(f["rodada"]), "fase": _nome_fase(f)}
	for e3: CowEntidade in at:
		var d2 := dados.duplicate()
		d2["quem"] = e3
		_evento_para(e3, "_vez", d2)
		if mundo and mundo.ouvintes.has("_vez"):
			_fila.append(["_vez", d2, mundo, _geracao + 1])
	if not (f["fases"] as Array).is_empty():
		_evento_mundo("_fase", dados)


func _nome_fase(f: Dictionary) -> String:
	var fs: Array = f["fases"]
	return str(fs[int(f["fase"]) % fs.size()]) if not fs.is_empty() else ""


## A próxima fase da vez (sem mais fases, a vez passa).
func turnos_proxima_fase(f: Dictionary) -> void:
	if not bool(f.get("ativa", false)):
		return
	if int(f["fase"]) < (f["fases"] as Array).size() - 1:
		f["fase"] = int(f["fase"]) + 1
		_evento_mundo("_fase", {"fila": str(f["nome"]), "rodada": float(f["rodada"]), "fase": _nome_fase(f)})
		for e: CowEntidade in CowTurnos.ativos(self, f):
			_evento_para(e, "_fase", {"fila": str(f["nome"]), "rodada": float(f["rodada"]), "fase": _nome_fase(f)})
	else:
		turnos_passar(f)


## Passa a vez (a rodada vira quando todos jogaram). Acaba sozinha se só sobrar um grupo ("fim_um_grupo").
func turnos_passar(f: Dictionary) -> void:
	if not bool(f.get("ativa", false)):
		return
	if bool(f.get("fim_um_grupo", false)):
		var gs := CowTurnos.grupos(self, f)
		if gs.size() <= 1:
			turnos_parar(f, gs[0] if gs.size() == 1 else "")
			return
	if CowTurnos.vivos(f).is_empty():
		turnos_parar(f, "")
		return
	f["fase"] = 0
	var n := CowTurnos.vezes_na_rodada(self, f)
	var antes := int(f["vez"]) % n
	f["vez"] = int(f["vez"]) + 1
	_pular_mortos(f)
	if int(f["vez"]) % n <= antes or str(f.get("modo", "")) == "todos":
		f["rodada"] = int(f["rodada"]) + 1
		_evento_mundo("_rodada", {"fila": str(f["nome"]), "rodada": float(f["rodada"])})
	_comeca_vez(f)


## Para "todos" e "grupos": esta entidade terminou; quando todos da vez terminarem, a vez passa.
func turnos_pronto(f: Dictionary, e: CowEntidade) -> void:
	if e == null or not bool(f.get("ativa", false)):
		return
	(f["prontos"] as Dictionary)[e.id] = true
	for a: CowEntidade in CowTurnos.ativos(self, f):
		if not (f["prontos"] as Dictionary).has(a.id):
			return
	turnos_passar(f)


func turnos_parar(f: Dictionary, vencedor := "") -> void:
	f["ativa"] = false
	for e: CowEntidade in f["participantes"]:
		pausados.erase(e.id)
	_evento_mundo("_fim_turnos", {"fila": str(f["nome"]), "vencedor": vencedor, "rodada": float(f["rodada"])})


## As ações planejadas (ações simultâneas): todas acontecem agora, da maior prioridade para a menor.
func turnos_resolver(f: Dictionary) -> void:
	var pl: Array = f["planos"]
	pl.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var i := 0
	for p: Array in pl:
		i += 1
		var d := {"quem": p[1], "ação": p[2], "valor": p[3], "ordem": float(i), "fila": str(f["nome"])}
		_evento_para(p[1], "_acao_plano", d)
		_evento_mundo("_acao_plano", d)
	f["planos"] = []


# --- ligações físicas ------------------------------------------------------------------------------

## Liga "a" a "b" (ou ao ponto "ancora" do mundo, sem "b") com uma ligação física (CowLigacoes). Devolve ela.
func ligar(tipo: String, a: CowEntidade, b: CowEntidade, ancora: Vector3, cfg := {}) -> Dictionary:
	if a == null or not a.viva:
		return {}
	var anc := ancora
	if b != null:
		# a âncora fica presa em "b" (gira e anda com ele)
		var bp: Vector3 = b.props.get("posicao", Vector3.ZERO)
		var gb := deg_to_rad(float(b.props.get("giro", 0.0)) if b.props.get("giro") is float else 0.0)
		anc = (ancora - bp).rotated(Vector3.UP, -gb)
	var l := CowLigacoes.nova(tipo, a, b, anc, cfg)
	l["id"] = _prox_ligacao
	_prox_ligacao += 1
	CowLigacoes.preparar(l)
	ligacoes.append(l)
	# a corrente mostra os elos (coisas do modelo escolhido, sem física)
	if tipo == "corrente" and int(l.get("elos", 0)) > 0 and str(l.get("modelo_elo", "")) != "" and projeto.resolver_modelo(str(l["modelo_elo"])) != "":
		var lista := []
		for p: Vector3 in CowLigacoes.elos(l):
			lista.append(criar(projeto.resolver_modelo(str(l["modelo_elo"])), {"posicao": p}))
		l["_elos"] = lista
	return l


func ligacao(id: int) -> Dictionary:
	for l: Dictionary in ligacoes:
		if int(l.get("id", 0)) == id:
			return l
	return {}


func desligar(id: int) -> void:
	var l := ligacao(id)
	if l.is_empty():
		return
	for el: Variant in l.get("_elos", []):
		if el is CowEntidade:
			destruir(el, true)
	ligacoes.erase(l)


func _passo_ligacoes(dt: float) -> void:
	if ligacoes.is_empty() or dt <= 0.0:
		return
	var resto := dt
	while resto > 0.00001:
		var h := minf(resto, 1.0 / 60.0)
		resto -= h
		for l: Dictionary in CowLigacoes.passo(self, ligacoes, h, dt):
			_avisar_rompeu(l)
	for l2: Dictionary in ligacoes.duplicate():
		var els: Array = l2.get("_elos", [])
		if not els.is_empty():
			var ps := CowLigacoes.elos(l2)
			for i in mini(els.size(), ps.size()):
				if (els[i] as CowEntidade).viva:
					mudar(els[i], "posicao", ps[i])
		if bool(l2.get("rompida", false)):
			_avisar_rompeu(l2)
			# o que estava preso e tem peso volta a cair
			for q: Variant in [l2["a"], l2.get("b")]:
				if q is CowEntidade and (q as CowEntidade).viva and float((q as CowEntidade).props.get("gravidade", 0.0)) > 0.0:
					_moveis[(q as CowEntidade).id] = q
			for el: Variant in els:
				if el is CowEntidade and not (el as CowEntidade).props.has("velocidade"):
					mudar(el, "gravidade", 9.8)
					_moveis[(el as CowEntidade).id] = el
			ligacoes.erase(l2)


## Rompeu (ou foi desfeita): avisa as duas pontas, uma vez.
func _avisar_rompeu(l: Dictionary) -> void:
	if bool(l.get("_avisou", false)):
		return
	l["_avisou"] = true
	for quem: Variant in [l["a"], l.get("b")]:
		if quem is CowEntidade and (quem as CowEntidade).viva and (quem as CowEntidade).ouvintes.has("_romper"):
			_fila.append(["_romper", {"ligação": float(l["id"]), "tipo": str(l["tipo"])}, quem, _geracao + 1])


## As ligações que o mundo já começa tendo (Mundo › Escolher › Ligações): "a" e "b" são posições em
## "Quem existe no começo".
func _ligacoes_do_mundo(w: Dictionary) -> void:
	var por_def := {}
	for id: Variant in origem_def:
		if not por_def.has(origem_def[id]):
			por_def[origem_def[id]] = entidades.get(id)
	for d: Dictionary in w.get("ligacoes", []):
		var a: Variant = por_def.get(int(d.get("a", -1)))
		if not (a is CowEntidade):
			continue
		var b: Variant = por_def.get(int(d.get("b", -1)))
		var cfg := d.duplicate(true)
		for k: String in ["a", "b", "tipo", "ancora"]:
			cfg.erase(k)
		ligar(str(d.get("tipo", "corda")), a, b if b is CowEntidade else null, CowCaminho._v(d.get("ancora", [0, 0, 0])), cfg)


# --- caminhos -------------------------------------------------------------------------------------

## "e" passa a andar no caminho "c". cfg: "vel" (m/s), "acel" (m/s²), "vel_max", "duracao" (segundos para o
## caminho inteiro: troca a velocidade), "repetir" ("uma vez", "repetir", "vai e volta"), "orientar"
## ("caminho", "alvo", "nada"), "alvo" (entidade), "levar_ao_alvo" (o fim do caminho vai até o alvo, que se
## mexe: projétil teleguiado), "obstaculo" ("atravessar", "parar", "desviar", "ricochetear", "evento"),
## "relativo" (a forma do caminho começa onde "e" está, girada para onde ele olha), "de" (metros já andados).
func seguir_caminho(e: CowEntidade, c: Dictionary, cfg: Dictionary) -> void:
	if e == null or not e.viva or c.is_empty():
		return
	var L := CowCaminho.comprimento(c)
	var est := cfg.duplicate()
	est["c"] = c
	if float(cfg.get("duracao", 0.0)) > 0.0 and L > 0.0:
		est["vel"] = L / float(cfg["duracao"])
	est["s"] = clampf(float(cfg.get("de", 0.0)), 0.0, L)
	est["sentido"] = 1.0
	if bool(cfg.get("relativo", false)):
		est["origem"] = e.props.get("posicao", Vector3.ZERO)
		est["giro_base"] = float(e.props.get("giro", 0.0)) if e.props.get("giro") is float else 0.0
		est["p0"] = CowCaminho.ponto(c, 0.0)
		est["d0"] = CowCaminho.direcao(c, 0.0)
	_em_caminho[e.id] = est
	_moveis[e.id] = e


func parar_caminho(e: CowEntidade) -> void:
	if e:
		_em_caminho.erase(e.id)


## Onde fica, no mundo, o ponto "s" do caminho de quem anda (com "relativo" e "levar ao alvo").
func _ponto_caminho(est: Dictionary, s: float) -> Vector3:
	var c: Dictionary = est["c"]
	var p := CowCaminho.ponto(c, s)
	if bool(est.get("relativo", false)):
		# a forma do caminho, começando em quem anda e virada para a frente dele
		var d0: Vector3 = est["d0"]
		var g := deg_to_rad(float(est["giro_base"])) - atan2(d0.x, d0.z)
		p = (est["origem"] as Vector3) + (p - (est["p0"] as Vector3)).rotated(Vector3.UP, g)
	var alvo: Variant = est.get("alvo")
	if bool(est.get("levar_ao_alvo", false)) and alvo is CowEntidade and (alvo as CowEntidade).viva:
		var L := CowCaminho.comprimento(c)
		var fim := _ponto_caminho_sem_alvo(est, L)
		var ta: Vector3 = (alvo as CowEntidade).props.get("posicao", Vector3.ZERO) + Vector3(0, 0.9, 0)
		p += (ta - fim) * (s / maxf(L, 0.001))
	return p


func _ponto_caminho_sem_alvo(est: Dictionary, s: float) -> Vector3:
	var e2 := est.duplicate()
	e2["levar_ao_alvo"] = false
	return _ponto_caminho(e2, s)


func _passo_caminhos(dt: float) -> void:
	if _em_caminho.is_empty() or dt <= 0.0:
		return
	for id: Variant in _em_caminho.keys():
		var e: CowEntidade = entidades.get(id)
		var est: Dictionary = _em_caminho.get(id, {})
		if e == null or not e.viva or est.is_empty():
			_em_caminho.erase(id)
			continue
		if pausados.has(id):
			continue
		var c: Dictionary = est["c"]
		var r := CowCaminho.andar(c, est, dt)
		var antes: Vector3 = e.props.get("posicao", Vector3.ZERO)
		var novo := _ponto_caminho(est, float(r["s"]))
		var obst := str(est.get("obstaculo", "atravessar"))
		if obst != "atravessar":
			var b := bloqueio(e, novo, 0.3, novo.y if novo.y > 0.4 else NAN)
			if b != null:
				var dados := {"quem": b, "caminho": str(c.get("nome", ""))}
				match obst:
					"parar":
						_em_caminho.erase(id)
						_evento_caminho(e, "_caminho_bateu", dados)
						continue
					"ricochetear":
						r["sentido"] = -float(r["sentido"])
						r["s"] = float(est.get("s", 0.0))
						novo = antes
						_evento_caminho(e, "_caminho_bateu", dados)
					"desviar":
						var dir := CowCaminho.direcao(c, float(r["s"]))
						var lado := Vector3(-dir.z, 0, dir.x).normalized()
						var achou := false
						for k: float in [0.6, -0.6, 1.2, -1.2]:
							if bloqueio(e, novo + lado * k, 0.3, novo.y if novo.y > 0.4 else NAN) == null:
								novo += lado * k
								achou = true
								break
						if not achou:
							novo = antes
							r["s"] = float(est.get("s", 0.0))
					_:
						_evento_caminho(e, "_caminho_bateu", dados)
		est["s"] = r["s"]
		est["vel"] = r["vel"]
		est["sentido"] = r["sentido"]
		mudar(e, "posicao", novo)
		match str(est.get("orientar", "caminho")):
			"caminho":
				var mv := (novo - antes) if novo.distance_to(antes) > 0.0001 else CowCaminho.direcao(c, float(r["s"])) * float(r["sentido"])
				if Vector2(mv.x, mv.z).length() > 0.0001:
					mudar(e, "giro", rad_to_deg(atan2(mv.x, mv.z)))
			"alvo":
				var al: Variant = est.get("alvo")
				if al is CowEntidade and (al as CowEntidade).viva:
					var ap: Vector3 = (al as CowEntidade).props.get("posicao", Vector3.ZERO)
					if Vector2(ap.x - novo.x, ap.z - novo.z).length() > 0.01:
						mudar(e, "giro", rad_to_deg(atan2(ap.x - novo.x, ap.z - novo.z)))
		if bool(r["acabou"]):
			_em_caminho.erase(id)
			_evento_caminho(e, "_caminho_fim", {"caminho": str(c.get("nome", ""))})


func _evento_caminho(e: CowEntidade, chave: String, dados: Dictionary) -> void:
	if e.ouvintes.has(chave):
		_fila.append([chave, dados, e, _geracao + 1])
	if mundo and mundo != e and mundo.ouvintes.has(chave):
		var d2 := dados.duplicate()
		d2["quem andava"] = e
		_fila.append([chave, d2, mundo, _geracao + 1])


## Testar só uma parte do mundo (tudo é desta partida: o projeto não muda). "cfg":
## "tipo": "regiao" (com "regiao"), "area" ("rect" [x0, z0, x1, z1]), "coisa" ("def": a posição em "Quem
## existe no começo"), "ponto" ("ponto", "raio") ou "modelos" ("modelos": nomes com vírgula); "margem"
## (metros em volta), "manter" (nomes ou modelos que ficam mesmo de fora: o que as regras precisam),
## "nascer" (onde quem a câmera segue começa), "clima", "props" ("vida=50" por linha, em quem a câmera
## segue), "itens" ("Espada, Poção x3" no inventário dele) e "eventos" (avisados no começo, com vírgula).
## A hora vai antes de iniciar ("hora" em CowSim.tempo). Devolve quantas coisas ficaram.
func so_parte(cfg: Dictionary) -> int:
	var tipo := str(cfg.get("tipo", "regiao"))
	var margem := float(cfg.get("margem", 0.0))
	var seg: Variant = camera.get("seguir")
	var manter := Array(str(cfg.get("manter", "")).split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
	var modelos := Array(str(cfg.get("modelos", "")).split(",")).map(func(x: String) -> String: return x.strip_edges()).filter(func(x: String) -> bool: return x != "")
	var centro_def := Vector3.INF
	if tipo == "coisa":
		for id0: Variant in origem_def:
			if int(origem_def[id0]) == int(cfg.get("def", -1)) and entidades.has(id0):
				centro_def = (entidades[id0] as CowEntidade).props.get("posicao", Vector3.ZERO)
	var dentro := func(e: CowEntidade) -> bool:
		var p: Vector3 = e.props["posicao"]
		var q := Vector2(p.x, p.z)
		match tipo:
			"regiao":
				var r: Dictionary = cfg.get("regiao", {})
				return CowRegiao.contem(r, q) or (margem > 0.0 and _perto_do_contorno(r, q, margem))
			"area":
				var rc: Array = cfg.get("rect", [0, 0, 0, 0])
				return q.x >= float(rc[0]) - margem and q.x <= float(rc[2]) + margem and q.y >= float(rc[1]) - margem and q.y <= float(rc[3]) + margem
			"coisa":
				return int(origem_def.get(e.id, -2)) == int(cfg.get("def", -1)) or (centro_def != Vector3.INF and Vector2(centro_def.x, centro_def.z).distance_to(q) <= maxf(margem, 0.0))
			"ponto":
				var pt: Vector3 = cfg.get("ponto", Vector3.ZERO)
				return Vector2(pt.x, pt.z).distance_to(q) <= float(cfg.get("raio", 10.0)) + margem
			"modelos":
				return modelos.any(func(nm: String) -> bool: return do_modelo(e, nm))
		return true
	var fora := []
	for e: CowEntidade in entidades.values():
		if e == seg or not (e.props.get("posicao") is Vector3):
			continue
		if manter.any(func(nm: String) -> bool: return Catalogo.simples(e.nome) == Catalogo.simples(nm) or do_modelo(e, nm)):
			continue
		if not dentro.call(e):
			fora.append(e)
	for e2: CowEntidade in fora:
		destruir(e2, true)
	# onde começa quem a câmera segue
	if seg is CowEntidade and (seg as CowEntidade).viva:
		var se: CowEntidade = seg
		var ps: Vector3 = se.props.get("posicao", Vector3.ZERO)
		var nasce: Variant = cfg.get("nascer")
		if nasce is Vector3:
			mudar(se, "posicao", nasce)
		elif not dentro.call(se):
			var c := Vector3.ZERO
			match tipo:
				"regiao":
					var cc := CowRegiao.centro(cfg.get("regiao", {}))
					c = Vector3(cc.x, maxf(ps.y, float((cfg.get("regiao", {}) as Dictionary).get("baixo", 0.0))), cc.y)
				"area":
					var rc2: Array = cfg.get("rect", [0, 0, 0, 0])
					c = Vector3((float(rc2[0]) + float(rc2[2])) * 0.5, ps.y, (float(rc2[1]) + float(rc2[3])) * 0.5)
				"coisa":
					c = (centro_def + Vector3(1.5, 0, 1.5)) if centro_def != Vector3.INF else ps
				"ponto":
					c = cfg.get("ponto", ps)
				_:
					c = ps
			mudar(se, "posicao", c)
		# as condições do teste: propriedades, itens e acontecimentos
		for linha: String in str(cfg.get("props", "")).split("\n"):
			if linha.contains("="):
				var k := linha.get_slice("=", 0).strip_edges()
				var vt := linha.get_slice("=", 1).strip_edges()
				var v: Variant = vt
				if vt.is_valid_float():
					v = vt.to_float()
				elif vt.to_lower() in ["sim", "verdadeiro", "true"]:
					v = true
				elif vt.to_lower() in ["não", "nao", "falso", "false"]:
					v = false
				if k != "":
					mudar(se, k, v)
		for it: String in str(cfg.get("itens", "")).split(","):
			var t := it.strip_edges()
			if t == "":
				continue
			var qtd := 1.0
			var mx := t.rfind(" x")
			if mx > 0 and t.substr(mx + 2).is_valid_float():
				qtd = t.substr(mx + 2).to_float()
				t = t.substr(0, mx).strip_edges()
			var lst: Variant = ler(se, "inventario")
			var r2 := CowItens.guardar(self, lst if lst is Array else [], t, qtd, 99.0, 0.0, 0.0, "peso")
			mudar(se, "inventario", r2["lista"])
	if str(cfg.get("clima", "")) != "":
		mudar_clima(str(cfg["clima"]), 0.0, false)
	for ev: String in str(cfg.get("eventos", "")).split(","):
		if ev.strip_edges() != "":
			emitir(ev.strip_edges())
	return entidades.size()


func _perto_do_contorno(r: Dictionary, q: Vector2, margem: float) -> bool:
	var c := CowRegiao.contorno(r)
	for i in c.size():
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % c.size()]
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if (a + ab * t).distance_to(q) <= margem:
			return true
	return false


## Testar só uma região: tira (sem "Ao ser destruído") o que tem lugar e está fora dela, menos quem a
## câmera segue; quem a câmera segue vai para o meio dela se estiver fora. Devolve quantas coisas ficaram.
func so_regiao(r: Dictionary) -> int:
	var seg: Variant = camera.get("seguir")
	var fora := []
	for e: CowEntidade in entidades.values():
		if e == seg or not (e.props.get("posicao") is Vector3):
			continue
		var p: Vector3 = e.props["posicao"]
		if not CowRegiao.contem(r, Vector2(p.x, p.z)):
			fora.append(e)
	for e2: CowEntidade in fora:
		destruir(e2, true)
	if seg is CowEntidade and (seg as CowEntidade).viva:
		var ps: Vector3 = (seg as CowEntidade).props.get("posicao", Vector3.ZERO)
		if not CowRegiao.contem(r, Vector2(ps.x, ps.z)):
			var c := CowRegiao.centro(r)
			mudar(seg, "posicao", Vector3(c.x, maxf(ps.y, float(r.get("baixo", 0.0))), c.y))
	return entidades.size()


## Os volumes que podem estar neste ponto (os da grade perto e os grandes que alcançam).
func _volumes_perto(pos: Vector3, folga: float, menos: CowEntidade = null) -> Array:
	var r: Array = []
	for o: CowEntidade in perto_solidos(pos, 12.0, menos):
		if _volumes.has(o.id) and not _volumes_grandes.has(o.id):
			r.append(o)
	for o2: CowEntidade in _volumes_grandes.values():
		if o2 == menos or not o2.viva:
			continue
		var p: Vector3 = o2.props["posicao"]
		if Vector2(p.x - pos.x, p.z - pos.z).length() <= CowVolume.raio_de(projeto, aparencia_de(o2), o2.props) + folga + 0.5:
			r.append(o2)
	return r


## As faixas cheias de um volume no ponto (x, z) do mundo (alturas do mundo).
func _faixas_de(o: CowEntidade, x: float, z: float) -> PackedFloat32Array:
	var p: Vector3 = o.props["posicao"]
	var base := (terreno.altura_em(p.x, p.z) if terreno else 0.0) + p.y
	return CowVolume.faixas(projeto, aparencia_de(o), o.props, base, x, z)


## Todas as faixas dos volumes no ponto (x, z).
func faixas_em(x: float, z: float, menos: CowEntidade = null) -> Array:
	var r: Array = []
	if _volumes.is_empty():
		return r
	for o: CowEntidade in _volumes_perto(Vector3(x, 0, z), 0.0, menos):
		var f := _faixas_de(o, x, z)
		if not f.is_empty():
			r.append(f)
	return r


## Um volume saiu ou se mexeu: os corpos com gravidade que estavam em cima dele acordam (caem se ficaram
## sem apoio: a pilha de caixas desmorona quando tiram a de baixo).
func _acordar_em_cima(o: CowEntidade) -> void:
	var p: Variant = o.props.get("posicao")
	if not (p is Vector3):
		return
	var r := CowVolume.raio_de(projeto, aparencia_de(o), o.props) + 0.6
	for x: CowEntidade in perto(p, r):
		if x == o or _moveis.has(x.id) or _np(x, "gravidade", 0.0) <= 0.0:
			continue
		var xp: Vector3 = x.props.get("posicao", Vector3.ZERO)
		if xp.y > float((p as Vector3).y) - 0.05:
			mudar(x, "velocidade", Vector3(0, -0.01, 0))


## Corpos com massa se empurram (não se atravessam) e trocam velocidade quando batem (o quanto quicam
## vem de "quica"). Devolve a posição nova do corpo "e" depois de sair de dentro dos outros.
func _corpos_batem(e: CowEntidade, novo: Vector3, v: Vector3) -> Array:
	var r1 := _np(e, "raio", 0.5)
	var m1 := maxf(_np(e, "massa", 1.0), 0.01)
	var a1 := _np(e, "altura_corpo", 1.0)
	for o: CowEntidade in perto(novo, r1 + 2.0, "", e):
		if _np(o, "massa", 0.0) <= 0.0 or o.props.get("acerta", false) or _volumes.has(o.id):
			continue
		var op: Vector3 = o.props["posicao"]
		var r2 := _np(o, "raio", 0.5)
		if novo.y > op.y + _np(o, "altura_corpo", 1.0) or op.y > novo.y + a1:
			continue
		var d := Vector2(novo.x - op.x, novo.z - op.z)
		var dist := d.length()
		if dist >= r1 + r2:
			continue
		var n := d / dist if dist > 0.0001 else Vector2(1, 0)
		var m2 := maxf(_np(o, "massa", 1.0), 0.01)
		var dentro := r1 + r2 - dist
		# cada um sai uma parte, pelo peso
		var parte1 := m2 / (m1 + m2)
		novo += Vector3(n.x, 0, n.y) * dentro * parte1
		var op2 := op - Vector3(n.x, 0, n.y) * dentro * (1.0 - parte1)
		var vo: Vector3 = o.props.get("velocidade", Vector3.ZERO)
		var rel := Vector2(v.x - vo.x, v.z - vo.z).dot(n)
		if rel < 0.0:
			var e_ := clampf((_np(e, "quica", 0.0) + _np(o, "quica", 0.0)) * 0.5, 0.0, 1.0)
			var j := -(1.0 + e_) * rel / (1.0 / m1 + 1.0 / m2)
			v += Vector3(n.x, 0, n.y) * j / m1
			vo -= Vector3(n.x, 0, n.y) * j / m2
			# batida de lado faz girar um pouco
			var lado := Vector2(-n.y, n.x).dot(Vector2(v.x - vo.x, v.z - vo.z))
			if absf(lado) > 0.2:
				mudar(e, "giro_vel", _np(e, "giro_vel", 0.0) + lado * 25.0 / m1)
				mudar(o, "giro_vel", _np(o, "giro_vel", 0.0) - lado * 25.0 / m2)
		if livre(o, op2):
			mudar(o, "posicao", op2)
		mudar(o, "velocidade", vo if vo.length() > 0.0001 else Vector3(0, -0.01, 0) if _np(o, "gravidade", 0.0) > 0.0 else vo)
	return [novo, v]


## Onde se fica de pé no ponto (x, z), partindo dos pés em "pes" (altura acima do chão do terreno, como
## "posicao".y): o chão do terreno (0) ou o alto de um piso, escada, ponte, ilha ou chão de caverna que dá
## para alcançar subindo no máximo um degrau. Devolve a altura acima do chão do terreno.
func apoio(x: float, z: float, pes: float, menos: CowEntidade = null) -> float:
	if _volumes.is_empty():
		return 0.0
	var chao := terreno.altura_em(x, z) if terreno else 0.0
	return CowVolume.apoio_entre(faixas_em(x, z, menos), chao, chao + pes) - chao


## Se tem teto em cima de quem está neste ponto (caverna, túnel, debaixo da ponte ou do andar de cima):
## a altura do teto acima do chão do terreno, ou INF.
func teto(x: float, z: float, pes: float, corpo := CowVolume.CORPO) -> float:
	if _volumes.is_empty():
		return INF
	var chao := terreno.altura_em(x, z) if terreno else 0.0
	return CowVolume.teto_entre(faixas_em(x, z), chao + pes, corpo) - chao


func _solido(o: CowEntidade) -> bool:
	return aparencia_de(o).begins_with("@") or bool(o.props.get("solido", false)) or bool(o.props.get("forma_solida", false))


## Põe ou tira a entidade do índice dos sólidos (quando nasce, morre, muda de casa ou de "solido").
func _ver_solido(e: CowEntidade) -> void:
	if _solidos.has(e.id):
		var c: Vector3i = _solidos[e.id][1]
		if _esp_solidos.has(c):
			_esp_solidos[c].erase(e.id)
			if _esp_solidos[c].is_empty():
				_esp_solidos.erase(c)
		_solidos.erase(e.id)
	if e.viva and e.id != 0 and e.props.get("posicao") is Vector3 and _solido(e):
		var c2 := _casa(e.props["posicao"])
		if not _esp_solidos.has(c2):
			_esp_solidos[c2] = {}
		_esp_solidos[c2][e.id] = e
		_solidos[e.id] = [e, c2]
	_volumes.erase(e.id)
	_volumes_grandes.erase(e.id)
	if e.viva and e.id != 0 and e.props.get("posicao") is Vector3 and CowVolume.e_volume(aparencia_de(e), e.props):
		_volumes[e.id] = e
		if CowVolume.raio_de(projeto, aparencia_de(e), e.props) > CowVolume.GRANDE:
			_volumes_grandes[e.id] = e


## Os sólidos a até "raio" metros (como perto(), mas só olhando os sólidos).
func perto_solidos(centro: Vector3, raio: float, menos: CowEntidade = null) -> Array:
	var r: Array = []
	if _solidos.is_empty():
		return r
	var a := _casa(centro - Vector3(raio, 0, raio))
	var b := _casa(centro + Vector3(raio, 0, raio))
	if (b.x - a.x + 1) * (b.z - a.z + 1) > _esp_solidos.size() * 2:  # poucos sólidos: olha todos
		for par: Array in _solidos.values():
			var o: CowEntidade = par[0]
			var p: Vector3 = o.props["posicao"]
			if o != menos and Vector2(p.x - centro.x, p.z - centro.z).length() <= raio:
				r.append(o)
		return r
	for x in range(a.x, b.x + 1):
		for z in range(a.z, b.z + 1):
			var cel: Dictionary = _esp_solidos.get(Vector3i(x, 0, z), {})
			for id in cel:
				var o2: CowEntidade = cel[id]
				var p2: Vector3 = o2.props["posicao"]
				if o2 != menos and Vector2(p2.x - centro.x, p2.z - centro.z).length() <= raio:
					r.append(o2)
	return r


## Um caminho em volta das paredes e coisas sólidas (A* numa grade de meio metro). Devolve os pontos
## a seguir (o último é o destino), ou [] se não há como chegar. Longe demais (mais de 25 mil casas),
## devolve só o destino (anda reto).
func caminho(quem: CowEntidade, de: Vector3, para: Vector3, raio := 0.3) -> Array:
	var cel := 0.5
	var mn := Vector2(minf(de.x, para.x), minf(de.z, para.z)) - Vector2(10, 10)
	var mx := Vector2(maxf(de.x, para.x), maxf(de.z, para.z)) + Vector2(10, 10)
	var w := int(ceil((mx.x - mn.x) / cel))
	var h := int(ceil((mx.y - mn.y) / cel))
	if w * h > 25000:
		return [para]
	var ini := Vector2i(int((de.x - mn.x) / cel), int((de.z - mn.y) / cel))
	var fim := Vector2i(int((para.x - mn.x) / cel), int((para.z - mn.y) / cel))
	if _tem_volume_em(mn, mx):
		return _caminho_andares(quem, de, para, raio, mn, Vector2i(w, h), ini, fim)
	var centro := func(c: Vector2i) -> Vector3: return Vector3(mn.x + (c.x + 0.5) * cel, de.y, mn.y + (c.y + 0.5) * cel)
	var bloq := {}
	var livre_em := func(c: Vector2i) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
			return false
		if not bloq.has(c):
			bloq[c] = bloqueio(quem, centro.call(c), raio) != null
		return not bloq[c]
	var aberto := [ini]
	var veio := {}
	var g := {ini: 0.0}
	var f := {ini: Vector2(ini - fim).length()}
	var visitas := 0
	while not aberto.is_empty():
		visitas += 1
		if visitas > 20000:
			break
		var melhor := 0
		for i in aberto.size():
			if f[aberto[i]] < f[aberto[melhor]]:
				melhor = i
		var c: Vector2i = aberto[melhor]
		aberto.remove_at(melhor)
		if c == fim:
			var pts := [para]
			var k: Vector2i = c
			while veio.has(k):
				k = veio[k]
				if k != ini:
					pts.push_front(centro.call(k))
			return _simplificar(quem, de, pts, raio)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n := c + d
			if n != fim and not livre_em.call(n):
				continue
			if d.x != 0 and d.y != 0 and (not livre_em.call(c + Vector2i(d.x, 0)) or not livre_em.call(c + Vector2i(0, d.y))):
				continue
			var ng: float = g[c] + (1.414 if d.x != 0 and d.y != 0 else 1.0)
			if ng < float(g.get(n, INF)):
				g[n] = ng
				f[n] = ng + Vector2(n - fim).length()
				veio[n] = c
				if not aberto.has(n):
					aberto.append(n)
	return []


func _tem_volume_em(mn: Vector2, mx: Vector2) -> bool:
	for o: CowEntidade in _volumes.values():
		if not o.viva:
			continue
		var p: Vector3 = o.props["posicao"]
		var r := CowVolume.raio_de(projeto, aparencia_de(o), o.props)
		if p.x + r >= mn.x and p.x - r <= mx.x and p.z + r >= mn.y and p.z - r <= mx.y:
			return true
	return false


## O caminho quando tem pisos, escadas, pontes ou cavernas por perto: cada casa da grade pode ter mais de
## um andar (o chão e o piso de cima), e se anda de um para o outro subindo um degrau por vez (escada,
## rampa) ou descendo (até 3 m de queda). As alturas dos pontos são as de onde se pisa.
func _caminho_andares(quem: CowEntidade, de: Vector3, para: Vector3, raio: float, mn: Vector2, tam: Vector2i, ini_c: Vector2i, fim_c: Vector2i) -> Array:
	var cel := 0.5
	var chao := func(x: float, z: float) -> float: return terreno.altura_em(x, z) if terreno else 0.0
	var ponto := func(c: Vector2i) -> Vector2: return Vector2(mn.x + (c.x + 0.5) * cel, mn.y + (c.y + 0.5) * cel)
	var nivel := func(c: Vector2i, hw: float) -> Vector3i: return Vector3i(c.x, c.y, roundi(hw * 4.0))
	var h0 := apoio(de.x, de.z, de.y, quem)
	var hw0: float = chao.call(de.x, de.z) + h0
	var ini: Vector3i = nivel.call(ini_c, hw0)
	var alvo_w: float = chao.call(para.x, para.z) + apoio(para.x, para.z, para.y, quem)
	var alto := {ini: hw0}  ## nó -> altura do mundo onde pisa
	var bloq := {}
	var bate := func(c: Vector2i, hw: float) -> bool:
		if c.x < 0 or c.y < 0 or c.x >= tam.x or c.y >= tam.y:
			return true
		var k: Vector3i = nivel.call(c, hw)
		if not bloq.has(k):
			var pt: Vector2 = ponto.call(c)
			bloq[k] = bloqueio(quem, Vector3(pt.x, hw - chao.call(pt.x, pt.y), pt.y), raio) != null
		return bloq[k]
	var aberto := [ini]
	var veio := {}
	var g := {ini: 0.0}
	var f := {ini: Vector2(ini_c - fim_c).length()}
	var visitas := 0
	while not aberto.is_empty():
		visitas += 1
		if visitas > 20000:
			break
		var melhor := 0
		for i in aberto.size():
			if f[aberto[i]] < f[aberto[melhor]]:
				melhor = i
		var k: Vector3i = aberto[melhor]
		aberto.remove_at(melhor)
		var c := Vector2i(k.x, k.y)
		var hw: float = alto[k]
		if c == fim_c and absf(hw - alvo_w) <= 0.6:
			var pts := [Vector3(para.x, hw - chao.call(para.x, para.z), para.z)]
			var kk: Vector3i = k
			while veio.has(kk):
				kk = veio[kk]
				if kk != ini:
					var pt: Vector2 = ponto.call(Vector2i(kk.x, kk.y))
					pts.push_front(Vector3(pt.x, float(alto[kk]) - chao.call(pt.x, pt.y), pt.y))
			return _simplificar(quem, de, pts, raio, true)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= tam.x or n.y >= tam.y:
				continue
			var pt2: Vector2 = ponto.call(n)
			var ch: float = chao.call(pt2.x, pt2.y)
			var nw: float = ch + apoio(pt2.x, pt2.y, hw - ch, quem)
			if nw < hw - 3.0:
				continue  # queda alta demais
			var corpo_em := maxf(hw, nw)  # subindo degrau ou rampa, o corpo já está mais alto
			if bate.call(n, corpo_em):
				continue
			if d.x != 0 and d.y != 0 and (bate.call(c + Vector2i(d.x, 0), corpo_em) or bate.call(c + Vector2i(0, d.y), corpo_em)):
				continue
			var nk: Vector3i = nivel.call(n, nw)
			var ng: float = g[k] + (1.414 if d.x != 0 and d.y != 0 else 1.0) + absf(nw - hw) * 2.0
			if ng < float(g.get(nk, INF)):
				g[nk] = ng
				f[nk] = ng + Vector2(n - fim_c).length() + absf(nw - alvo_w) * 2.0
				veio[nk] = k
				alto[nk] = nw
				if not aberto.has(nk):
					aberto.append(nk)
	return []


## Tira pontos do caminho quando dá para ir reto de um ponto a outro mais adiante.
func _simplificar(quem: CowEntidade, de: Vector3, pts: Array, raio: float, andares := false) -> Array:
	var r := []
	var atual := de
	var i := 0
	while i < pts.size():
		var j := pts.size() - 1
		while j > i and not (_reto_andares(quem, atual, pts[j], raio) if andares else _reto(quem, atual, pts[j], raio)):
			j -= 1
		r.append(pts[j])
		atual = pts[j]
		i = j + 1
	return r


func _reto(quem: CowEntidade, a: Vector3, b: Vector3, raio: float) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.25))
	for k in range(1, n + 1):
		if bloqueio(quem, a.lerp(b, float(k) / n), raio) != null:
			return false
	return true


## Reto de a até b andando de verdade: sem bater, sem cair de beirada no meio e chegando na altura de b.
func _reto_andares(quem: CowEntidade, a: Vector3, b: Vector3, raio: float) -> bool:
	var n := int(ceil(Vector2(b.x - a.x, b.z - a.z).length() / 0.25))
	var h := apoio(a.x, a.z, a.y, quem)
	for k in range(1, n + 1):
		var q := a.lerp(b, float(k) / n)
		var s := apoio(q.x, q.z, h, quem)
		if s < h - CowVolume.DEGRAU or bloqueio(quem, Vector3(q.x, maxf(h, s), q.z), raio) != null:
			return false
		h = s
	return absf(h - b.y) < 0.3


## Anda de "de" até "para" sem atravessar sólidos: se bater, tenta escorregar ao longo da parede.
func mover_sem_atravessar(quem: CowEntidade, de: Vector3, para: Vector3) -> Vector3:
	# bater de lado vale na altura de onde está (subir e cair são da física: chão, teto)
	var y := de.y
	var y_x := de.y
	var y_z := de.y
	if not _volumes.is_empty():
		# a mesma altura do mundo nos pontos novos (o chão pode ser mais baixo lá: a beirada de um buraco
		# coberto por um piso), subindo o degrau ou a rampa que tiver
		y = _pes_em(quem, de, para.x, para.z, para.y)
		y_x = _pes_em(quem, de, para.x, de.z, para.y)
		y_z = _pes_em(quem, de, de.x, para.z, para.y)
	var r := Vector3(de.x, para.y, de.z)
	if livre(quem, Vector3(para.x, y, para.z)):
		r = para
	elif livre(quem, Vector3(para.x, y_x, de.z)):
		r = Vector3(para.x, para.y, de.z)
	elif livre(quem, Vector3(de.x, y_z, para.z)):
		r = Vector3(de.x, para.y, para.z)
	if _volumes.is_empty() or r.is_equal_approx(de):
		return r
	return _apoiar(quem, de, r)


## A altura dos pés (acima do chão do terreno em x, z) de quem sai de "de" e chega em (x, z) andando:
## a mesma altura do mundo, subindo o degrau ou a rampa que tiver ali.
func _pes_em(quem: CowEntidade, de: Vector3, x: float, z: float, quer_y: float) -> float:
	var base := de.y
	if terreno:
		base += terreno.altura_em(de.x, de.z) - terreno.altura_em(x, z)
	base = maxf(base, 0.0)
	if not is_equal_approx(quer_y, de.y):
		return base
	return maxf(base, apoio(x, z, base, quem))


## Quem anda em cima de algo continua em cima: sobe degraus e rampas, desce até o que está embaixo.
## Quem cai de uma beirada e tem "gravidade" cai pela física. Quem voa ou pula (os pés não estavam em
## nada, ou o movimento já mudava a altura) fica com a altura que pediu.
func _apoiar(quem: CowEntidade, de: Vector3, r: Vector3) -> Vector3:
	if not is_equal_approx(r.y, de.y):
		return r
	var antes := apoio(de.x, de.z, de.y, quem)
	if absf(de.y - antes) > 0.06:
		return r
	var pes := de.y
	if terreno:
		pes += terreno.altura_em(de.x, de.z) - terreno.altura_em(r.x, r.z)
	pes = maxf(pes, 0.0)
	var s := apoio(r.x, r.z, pes, quem)
	if s < pes - CowVolume.DEGRAU and quem and _np(quem, "gravidade", 0.0) > 0.0:
		if not _moveis.has(quem.id):
			mudar(quem, "velocidade", Vector3(0, -0.01, 0))
		return Vector3(r.x, pes, r.z)
	return Vector3(r.x, s, r.z)


func interagir(quem: CowEntidade, alvo: CowEntidade) -> void:
	if alvo and alvo.viva:
		_fila.append(["_interagir", {"quem": quem}, alvo, _geracao + 1])


## O jogador apertou uma tecla (ou ação). Vai para quem escuta "Ao apertar tecla".
func tecla(nome: String) -> void:
	historico_teclas.append([nome.to_upper(), tempo])
	for ac0: String in acoes_de(nome):
		historico_teclas.append([ac0.to_upper(), tempo])
	if historico_teclas.size() > 48:
		historico_teclas = historico_teclas.slice(historico_teclas.size() - 48)
	_fila.append(["tecla:" + nome.to_upper(), {}, null, 0])
	for ac: String in acoes_de(nome):
		_fila.append(["tecla:" + ac, {}, null, 0])
	_despachar()


## A sequência (teclas ou ações, na ordem) acabou de ser feita, com no máximo "intervalo" segundos entre
## uma e outra? Outras teclas no meio (andar) não atrapalham. "consumir": o combo não vale de novo.
func combo(sequencia: Array, intervalo: float, consumir := true) -> bool:
	if sequencia.is_empty():
		return false
	var nomes := {}
	for x: String in sequencia:
		nomes[x.to_upper()] = true
	var h := historico_teclas.filter(func(a: Array) -> bool: return nomes.has(a[0]))
	if h.size() < sequencia.size():
		return false
	var ini := h.size() - sequencia.size()
	if tempo - float(h[-1][1]) > intervalo:
		return false
	for i in sequencia.size():
		var a: Array = h[ini + i]
		if str(a[0]) != str(sequencia[i]).to_upper():
			return false
		if i > 0 and float(a[1]) - float(h[ini + i - 1][1]) > intervalo:
			return false
	if consumir:
		historico_teclas.clear()
	return true


## As ações (do mapa de controles) que esta tecla ou botão aciona.
func acoes_de(nome: String) -> Array:
	if _mapa_ctl == null:
		_mapa_ctl = CowControles.mapa(projeto.controles)
	return (_mapa_ctl as Dictionary).get(nome.to_upper(), [])


## O que está apertado agora (teclas, botões do controle e do mouse); as ações vêm junto.
func definir_teclas(apertadas: Dictionary) -> void:
	if _mapa_ctl == null:
		_mapa_ctl = CowControles.mapa(projeto.controles)
	teclas = CowControles.com_acoes(apertadas, _mapa_ctl)


func _despachar() -> void:
	var feitos := 0
	while not _fila.is_empty():
		var it: Array = _fila.pop_front()
		feitos += 1
		if feitos > 100000:
			avisar("Mais de 100.000 eventos de uma vez: o resto foi descartado. Algum evento está se repetindo sem parar.")
			_fila.clear()
			break
		var ger: int = it[3]
		if ger > LIMITE_GERACOES:
			avisar("O evento \"%s\" foi parado: ele dispara outros eventos que voltam a dispará-lo (um ciclo sem fim)." % _nome_evento(it[0]))
			continue
		_geracao = ger
		var alvo: Variant = it[2]
		if acompanhar:
			_ver_evento(it[0], alvo)
		if alvo == null:
			var quadro: bool = _tem_longe and it[0] == "_quadro"
			for o: Array in _globais.get(it[0], []).duplicate():
				if o[0].viva:
					if quadro and not _quadro_perto(o, it[1]):
						continue
					if it[0] == "_quadro" and pausados.has(o[0].id):
						continue
					_disparar(o[0], o[1], o[2], it[1] if not quadro else {"dt": o[0].get_meta("_dt_acum", it[1]["dt"])})
		elif alvo is CowEntidade and alvo.viva:
			for o: Array in alvo.ouvintes.get(it[0], []).duplicate():
				_disparar(alvo, o[0], o[1], it[1])
	_geracao = 0


## Para o painel de teste: o evento com um nome que dá para entender.
func _ver_evento(chave: String, alvo: Variant) -> void:
	var nome := chave
	if chave.begins_with("ev:"):
		nome = "evento \"%s\"" % chave.substr(3)
	elif chave.begins_with("tecla:"):
		nome = "tecla %s" % chave.substr(6)
	elif chave.begins_with("mud:"):
		nome = "mudou %s" % chave.substr(4)
	elif chave.begins_with("entra:"):
		nome = "entrou no estado %s" % chave.substr(6)
	elif chave.begins_with("sai:"):
		nome = "saiu do estado %s" % chave.substr(4)
	elif chave.begins_with("missao:"):
		nome = "missão: " + chave.substr(7).replace(":", " ")
	else:
		nome = {"_nascer": "nasceu", "_morrer": "foi destruída", "_hora": "nova hora", "_dia": "novo dia", "_estacao": "nova estação",
			"_interagir": "interagiram", "_acertou": "acertou", "_atingido": "foi atingida", "_bateu": "bateu", "_encostou": "encostou",
			"_perceber": "percebeu alguém", "_perder": "perdeu de vista", "_saber": "ficou sabendo", "_carregou": "carregou o jogo", "_acordar": "acordou (a região voltou)", "_chegar_mundo": "chegou noutro mundo", "_bioma": "entrou noutro bioma", "_clima": "o clima mudou",
			"_fim_cena": "fim da cena", "_fim_anim": "fim da animação", "_quadro": ""}.get(chave, chave)
	if nome == "":
		return  # "A cada quadro" encheria a lista
	var quem := "para todos" if alvo == null else (rotulo(alvo) if alvo is CowEntidade else str(alvo))
	eventos_vistos.append([tempo, nome, quem])
	if eventos_vistos.size() > 300:
		eventos_vistos.pop_front()


func _nome_evento(chave: String) -> String:
	return chave.substr(3) if chave.begins_with("ev:") else chave


func _disparar(e: CowEntidade, g: CowGrafo, no_id: String, saidas: Dictionary) -> void:
	n_eventos += 1
	var q := CowQuadro.new(g, e)
	q.saidas[no_id] = saidas
	var t0 := Time.get_ticks_usec()
	_passos = 0
	abortado = false
	if rastrear:
		rastro.append({"grafo": g.id, "no": no_id, "ent": e.id, "lidos": {}, "saidas": saidas.duplicate()})
	correr_porta(q, no_id, "então")
	var r: Dictionary = estat["regras"].get(g.id, {"vezes": 0, "us": 0})
	r["vezes"] += 1
	r["us"] += Time.get_ticks_usec() - t0
	estat["regras"][g.id] = r


# --- tempo -------------------------------------------------------------------------

## Faz o tempo do jogo andar. Tudo o que estava marcado para acontecer acontece na ordem,
## e as viradas de hora, dia e estação acontecem na hora certa.
func avancar(dt: float) -> void:
	if pedido_carregar != "":
		var esp := pedido_carregar
		pedido_carregar = ""
		CowSalvar.carregar(self, esp)
	if not pedido_mundo.is_empty():
		var pm := pedido_mundo
		pedido_mundo = {}
		ir_para_mundo(str(pm["mundo"]), pm.get("viajantes", []), pm.get("chegada", ""), pm.get("ponto"))
	if aberto != null:
		aberto.passo(dt)
	if not projeto.climas.is_empty() and not gerando:
		_t_clima -= dt
		if _t_clima <= 0.0:
			_t_clima = 1.0
			CowClima.passo(self)
	_passo_ar(dt)
	if not projeto.biomas.is_empty() and not gerando:
		_t_povoar -= dt
		if _t_povoar <= 0.0:
			_t_povoar = 2.0
			CowBioma.povoar(self)
	_despachar()  # o que ficou na fila acontece agora, antes de o tempo andar
	var fim := tempo + maxf(dt, 0.0)
	var sph := float(projeto.calendario["segundos_por_hora"])
	while true:
		var prox_hora := (floorf((tempo + relogio) / sph) + 1.0) * sph - relogio
		var limite := minf(fim, prox_hora)
		while not _chaves.is_empty() and _chaves[0] <= int(limite * 1000.0):
			var k: int = _chaves[0]
			var balde: Array = _baldes[k]
			var i := 0
			while i < balde.size():  # o que for marcado para o mesmo instante entra no fim e roda também
				var a: Array = balde[i]
				i += 1
				tempo = maxf(tempo, a[0])
				_rodar_agendado(a)
				_despachar()
			_baldes.erase(k)
			_tirar_chave()
		if prox_hora <= fim:
			tempo = prox_hora
			_calendario(false)
			_despachar()
		else:
			break
	tempo = fim
	_passo_na_regiao()
	_fisica(dt)
	_passo_ligacoes(dt)
	_passo_caminhos(dt)
	_passo_animacoes(dt)
	if not _mentes.is_empty():
		CowIA.passo(self)
	if not _ia_mov.is_empty():
		CowDecisao.passo_mover(self, dt)
	if not missoes.is_empty():
		_t_missoes -= dt
		if _t_missoes <= 0.0:
			_t_missoes = 0.25
			CowMissao.passo(self)
	_passo_cena()
	if not conversas_npc.is_empty():
		CowConversa.passo_entre(self)
	if _globais.has("_quadro"):
		_fila.append(["_quadro", {"dt": dt}, null, 0])
	_despachar()


func _rodar_agendado(a: Array) -> void:
	match a[1]:
		0:  # "A cada": a2 = ent, a3 = grafo, a4 = no, a5 = intervalo
			var e: CowEntidade = a[2]
			if e.viva:
				_agendar(a[0] + a[5], 0, e, a[3], a[4], a[5])
				if pausados.has(e.id):
					return
				var vezes := _longe(e)
				var k := "%d:%s:%s" % [e.id, (a[3] as CowGrafo).id, a[4]]
				var pl: Array = _pulos.get(k, [0, tempo - float(a[5])])
				if vezes < 0:
					return
				pl[0] = int(pl[0]) + 1
				if pl[0] >= maxi(vezes, 1):
					var passou := tempo - float(pl[1])
					_pulos[k] = [0, tempo]
					_disparar(e, a[3], a[4], {"passou": passou})
				else:
					_pulos[k] = pl
		1:  # continuar depois de "Esperar": a2 = quadro, a3 = no, a4 = porta
			var q: CowQuadro = a[2]
			if q.eu.viva and int(q.eu.get_meta("interrompido", 0)) == int(a[5] if a[5] != null else 0):
				_passos = 0
				abortado = false
				correr_porta(q, a[3], a[4])
		2:  # evento com atraso: a2 = chave, a3 = saidas, a4 = para
			_enfileirar(a[2], a[3], a[4])
		3:  # função marcada para depois: a2 = Callable
			(a[2] as Callable).call()
		4:  # animação: a2 = entidade, a3 = número da entrada, a4 = animação, a5 = marca ("" = fim do ciclo)
			var anim: Dictionary = projeto.animacoes.get(a[4], {})
			if not anim.is_empty():
				if str(a[5]) != "":
					_marca(a[2], int(a[3]), anim, str(a[5]))
				else:
					_fim_ciclo(a[2], int(a[3]), anim)


## Quando acontece a próxima coisa marcada (ou -1 se não há nada).
func proximo_instante() -> float:
	var t := INF
	if not _chaves.is_empty():
		t = _chaves[0] / 1000.0
	var sph := float(projeto.calendario["segundos_por_hora"])
	if _globais.has("_hora"):
		t = minf(t, (floorf((tempo + relogio) / sph) + 1.0) * sph - relogio)
	if _globais.has("_dia") or _globais.has("_estacao"):
		var spd := segundos_por_dia()
		t = minf(t, (floorf((tempo + relogio) / spd) + 1.0) * spd - relogio)
	return t if t < INF else -1.0


func continuar_depois(q: CowQuadro, no_id: String, porta: String, segundos: float) -> void:
	_agendar(tempo + segundos, 1, q, no_id, porta, int(q.eu.get_meta("interrompido", 0)) if q.eu else 0)


## Roda uma função daqui a alguns segundos (usado por "Mudar por um tempo").
func depois(segundos: float, f: Callable) -> void:
	_agendar(tempo + maxf(segundos, 0.0), 3, f, null, null, null)


## Cancela tudo o que esta entidade estava esperando para fazer (golpe interrompido, magia cortada).
func interromper(e: CowEntidade) -> void:
	if e:
		e.set_meta("interrompido", int(e.get_meta("interrompido", 0)) + 1)


func _agendar(t: float, tipo: int, a: Variant, b: Variant, c: Variant, d: Variant) -> void:
	var k := int(ceilf(t * 1000.0 - 0.001))
	if not _baldes.has(k):
		_baldes[k] = []
		_chaves.append(k)
		var i := _chaves.size() - 1
		while i > 0:
			var pai := (i - 1) >> 1
			if _chaves[i] < _chaves[pai]:
				var x := _chaves[i]
				_chaves[i] = _chaves[pai]
				_chaves[pai] = x
				i = pai
			else:
				break
	_baldes[k].append([t, tipo, a, b, c, d])


func _tirar_chave() -> void:
	var ult: int = _chaves.pop_back()
	if _chaves.is_empty():
		return
	_chaves[0] = ult
	var n := _chaves.size()
	var i := 0
	while true:
		var m := i
		var a := 2 * i + 1
		var b := a + 1
		if a < n and _chaves[a] < _chaves[m]:
			m = a
		if b < n and _chaves[b] < _chaves[m]:
			m = b
		if m == i:
			return
		var x := _chaves[i]
		_chaves[i] = _chaves[m]
		_chaves[m] = x
		i = m


func segundos_por_dia() -> float:
	return float(projeto.calendario["segundos_por_hora"]) * int(projeto.calendario["horas_por_dia"])


func dia() -> int:
	return int((tempo + relogio) / segundos_por_dia()) + 1


## A hora com fração (8,5 = 8 h 30), para a luz do dia e as mentes.
func hora_exata() -> float:
	return fposmod((tempo + relogio) / float(projeto.calendario["segundos_por_hora"]), float(projeto.calendario["horas_por_dia"]))


## Adianta o relógio (dormir, esperar a noite) sem mexer no resto do tempo: as esperas e os "A cada"
## continuam como estavam; as viradas de hora, dia e estação acontecem (uma por uma) no próximo passo.
func adiantar_relogio(horas: float) -> void:
	relogio += maxf(horas, 0.0) * float(projeto.calendario["segundos_por_hora"])
	_calendario(false)


## Troca o clima (por "segundos" do jogo). "regra" = uma regra mandou (fica mesmo onde ele não acontece).
func mudar_clima(id: String, segundos: float, regra := true) -> void:
	var antes := clima
	clima = id
	clima_ate = tempo + maxf(segundos, 0.0)
	clima_regra = regra
	if antes != id and _globais.has("_clima"):
		_fila.append(["_clima", {"clima": CowClima.nome(projeto, id), "antes": CowClima.nome(projeto, antes)}, null, 0])


## A luz e o ar andam devagar até o pedido (regras) ou o do bioma de quem a câmera segue.
func _passo_ar(dt: float) -> void:
	_t_ar -= dt
	if _t_ar <= 0.0:
		_t_ar = 0.5
		_ar_bioma = CowBioma.ar_aqui(self)
	var base_ar: Dictionary = ar_regra if not ar_regra.is_empty() else CowClima.juntar(_ar_bioma, projeto.climas.get(clima, {}))
	if not vento_regra.is_empty():
		base_ar = base_ar.duplicate()
		base_ar["vento"] = vento_regra["vento"]
		base_ar["vento_dir"] = vento_regra["vento_dir"]
	if not cor_regra.is_empty():
		base_ar = base_ar.duplicate()
		for k: String in CowBioma.COR_CENA:
			if cor_regra.has(k):
				base_ar[k] = cor_regra[k]
	var alvo := CowBioma.ar_normal(base_ar)
	if ar.is_empty():
		ar = alvo
		_ar_para = alvo
		_ar_t = 1.0
		return
	if alvo != _ar_para:
		_ar_de = ar.duplicate()
		_ar_para = alvo
		_ar_t = 0.0
		_ar_dur = float(ar_regra.get("segundos", 3.0)) if not ar_regra.is_empty() else (float(cor_regra.get("segundos", vento_regra.get("segundos", 3.0))) if (not vento_regra.is_empty() or not cor_regra.is_empty()) and ar_volta < 0.0 else (ar_volta if ar_volta >= 0.0 else (8.0 if clima != _clima_visto else 3.0)))
		ar_volta = -1.0
		_clima_visto = clima
	if _ar_t < 1.0:
		_ar_t = 1.0 if _ar_dur <= 0.0 else minf(_ar_t + dt / _ar_dur, 1.0)
		ar = CowBioma.ar_misturar(_ar_de, _ar_para, _ar_t)


## Quanto um elemento está deslocado agora (anda devagar se a regra pediu segundos).
func desloc_ui(tela_id: String, el_id: String) -> Vector2:
	var d: Variant = ui_desloc.get(tela_id + "/" + el_id)
	if not (d is Array) or (d as Array).size() < 6:
		return Vector2.ZERO
	var alvo := Vector2(float(d[0]), float(d[1]))
	var dur := float(d[5])
	if dur <= 0.0:
		return alvo
	var u := clampf((tempo - float(d[4])) / dur, 0.0, 1.0)
	u = 1.0 - (1.0 - u) * (1.0 - u)
	return Vector2(float(d[2]), float(d[3])).lerp(alvo, u)


func hora() -> int:
	return int((tempo + relogio) / float(projeto.calendario["segundos_por_hora"])) % int(projeto.calendario["horas_por_dia"])


func estacao() -> String:
	var est: Array = projeto.calendario["estacoes"]
	if est.is_empty():
		return ""
	return str(est[int((dia() - 1) / int(projeto.calendario["dias_por_estacao"])) % est.size()])


func ano() -> int:
	var est: Array = projeto.calendario["estacoes"]
	return int((dia() - 1) / (int(projeto.calendario["dias_por_estacao"]) * maxi(est.size(), 1))) + 1


## Dispara as viradas de hora, dia e estação que aconteceram até agora.
func _calendario(inicio: bool) -> void:
	var d := dia()
	var h := int((tempo + relogio) / float(projeto.calendario["segundos_por_hora"]))
	var es := estacao()
	if inicio:
		_dia_visto = d
		_hora_vista = h
		_estacao_vista = es
		return
	while _hora_vista < h:
		_hora_vista += 1
		if _globais.has("_hora"):
			_fila.append(["_hora", {"hora": float(_hora_vista % int(projeto.calendario["horas_por_dia"]))}, null, 0])
	while _dia_visto < d:
		_dia_visto += 1
		if _globais.has("_dia"):
			_fila.append(["_dia", {"dia": float(_dia_visto)}, null, 0])
	if es != _estacao_vista:
		_estacao_vista = es
		if _globais.has("_estacao"):
			_fila.append(["_estacao", {"estacao": es}, null, 0])


# --- espaço ------------------------------------------------------------------------

func _casa(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CEL), 0, floori(p.z / CEL))


func _espaco_por(e: CowEntidade) -> void:
	var c := _casa(e.props["posicao"])
	if c == e.cel:
		return
	_espaco_tirar(e)
	if not _espaco.has(c):
		_espaco[c] = {}
	_espaco[c][e.id] = e
	e.cel = c
	if _solidos.has(e.id):
		_ver_solido(e)


func _espaco_tirar(e: CowEntidade) -> void:
	if _espaco.has(e.cel):
		_espaco[e.cel].erase(e.id)
	e.cel = Vector3i(0x7fffffff, 0, 0)


## Entidades a até "raio" metros do centro. "menos" fica de fora (para não achar a si mesma).
func perto(centro: Vector3, raio: float, modelo := "", menos: CowEntidade = null) -> Array:
	var r := []
	var a := _casa(centro - Vector3(raio, 0, raio))
	var b := _casa(centro + Vector3(raio, 0, raio))
	var aceita := {}
	if modelo != "":
		var quantos := 0
		for m in _desc(modelo):
			aceita[m] = true
			quantos += (_por_modelo.get(m, {}) as Dictionary).size()
		# poucos deste modelo (os lobos entre mil coelhos): olha só eles, não as casas todas
		if quantos <= (b.x - a.x + 1) * (b.z - a.z + 1) * 2:
			for m2: String in aceita:
				for e2: CowEntidade in (_por_modelo.get(m2, {}) as Dictionary).values():
					if e2 == menos:
						continue
					var p2: Vector3 = e2.props["posicao"]
					if Vector2(p2.x - centro.x, p2.z - centro.z).length() <= raio:
						r.append(e2)
			return r
	for x in range(a.x, b.x + 1):
		for z in range(a.z, b.z + 1):
			var cel: Dictionary = _espaco.get(Vector3i(x, 0, z), {})
			for id in cel:
				var e: CowEntidade = cel[id]
				if e == menos or (modelo != "" and not aceita.has(e.modelo)):
					continue
				var p: Vector3 = e.props["posicao"]
				if Vector2(p.x - centro.x, p.z - centro.z).length() <= raio:
					r.append(e)
	return r


# --- o interpretador ---------------------------------------------------------------

func meta(g: CowGrafo, no_id: String) -> Dictionary:
	var c: Variant = g.cache.get(no_id)
	if c == null:
		c = projeto.meta(g, g.nos[no_id])
		var pad := {}
		for e: Array in c["ent"]:
			pad[e[0]] = e[2]
		c["pad"] = pad
		g.cache[no_id] = c
		# cada entrada já resolvida: [0, valor escrito] | [1, no, porta] (cálculo) | [2, no, porta] (já rodou)
		var res := {}
		var v: Dictionary = g.nos[no_id]["v"]
		for e: Array in c["ent"]:
			var f := g.fonte(no_id, e[0])
			if f.is_empty():
				res[e[0]] = [0, v[e[0]] if v.has(e[0]) else e[2]]
			else:
				var ms := meta(g, f[0])
				res[e[0]] = [1 if ms["pura"] else 2, f[0], f[1], ms]
		c["res"] = res
	return c


## Esquece o que sabia sobre as portas (depois de editar grafos com o jogo rodando).
func esquecer_metas() -> void:
	for g: CowGrafo in projeto.regras.values() + projeto.caixinhas.values():
		g.cache.clear()
	_desc_cache.clear()
	_esquemas.clear()


func _esquema(modelo: String) -> Dictionary:
	var e: Variant = _esquemas.get(modelo)
	if e == null:
		e = {}
		for pr: Dictionary in projeto.propriedades_de(modelo):
			e[pr["nome"]] = pr
		_esquemas[modelo] = e
	return e


## Roda tudo o que está ligado em uma saída de fluxo, até acabar.
func correr_porta(q: CowQuadro, no_id: String, porta: String) -> void:
	for alvo in q.grafo.alvos(no_id, porta):
		_correr(q, alvo)


func _correr(q: CowQuadro, no_id: String) -> void:
	var atual_q := q
	var atual := no_id
	while atual != "" and not abortado:
		var prox: Array = _executar(atual_q, atual)
		if prox.is_empty():
			return
		atual_q = prox[0]
		atual = prox[1]


## Executa um nó e diz qual é o próximo: [quadro, no] ou [] se acabou.
func _executar(q: CowQuadro, no_id: String) -> Array:
	_passos += 1
	n_caixinhas += 1
	if cancelar:
		abortado = true
		return []
	if _passos > limite_passos:
		abortado = true
		avisar("A regra \"%s\" passou de %d caixinhas de uma vez e foi parada. Provavelmente há uma repetição que não termina." % [q.grafo.nome, limite_passos], q.grafo.id, no_id, q.eu)
		return []
	if not q.grafo.nos.has(no_id):
		return []
	var no: Dictionary = q.grafo.nos[no_id]
	var m := meta(q.grafo, no_id)
	if m["erro"] != "":
		avisar(m["erro"], q.grafo.id, no_id, q.eu)
		return []
	var op: String = no["op"]
	if op.begins_with("cx:"):
		return _chamar(q, no_id, op.substr(3), m)
	if op == "cx.saida":
		return _sair_da_caixinha(q, no_id, m)
	var d: Dictionary = CowOps.lista().get(op, {})
	if d.get("f") == null:
		return []
	var p := _passo(q, no_id, m)
	var porta: Variant = d["f"].call(p)
	if rastrear:
		rastro.append({"grafo": q.grafo.id, "no": no_id, "ent": q.eu.id, "lidos": p.lidos, "saidas": q.saidas.get(no_id, {}).duplicate()})
	_devolver(p)
	if not (porta is String) or porta == "":
		return []
	return _proximo(q, no_id, porta)


func _passo(q: CowQuadro, no_id: String, m: Dictionary) -> CowPasso:
	var p: CowPasso
	if _pool.is_empty():
		p = CowPasso.new()
	else:
		p = _pool.pop_back()
	p.sim = self
	p.q = q
	p.no_id = no_id
	p.no = q.grafo.nos[no_id]
	p.m = m
	if rastrear:
		p.lidos = {}
	return p


func _devolver(p: CowPasso) -> void:
	p.q = null
	p.sim = null
	_pool.append(p)


func _proximo(q: CowQuadro, no_id: String, porta: String) -> Array:
	var alvos := q.grafo.alvos(no_id, porta)
	if alvos.is_empty():
		return []
	for i in alvos.size() - 1:
		_correr(q, alvos[i])
	return [q, alvos[alvos.size() - 1]]


func _chamar(q: CowQuadro, no_id: String, cx_id: String, m: Dictionary) -> Array:
	var cx: CowGrafo = projeto.caixinhas[cx_id]
	if q.profundidade >= LIMITE_PROFUNDIDADE:
		avisar("Caixinhas demais uma dentro da outra (mais de %d)." % LIMITE_PROFUNDIDADE, q.grafo.id, no_id, q.eu)
		return []
	var q2 := _quadro_filho(q, no_id, cx, m)
	var entrada := _no_de(cx, "cx.entrada")
	if entrada == "":
		avisar("A caixinha \"%s\" não tem a caixinha \"Entrada\" por dentro." % cx.nome, q.grafo.id, no_id, q.eu)
		return []
	if rastrear:
		rastro.append({"grafo": q.grafo.id, "no": no_id, "ent": q.eu.id, "lidos": q2.saidas[entrada].duplicate(), "saidas": {}})
	return _proximo(q2, entrada, "começo")


func _quadro_filho(q: CowQuadro, no_id: String, cx: CowGrafo, m: Dictionary) -> CowQuadro:
	var q2 := CowQuadro.new(cx, q.eu)
	q2.pai = q
	q2.no_pai = no_id
	q2.profundidade = q.profundidade + 1
	var valores := {}
	for e: Array in m["ent"]:
		valores[e[0]] = valor(q, no_id, e[0], m)
	var entrada := _no_de(cx, "cx.entrada")
	q2.saidas[entrada] = valores
	return q2


func _sair_da_caixinha(q: CowQuadro, no_id: String, m: Dictionary) -> Array:
	if q.pai == null:
		return []
	var vals := {}
	for e: Array in m["ent"]:
		if e[0] != "porta":
			vals[e[0]] = valor(q, no_id, e[0], m)
	q.pai.saidas[q.no_pai] = vals
	var porta := str(q.grafo.nos[no_id]["v"].get("porta", q.grafo.fluxo_saidas[0] if not q.grafo.fluxo_saidas.is_empty() else ""))
	return _proximo(q.pai, q.no_pai, porta)


func _no_de(g: CowGrafo, op: String) -> String:
	for k: String in g.nos:
		if g.nos[k]["op"] == op:
			return k
	return ""


## O valor que chega numa entrada de um nó.
func valor(q: CowQuadro, no_id: String, porta: String, m: Dictionary = {}) -> Variant:
	if m.is_empty():
		m = meta(q.grafo, no_id)
	var r: Variant = m["res"].get(porta)
	if r == null:
		return null
	match r[0]:
		0:
			var x: Variant = r[1]
			return x.duplicate() if (x is Array or x is Dictionary) else x
		1:
			return _calcular(q, r[1], r[3]).get(r[2])
	return q.saidas.get(r[1], _NADA).get(r[2])


## Roda um nó de cálculo (sem fluxo) e devolve suas saídas.
func _calcular(q: CowQuadro, no_id: String, m: Dictionary) -> Dictionary:
	_passos += 1
	n_caixinhas += 1
	if _passos > limite_passos:
		abortado = true
		return {}
	var op: String = q.grafo.nos[no_id]["op"]
	if op.begins_with("cx:"):
		var cx: CowGrafo = projeto.caixinhas[op.substr(3)]
		if q.profundidade >= LIMITE_PROFUNDIDADE:
			return {}
		var q2 := _quadro_filho(q, no_id, cx, m)
		var saida := _no_de(cx, "cx.saida")
		var r := {}
		if saida != "":
			var ms := meta(cx, saida)
			for e: Array in ms["ent"]:
				r[e[0]] = valor(q2, saida, e[0], ms)
		return r
	var d: Dictionary = CowOps.lista().get(op, {})
	if d.get("f") == null:
		return {}
	var p := _passo(q, no_id, m)
	var x: Variant = d["f"].call(p)
	_devolver(p)
	if m["sai"].size() == 1:
		return {m["sai"][0][0]: x}
	return x if x is Dictionary else {}


## Uma propriedade calculada: a caixinha (de cálculo) recebe a entidade na entrada "entidade".
## Uma faixa de animação que calcula por caixinha: entradas "tempo", "progresso" e "entidade".
func calcular_caixinha_anim(cx_id: String, e: Variant, t: float, u: float) -> Variant:
	var cx: CowGrafo = projeto.caixinhas.get(cx_id)
	if cx == null:
		return null
	var q := CowQuadro.new(cx, e if e is CowEntidade else mundo)
	var entrada := _no_de(cx, "cx.entrada")
	q.saidas[entrada] = {"entidade": e if e is CowEntidade else null, "tempo": t, "progresso": u}
	var saida := _no_de(cx, "cx.saida")
	if saida == "":
		return null
	var ms := meta(cx, saida)
	for s: Array in ms["ent"]:
		if s[0] != "porta":
			return valor(q, saida, s[0], ms)
	return null


func _calcular_caixinha(cx_id: String, e: CowEntidade) -> Variant:
	var cx: CowGrafo = projeto.caixinhas.get(cx_id)
	if cx == null:
		return null
	var q := CowQuadro.new(cx, e)
	var entrada := _no_de(cx, "cx.entrada")
	q.saidas[entrada] = {"entidade": e}
	var saida := _no_de(cx, "cx.saida")
	if saida == "":
		return null
	var ms := meta(cx, saida)
	for s: Array in ms["ent"]:
		if s[0] != "porta":
			return valor(q, saida, s[0], ms)
	return null


# --- registro ----------------------------------------------------------------------

## O nome de uma entidade como uma pessoa diria: o nome dela, ou o nome do modelo com o número.
func rotulo(e: CowEntidade) -> String:
	if e == null:
		return "ninguém"
	if e.nome != "":
		return e.nome
	var m: Dictionary = projeto.modelos.get(e.modelo, {})
	return "%s #%d" % [m.get("nome", e.modelo), e.id]


func registrar(texto: String, quem: CowEntidade = null) -> void:
	var linha := "[%s] %s%s" % [_relogio(), (rotulo(quem) + ": ") if quem and quem != mundo else "", texto]
	registro.append(linha)
	if registro.size() > 2000:
		registro = registro.slice(-1500)
	registrou.emit(linha)


func avisar(texto: String, grafo := "", no := "", quem: CowEntidade = null) -> void:
	var a := {"tempo": tempo, "texto": texto, "grafo": grafo, "no": no, "entidade": quem.id if quem else -1}
	for x: Dictionary in avisos.slice(-20):
		if x["texto"] == texto and x["grafo"] == grafo and x["no"] == no:
			return
	avisos.append(a)
	if avisos.size() > 500:
		avisos = avisos.slice(-400)
	avisou.emit(a)


func _relogio() -> String:
	return "dia %d, %02d h" % [dia(), hora()]


# --- simulação por distância ----------------------------------------------------------

## O que o modelo diz para fazer longe do jogador: {"modo": "igual"|"devagar"|"parado", "metros", "vezes"}.
func _config_longe(modelo: String) -> Dictionary:
	if _longe_cache.has(modelo):
		return _longe_cache[modelo]
	var r := {}
	for m: Dictionary in projeto.cadeia(modelo):
		var l: Variant = m.get("longe")
		if l is Dictionary and str(l.get("modo", "igual")) != "igual":
			r = l
	_longe_cache[modelo] = r
	return r


## 0 = roda normal; n > 1 = roda uma vez a cada n; -1 = parado. Perto (ou sem jogador) é sempre normal.
func _longe(e: CowEntidade) -> int:
	var c := _config_longe(e.modelo)
	if c.is_empty():
		return 0
	var seg: Variant = camera.get("seguir")
	if not (seg is CowEntidade) or seg == e or not (seg as CowEntidade).viva:
		return 0
	var a: Variant = e.props.get("posicao")
	var b: Variant = (seg as CowEntidade).props.get("posicao")
	if not (a is Vector3) or not (b is Vector3):
		return 0
	var d := Vector2(a.x - b.x, a.z - b.z).length()
	if d <= float(c.get("metros", 60.0)):
		return 0
	return -1 if str(c.get("modo", "")) == "parado" else maxi(int(c.get("vezes", 4)), 2)


## "A cada quadro" de uma entidade longe: pula quadros (somando o tempo) ou não roda.
func _quadro_perto(o: Array, saidas: Dictionary) -> bool:
	var e: CowEntidade = o[0]
	var vezes := _longe(e)
	if vezes == 0:
		if e.has_meta("_dt_acum"):
			e.remove_meta("_dt_acum")
		return true
	if vezes < 0:
		return false
	var n := int(e.get_meta("_quadros", 0)) + 1
	var acum := float(e.get_meta("_dt_acum_soma", 0.0)) + float(saidas.get("dt", 0.0))
	if n < vezes:
		e.set_meta("_quadros", n)
		e.set_meta("_dt_acum_soma", acum)
		return false
	e.set_meta("_quadros", 0)
	e.set_meta("_dt_acum_soma", 0.0)
	e.set_meta("_dt_acum", acum)
	return true


# --- salvar e carregar ------------------------------------------------------------

## Tira tudo do jogo (sem "Ao ser destruída") para o save entrar no lugar. O Mundo começa de novo.
func limpar_para_carregar() -> void:
	for e: CowEntidade in entidades.values():
		mudados[e.id] = true
		e.viva = false
	entidades.clear()
	_por_modelo.clear()
	_espaco.clear()
	_solidos.clear()
	_esp_solidos.clear()
	_mentes.clear()
	_ia_mov.clear()
	ordens.clear()
	lideres.clear()
	_moveis.clear()
	_animados.clear()
	_auto.clear()
	_globais.clear()
	_fila.clear()
	_baldes.clear()
	_chaves.clear()
	_dentro.clear()
	_entrou_em.clear()
	_pulos.clear()
	grupos.clear()
	cena = {}
	legenda = {}
	transicao = {}
	conversa = {}
	conversas_npc = []
	previa_construcao = {}
	baloes.clear()
	numeros.clear()
	avisos_tela.clear()
	marcas.clear()
	sons.clear()
	historico = []
	contagens = {}
	missoes = {}
	conversas_feitas = []
	mundos_guardados = {}
	pedido_mundo = {}
	mundo = _nova_entidade(CowProjeto.MUNDO, {}, "Mundo")


## Depois que as propriedades de uma entidade carregada entram: põe ela nos índices.
func _depois_de_carregar(e: CowEntidade) -> void:
	mudados[e.id] = true
	if e.props.get("posicao") is Vector3:
		_espaco_por(e)
		if not regioes.is_empty():
			var d := {}
			for nm: String in CowRegiao.em(regioes, Vector2(e.props["posicao"].x, e.props["posicao"].z), e.props["posicao"].y):
				d[Catalogo.simples(nm)] = true
			_dentro[e.id] = d
			var dd := {}
			for nm2: String in d:
				dd[nm2] = tempo
			_entrou_em[e.id] = dd
	_ver_solido(e)
	if e.props.get("velocidade") is Vector3 and (e.props["velocidade"] as Vector3).length() > 0.0001:
		_moveis[e.id] = e


# --- mentes ------------------------------------------------------------------------

func mente_do_modelo(modelo: String) -> Dictionary:
	if not _mente_cache.has(modelo):
		_mente_cache[modelo] = projeto.mente_de(modelo)
	return _mente_cache[modelo]


func mente_do(e: CowEntidade) -> Dictionary:
	return mente_do_modelo(e.modelo)


# --- cenas -------------------------------------------------------------------------

## Começa uma cena. A câmera e os personagens passam a obedecer a linha do tempo dela.
func tocar_cena(nome: String) -> bool:
	var c := CowCena.achar(projeto.cenas, nome)
	if c.is_empty():
		avisar("Tocar cena: não achei a cena \"%s\"." % nome)
		return false
	var seg: Variant = camera.get("seguir")
	var alvo := Vector3.ZERO
	if seg is CowEntidade and (seg as CowEntidade).viva:
		alvo = (seg as CowEntidade).props.get("posicao", Vector3.ZERO)
	cena = {"id": str(c["id"]), "inicio": tempo, "pausado": -1.0, "pausas": 0.0, "feitas": {}, "andando": {},
		"camera0": {"alvo": alvo, "zoom": float(camera.get("zoom", 14.0)), "giro": float(camera.get("giro", 45.0))}}
	return true


func em_cena() -> bool:
	return not cena.is_empty()


## Segundos dentro da cena (sem contar o tempo parado esperando uma conversa).
func tempo_cena() -> float:
	if cena.is_empty():
		return 0.0
	var parado := 0.0
	if float(cena["pausado"]) >= 0.0:
		parado = tempo - float(cena["pausado"])
	return tempo - float(cena["inicio"]) - float(cena["pausas"]) - parado


func _ator(nome: String) -> CowEntidade:
	if nome == "" or nome == "jogador":
		var s: Variant = camera.get("seguir")
		return s if s is CowEntidade and (s as CowEntidade).viva else null
	return achar_nome(nome)


## A câmera da cena agora ({"alvo", "zoom", "giro"}), ou vazio se a cena não mexe nela.
func camera_da_cena() -> Dictionary:
	if cena.is_empty():
		return {}
	var c: Dictionary = projeto.cenas.get(cena["id"], {})
	return CowCena.camera_em(c, tempo_cena(), cena["camera0"], func(n: String) -> Variant:
		var e := _ator(n)
		return e.props.get("posicao") if e else null)


func _passo_cena() -> void:
	if cena.is_empty():
		return
	var c: Dictionary = projeto.cenas.get(cena["id"], {})
	if c.is_empty():
		cena = {}
		return
	# esperando uma conversa acabar
	if float(cena["pausado"]) >= 0.0:
		if not conversa.is_empty():
			return
		var volta := conversa_acabou if conversa_acabou >= float(cena["pausado"]) else tempo
		cena["pausas"] = float(cena["pausas"]) + volta - float(cena["pausado"])
		cena["pausado"] = -1.0
	var e := tempo_cena()
	var acoes: Array = c.get("acoes", [])
	for i in acoes.size():
		var a: Dictionary = acoes[i]
		if cena["feitas"].has(i) or float(a["t"]) > e:
			continue
		cena["feitas"][i] = true
		_fazer_acao(a, i)
		if float(cena["pausado"]) >= 0.0:
			return
	# quem está andando anda
	for i: int in cena["andando"].keys():
		var an: Array = cena["andando"][i]
		var ent: CowEntidade = an[0]
		if not ent.viva:
			cena["andando"].erase(i)
			continue
		var u := 1.0 if float(an[4]) <= 0.0 else clampf((e - float(an[3])) / float(an[4]), 0.0, 1.0)
		mudar(ent, "posicao", (an[1] as Vector3).lerp(an[2], u))
		if u >= 1.0:
			cena["andando"].erase(i)
			if str(an[5]) != "":
				parar_animacao(ent, str(an[5]), 0.2)
	if e >= float(c.get("duracao", 0.0)) and cena["andando"].is_empty():
		_fim_cena(str(c.get("nome", "")))


func _fazer_acao(a: Dictionary, i: int) -> void:
	var ent := _ator(str(a.get("quem", "")))
	match str(a["tipo"]):
		"andar":
			if ent:
				var de: Vector3 = ent.props.get("posicao", Vector3.ZERO)
				var para := CowCena.vetor(a.get("destino"))
				var dur := de.distance_to(para) / maxf(float(a.get("velocidade", 3.0)), 0.1)
				var d := para - de
				if Vector2(d.x, d.z).length() > 0.01:
					mudar(ent, "giro", rad_to_deg(atan2(d.x, d.z)))
				var anim := str(a.get("animacao", ""))
				if anim != "":
					tocar_animacao(ent, anim, -1.0, true)
				cena["andando"][i] = [ent, de, para, float(a["t"]), dur, anim]
		"por":
			if ent:
				mudar(ent, "posicao", CowCena.vetor(a.get("onde")))
				mudar(ent, "giro", float(a.get("giro", 0.0)))
		"virar":
			if ent:
				mudar(ent, "giro", float(a.get("giro", 0.0)))
		"animacao":
			if ent:
				tocar_animacao(ent, str(a.get("animacao", "")))
		"falar":
			if ent:
				baloes.append({"ent": ent, "texto": str(a.get("texto", "")), "ate": tempo + float(a.get("segundos", 3.0))})
		"som":
			pedir_som(str(a.get("som", "")), ent if str(a.get("quem", "")) != "" else null)
		"musica":
			musica = {"id": str(CowMusica.achar(projeto.musicas, str(a.get("musica", ""))).get("id", "")), "desde": tempo, "trans": float(a.get("segundos", 1.0))}
		"efeito":
			var pedido := {"efeito": str(a.get("efeito", "")), "duracao": 0.0, "seguir": false}
			if ent and str(a.get("quem", "")) != "":
				pedido["entidade"] = ent
				pedido["ponto"] = ent.props.get("posicao", Vector3.ZERO)
			else:
				pedido["ponto"] = CowCena.vetor(a.get("onde"))
			visuais.append(pedido)
		"legenda":
			legenda = {"texto": str(a.get("texto", "")), "ate": tempo + float(a.get("segundos", 3.0))}
		"transicao":
			transicao = {"tipo": str(a.get("tipo_transicao", "escurecer")), "cor": str(a.get("cor", "preto")), "de": tempo, "dur": maxf(float(a.get("segundos", 1.0)), 0.01)}
		"evento":
			emitir(str(a.get("evento", "")))
		"conversa":
			var cv: Dictionary = projeto.conversas.get(str(a.get("conversa", "")), {})
			if cv.is_empty():
				for k: String in projeto.conversas:
					if Catalogo.simples(str(projeto.conversas[k].get("nome", ""))) == Catalogo.simples(str(a.get("conversa", ""))):
						cv = projeto.conversas[k]
			if not cv.is_empty():
				CowConversa.comecar(self, cv, ent if ent else mundo, _ator("jogador"))
				cena["pausado"] = tempo


## Pula ou para a cena. Pulando, quem ia andar ou ser posto chega direto ao lugar final.
func parar_cena(pular := false) -> void:
	if cena.is_empty():
		return
	var c: Dictionary = projeto.cenas.get(cena["id"], {})
	if pular:
		var acoes: Array = c.get("acoes", [])
		for i in acoes.size():
			var a: Dictionary = acoes[i]
			var ent := _ator(str(a.get("quem", "")))
			if ent == null:
				continue
			match str(a["tipo"]):
				"andar":
					if not cena["feitas"].has(i) or cena["andando"].has(i):
						mudar(ent, "posicao", CowCena.vetor(a.get("destino")))
				"por":
					if not cena["feitas"].has(i):
						mudar(ent, "posicao", CowCena.vetor(a.get("onde")))
		for an: Array in cena["andando"].values():
			if str(an[5]) != "":
				parar_animacao(an[0], str(an[5]), 0.2)
		if not conversa.is_empty():
			conversa = {}
		legenda = {}
	_fim_cena(str(c.get("nome", "")))


func _fim_cena(nome: String) -> void:
	cena = {}
	if _globais.has("_fim_cena"):
		_fila.append(["_fim_cena", {"cena": nome}, null, _geracao + 1])


# --- som ---------------------------------------------------------------------------

## Pede para tocar um som (no lugar da entidade, ou de um ponto, ou sem lugar).
func pedir_som(nome: String, e: CowEntidade = null, ponto: Variant = null, volume := 1.0, tom := 0.0) -> void:
	var r := {"som": nome, "volume": volume, "tom": tom}
	if e != null and e != mundo:
		r["entidade"] = e
	elif ponto is Vector3:
		r["ponto"] = ponto
	sons.append(r)
	if sons.size() > 200:
		sons.pop_front()


# --- animação ----------------------------------------------------------------------

## Toca uma animação na entidade. vel <= 0: a da animação; repetir null: o que a animação diz.
## As marcas da linha do tempo viram o evento "Ao chegar na marca"; o fim, "Ao terminar a animação".
func tocar_animacao(e: CowEntidade, nome: String, vel := -1.0, repetir: Variant = null, trans := -1.0, auto := false) -> bool:
	if e == null or not e.viva:
		return false
	var anim := projeto.resolver_animacao(nome)
	if anim.is_empty():
		avisar("Tocar animação: não achei a animação \"%s\" (veja o espaço Animação)." % nome)
		return false
	var ent := CowAnimacao.tocar(e.anim, anim, tempo, vel, repetir, trans, auto)
	_animados[e.id] = e
	_agendar_ciclo(e, ent, anim, 0.0)
	return true


func parar_animacao(e: CowEntidade, nome: String, trans := 0.2) -> void:
	if e == null or e.anim.is_empty():
		return
	var id := ""
	if nome != "":
		id = str(projeto.resolver_animacao(nome).get("id", nome))
	CowAnimacao.parar(e.anim, id, tempo, trans)


## Muda a velocidade de uma animação tocando, sem pular: ela continua de onde está.
func velocidade_animacao(e: CowEntidade, nome: String, vel: float) -> void:
	if e == null:
		return
	var anim := projeto.resolver_animacao(nome)
	var ent := CowAnimacao.tocando(e.anim, str(anim.get("id", "")))
	if ent.is_empty():
		return
	vel = maxf(vel, 0.01)
	var corrido := (tempo - float(ent["inicio"])) * float(ent["vel"])
	ent["inicio"] = tempo - corrido / vel
	ent["vel"] = vel
	e.anim["_n"] = int(e.anim.get("_n", 0)) + 1
	ent["n"] = e.anim["_n"]
	var dur := maxf(float(anim.get("duracao", 1.0)), 0.001)
	_agendar_ciclo(e, ent, anim, CowAnimacao.tempo_de(ent, dur, tempo))


## Marca as marcas que faltam neste ciclo (a partir do instante t_de) e o fim do ciclo.
func _agendar_ciclo(e: CowEntidade, ent: Dictionary, anim: Dictionary, t_de: float) -> void:
	var dur := maxf(float(anim.get("duracao", 1.0)), 0.001)
	var vel := float(ent["vel"])
	var n: int = ent["n"]
	var inicio := tempo - t_de / vel
	var ate := dur if bool(ent["repetir"]) else dur + 0.0001
	var aid := str(anim.get("id", ""))
	# sem funções guardadas (elas prenderiam o sim nele mesmo): tipo 4 = marca ou fim de ciclo
	for m: Dictionary in CowAnimacao.marcas_entre(anim, t_de, ate):
		_agendar(maxf(inicio + float(m["t"]) / vel, tempo), 4, e, n, aid, str(m["nome"]))
	_agendar(maxf(inicio + dur / vel, tempo), 4, e, n, aid, "")


func _entrada(e: CowEntidade, n: int) -> Dictionary:
	for o: Dictionary in e.anim.get("tocando", []):
		if int(o["n"]) == n and float(o["sai_em"]) < 0.0:
			return o
	return {}


func _marca(e: CowEntidade, n: int, anim: Dictionary, nome: String) -> void:
	if not e.viva or _entrada(e, n).is_empty():
		return
	for m: Dictionary in anim.get("marcas", []):
		if str(m["nome"]) == nome and str(m.get("som", "")) != "":
			pedir_som(str(m["som"]), e)
			break
	var k := "marca:" + Catalogo.simples(nome)
	if e.ouvintes.has(k):
		_fila.append([k, {"animação": str(anim.get("nome", "")), "marca": nome}, e, _geracao + 1])


func _fim_ciclo(e: CowEntidade, n: int, anim: Dictionary) -> void:
	if not e.viva:
		return
	var ent := _entrada(e, n)
	if ent.is_empty():
		return
	if bool(ent["repetir"]):
		_agendar_ciclo(e, ent, anim, 0.0)
		return
	if not bool(anim.get("segurar", false)):
		ent["sai_em"] = tempo + maxf(float(ent["trans"]), 0.0)
		ent.erase("corte")
	else:
		ent["n"] = -1  # fica parada no último quadro, mas já não é "tocando"
		ent["sai_em"] = -2.0
	if e.ouvintes.has("_fim_anim"):
		_fila.append(["_fim_anim", {"animação": str(anim.get("nome", ""))}, e, _geracao + 1])


## Os movimentos automáticos do modelo (o mais específico na herança que tiver algum).
func movimentos(modelo: String) -> Array:
	if _movs_cache.has(modelo):
		return _movs_cache[modelo]
	var r: Array = []
	for m: Dictionary in projeto.cadeia(modelo):
		var l: Array = m.get("movimentos", [])
		if not l.is_empty():
			r = l
	_movs_cache[modelo] = r
	return r


func _passo_animacoes(dt: float) -> void:
	if gerando:
		return
	for e: CowEntidade in _auto.values():
		if e.viva:
			_movimento_automatico(e, dt)
	for id in _animados.keys():
		var e: CowEntidade = _animados[id]
		if not e.viva:
			_animados.erase(id)
			continue
		CowAnimacao.limpar(e.anim, tempo)
		var lista: Array = e.anim.get("tocando", [])
		if lista.is_empty() and e.anim.get("extra", {}).is_empty():
			_animados.erase(id)
			continue
		# faixas de propriedades (luz que pisca, tamanho que pulsa): mudam a entidade de verdade
		var com_props := false
		for o: Dictionary in lista:
			for f: Dictionary in projeto.animacoes.get(o["anim"], {}).get("faixas", []):
				if str(f["alvo"]) == "prop":
					com_props = true
					break
		if com_props:
			CowAnimacao.contexto = {"sim": self, "e": e}
			var pr: Dictionary = CowAnimacao.pose(projeto.animacoes, e.anim, tempo)["props"]
			CowAnimacao.contexto = {}
			for k: String in pr:
				var v: Variant = pr[k]
				var antes: Variant = e.props.get(k)
				if v is float and antes is float and absf(float(v) - float(antes)) < 0.0001:
					continue
				mudar(e, k, v)


func _movimento_automatico(e: CowEntidade, dt: float) -> void:
	var pos: Variant = e.props.get("posicao")
	var r := float(e.anim.get("_rapidez", 0.0))
	if pos is Vector3 and dt > 0.0:
		var antes: Variant = e.anim.get("_pos")
		if antes is Vector3:
			var d := Vector2(pos.x - antes.x, pos.z - antes.z).length() / dt
			r = lerpf(r, d, 1.0 - exp(-12.0 * dt))
		e.anim["_pos"] = pos
	e.anim["_rapidez"] = r
	var escolhida := ""
	for regra: Dictionary in movimentos(e.modelo):
		if _regra_vale(e, regra, r, pos):
			escolhida = str(regra.get("animacao", ""))
			break
	var anim := projeto.resolver_animacao(escolhida)
	var id := str(anim.get("id", ""))
	var atual := str(e.anim.get("_auto_id", ""))
	if id == "":
		if atual != "":
			CowAnimacao.parar(e.anim, atual, tempo, 0.25)
			e.anim["_auto_id"] = ""
		return
	if id == atual and not CowAnimacao.tocando(e.anim, id).is_empty():
		return
	# a camada está ocupada por uma animação pedida pela lógica (um golpe): espera ela acabar
	var camada := int(anim.get("camada", 0))
	for o: Dictionary in e.anim.get("tocando", []):
		if int(o["camada"]) == camada and not bool(o["auto"]) and float(o["sai_em"]) < 0.0:
			return
	if atual != "" and atual != id:
		CowAnimacao.parar(e.anim, atual, tempo, float(anim.get("transicao", 0.2)))
	e.anim["_auto_id"] = id
	tocar_animacao(e, id, -1.0, null, -1.0, true)


func _regra_vale(e: CowEntidade, regra: Dictionary, rapidez: float, pos: Variant) -> bool:
	var lim := float(regra.get("rapidez", 0.3))
	match str(regra.get("quando", "sempre")):
		"andando":
			return rapidez > lim
		"parado":
			return rapidez <= lim
		"no ar":
			return pos is Vector3 and (pos as Vector3).y > 0.05
		"no chão":
			return not (pos is Vector3) or (pos as Vector3).y <= 0.05
		"propriedade":
			return CowOps.comparar(ler(e, str(regra.get("prop", ""))), str(regra.get("comparacao", "=")), regra.get("valor", 0.0))
	return true


# --- salvar a partida --------------------------------------------------------------

## O estado do jogo (entidades, propriedades, tempo). Esperas em andamento não são guardadas.
func salvar_estado() -> Dictionary:
	var ents := []
	for e: CowEntidade in [mundo] + entidades.values():
		ents.append({"id": e.id, "modelo": e.modelo, "nome": e.nome, "props": CowTipos.para_json(e.props), "feitos": e.feitos.keys()})
	return {"formato": 1, "tempo": tempo, "proximo_id": _proximo_id, "semente": rng.seed, "estado_rng": rng.state, "entidades": ents}


static func carregar_estado(p: CowProjeto, d: Dictionary) -> CowSim:
	var s := CowSim.new(p)
	s.tempo = float(d.get("tempo", 0.0))
	s.rng.seed = int(d.get("semente", 1))
	s.rng.state = int(d.get("estado_rng", s.rng.state))
	var cruas := {}
	for x: Dictionary in d.get("entidades", []):
		var e: CowEntidade = s.mundo if int(x["id"]) == 0 else CowEntidade.new()
		e.id = int(x["id"])
		e.modelo = str(x["modelo"])
		e.nome = str(x.get("nome", ""))
		for f in x.get("feitos", []):
			e.feitos[f] = true
		cruas[e.id] = x.get("props", {})
		if e.id != 0:
			s.entidades[e.id] = e
			if not s._por_modelo.has(e.modelo):
				s._por_modelo[e.modelo] = {}
			s._por_modelo[e.modelo][e.id] = e
	var achar_ := func(id: int) -> CowEntidade: return s.achar(id)
	for id in cruas:
		var e: CowEntidade = s.achar(id)
		e.props = CowTipos.de_json(cruas[id], achar_)
	s.mundo.ouvintes.clear()
	s._globais.clear()
	s._baldes.clear()
	s._chaves.clear()
	for e: CowEntidade in [s.mundo] + s.entidades.values():
		s._ligar_ouvintes(e)
		if e.props.get("posicao") is Vector3:
			s._espaco_por(e)
		if e.id != 0 and not s.movimentos(e.modelo).is_empty():
			s._auto[e.id] = e
	s._proximo_id = int(d.get("proximo_id", s._proximo_id))
	s._calendario(true)
	return s
