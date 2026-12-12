class_name CowTela
## Telas e interfaces do jogo (HUD, menus, inventários, janelas). Uma tela é uma lista de
## elementos (texto, barra, botão, painel, grade, letras) com posição presa a um canto da tela,
## tamanho, cores e o que cada um mostra. Nada aqui é fixo: a barra de vida é só uma barra ligada à
## propriedade "vida" de quem você escolher.
##
## Tela: {"id", "nome", "camada" (ordem; maior fica na frente), "comeca_aberta", "bloqueia" (cliques não
##        passam para o jogo), "elementos": [elemento],
##        "no_mundo": {"ligado", "modelo", "altura", "distancia", "tam": [w, h]}}
## Uma tela "no mundo" é desenhada em cima de cada entidade do modelo (vida em cima da cabeça, nome,
## ícone de missão), dentro de uma caixa do tamanho "tam"; "De quem" = "ela" lê a própria entidade.
## A tela da conversa (projeto.conversa_tela, ou "tela" de uma conversa): uma tela comum que aparece
## durante a conversa, com {falante} e {fala} nos textos ("digitar": letras por segundo, "som_letra"), um
## elemento "respostas" ({n} e {resposta}; "destaque" quando o mouse está em cima) e "Quem está falando"
## para ligar retrato e barras em quem fala.
## Elemento: {"id", "tipo", "ancora", "pos": [x, y], "tam": [w, h], "texto", "cor": "#rrggbb", "fundo",
##            "borda", "fonte", "alinhar", "liga": {"quem", "nome", "propriedade", "maximo"},
##            "quando": {"modo", "propriedade", "comparacao", "valor", "segundos"},
##            "clique": {"acao": "evento"|"abrir"|"fechar"|"alternar", "alvo"}}
##
## Componentes (projeto.componentes): um conjunto de elementos feito uma vez e usado em muitas telas.
## {"id", "nome", "e_componente": true, "tam": [w, h], "elementos": [elemento], "parametros": [{"nome", "padrao"}]}
## Os elementos se arrumam dentro da caixa "tam". Um elemento "componente" numa tela ({"componente": id,
## "valores": {parâmetro: valor}}) desenha o componente na caixa dele (maior = tudo maior; as âncoras seguram
## os cantos). "[parâmetro]" em qualquer texto dos elementos (texto, propriedade, evento, cor) vira o valor.
## "De quem" = "componente" lê a entidade que o elemento componente mostra. Uma grade pode usar um
## componente como casa ("celula"): cada casa ganha [item], [icone], [qtd], [posição] e [vazio].

const TIPOS := {
	"texto": {"nome": "Texto", "tam": [260, 40], "texto": "Texto"},
	"barra": {"nome": "Barra", "tam": [260, 26], "texto": ""},
	"botao": {"nome": "Botão", "tam": [180, 48], "texto": "Botão"},
	"painel": {"nome": "Painel", "tam": [360, 240], "texto": ""},
	"grade": {"nome": "Grade (slots)", "tam": [300, 120], "texto": ""},
	"letras": {"nome": "Letras (ASCII)", "tam": [120, 60], "texto": "@"},
	"respostas": {"nome": "Respostas da conversa", "tam": [900, 170], "texto": "{n}.  {resposta}"},
	"componente": {"nome": "Componente", "tam": [200, 80], "texto": ""},
	"efeito": {"nome": "Efeito (partículas)", "tam": [160, 160], "texto": ""},
	"mapa": {"nome": "Mapa (se desenha sozinho)", "tam": [240, 240], "texto": ""},
	"camera": {"nome": "Visão de câmera (outra câmera)", "tam": [320, 200], "texto": ""},
	"turnos": {"nome": "Ordem dos turnos", "tam": [560, 64], "texto": ""},
	"seletor": {"nome": "Seletor (escolher: corpo, raça, cor, classe...)", "tam": [420, 70], "texto": "Classe"},
	"contador": {"nome": "Atributo com pontos (− valor +)", "tam": [380, 44], "texto": "Força"},
	"campo": {"nome": "Campo de texto (nome)", "tam": [420, 50], "texto": "Nome"},
	"tabela": {"nome": "Tabela (colunas)", "tam": [560, 300], "texto": ""},
}
## De onde uma tabela tira as linhas.
const FONTES_TABELA := ["lista", "modelo", "banco"]
const NOMES_FONTES_TABELA := {"lista": "Uma lista (propriedade de alguém)", "modelo": "Todas as entidades de um modelo", "banco": "Um banco de dados"}
const ANCORAS := ["topo_esq", "topo", "topo_dir", "esq", "meio", "dir", "baixo_esq", "baixo", "baixo_dir"]
const NOMES_ANCORAS := {"topo_esq": "Canto de cima, esquerda", "topo": "Em cima, no meio", "topo_dir": "Canto de cima, direita",
	"esq": "Esquerda, no meio", "meio": "No meio da tela", "dir": "Direita, no meio", "baixo_esq": "Canto de baixo, esquerda",
	"baixo": "Embaixo, no meio", "baixo_dir": "Canto de baixo, direita"}
const QUEM := ["jogador", "ela", "falante", "componente", "mundo", "nome", "modelo"]
const NOMES_QUEM := {"componente": "Quem o componente mostra (dentro de um componente)", "jogador": "Quem a câmera segue (o jogador)", "ela": "A entidade onde a tela está (tela no mundo)", "falante": "Quem está falando (na conversa)", "mundo": "O Mundo", "nome": "A entidade com o nome...", "modelo": "A primeira do modelo..."}
## Na tela da conversa: o que aparece no editor no lugar de {falante} e {fala} (no jogo é a conversa de verdade).
const EXEMPLO_CONVERSA := {"falante": "Ana", "fala": "Olá, viajante! O que te traz à vila?", "respostas": ["Procuro trabalho.", "Só estou de passagem.", "Até mais."]}
## Desenhando uma tela no mundo: a entidade dela (para "De quem" = "ela").
static var contexto: CowEntidade = null
## Desenhando um componente: a entidade que ele mostra (para "De quem" = "componente").
static var dono: CowEntidade = null
## Os nomes que uma grade dá a cada casa feita de componente.
const PARAMETROS_CASA := ["item", "icone", "qtd", "posição", "vazio"]


## Movimentos de interface: o elemento se mexe (sempre, quando um valor muda, ou quando uma
## propriedade compara: a habilidade pronta pulsando). A tela pode entrar com um movimento ao abrir.
const MOVIMENTOS := ["nenhum", "pulsar", "piscar", "tremer", "flutuar", "balançar"]
const ENTRADAS := ["nenhuma", "surgir", "deslizar", "crescer"]


static func nova(id: String, nome: String) -> Dictionary:
	return {"id": id, "nome": nome, "camada": 0.0, "comeca_aberta": true, "bloqueia": false, "elementos": [],
		"entrada": "nenhuma", "entrada_s": 0.25, "no_mundo": {"ligado": false, "modelo": "", "altura": 2.6, "distancia": 30.0, "tam": [200.0, 60.0]}}


## O tamanho da caixa de uma tela no mundo (ou ZERO se ela é uma tela comum).
static func caixa_mundo(t: Dictionary) -> Vector2:
	if bool(t.get("e_componente", false)):
		var ct: Array = t.get("tam", [200.0, 80.0])
		return Vector2(float(ct[0]), float(ct[1]))
	var nm: Dictionary = t.get("no_mundo", {})
	if not bool(nm.get("ligado", false)):
		return Vector2.ZERO
	var tm: Array = nm.get("tam", [200.0, 60.0])
	return Vector2(float(tm[0]), float(tm[1]))


## O movimento de um elemento agora: {"esc", "desl" (px da tela de 1920), "giro" (rad), "alfa"}.
static func movimento(el: Dictionary, sim: CowSim, memoria: Dictionary, agora: float) -> Dictionary:
	var r := {"esc": 1.0, "desl": Vector2.ZERO, "giro": 0.0, "alfa": 1.0}
	var m: Dictionary = el.get("mov", {})
	var tipo := str(m.get("tipo", "nenhum"))
	if tipo == "nenhum" or tipo == "":
		return r
	# a condição usa o mesmo jeito do "Quando aparece", com uma memória separada
	var cond := {"id": str(el.get("id", "")) + "#mov", "liga": el.get("liga", {}), "quando": m.get("quando", {"modo": "sempre"})}
	if sim != null and not visivel(cond, sim, memoria):
		return r
	var f := float(m.get("forca", 1.0))
	var x := agora * float(m.get("vel", 1.0)) * TAU
	match tipo:
		"pulsar":
			r["esc"] = 1.0 + 0.08 * f * (0.5 + 0.5 * sin(x * 1.5))
		"piscar":
			r["alfa"] = 1.0 - 0.6 * f * (0.5 + 0.5 * sin(x * 2.0))
		"tremer":
			r["desl"] = Vector2(sin(agora * 53.0), cos(agora * 41.0)) * 4.0 * f
		"flutuar":
			r["desl"] = Vector2(0, sin(x * 0.5) * 8.0 * f)
		"balançar":
			r["giro"] = sin(x) * 0.08 * f
	return r


static func elemento(tipo: String, id: String) -> Dictionary:
	var t: Dictionary = TIPOS.get(tipo, TIPOS["texto"])
	var e := {"id": id, "tipo": tipo, "ancora": "topo_esq", "pos": [40.0, 40.0], "tam": (t["tam"] as Array).duplicate(), "texto": t["texto"],
		"cor": "#f2efe6", "fundo": "#00000000", "borda": "#00000000", "fonte": 22.0, "alinhar": "esquerda",
		"liga": {"quem": "jogador", "nome": "", "propriedade": "", "maximo": "100"},
		"quando": {"modo": "sempre", "propriedade": "", "comparacao": ">", "valor": 0.0, "segundos": 3.0},
		"clique": {"acao": "", "alvo": ""}}
	match tipo:
		"barra":
			e["cor"] = "#d9534f"
			e["fundo"] = "#000000aa"
			e["borda"] = "#ffffff55"
		"botao":
			e["fundo"] = "#2b3530"
			e["borda"] = "#f2b84b"
			e["alinhar"] = "meio"
		"painel":
			e["fundo"] = "#141716dd"
			e["borda"] = "#f2b84b66"
		"grade":
			e["fundo"] = "#141716cc"
			e["borda"] = "#ffffff44"
			e["colunas"] = 6.0
			e["slot"] = 48.0
		"letras":
			e["fonte"] = 48.0
			e["cor"] = "#f2b84b"
		"respostas":
			e["cor"] = "#d9d9cc"
			e["destaque"] = "#f2b84b"
			e["continuar"] = "continuar ▸"
		"seletor":
			e["aplica"] = "propriedade"
			e["alvo"] = "classe"
			e["modo"] = "setas"
			e["opcoes"] = "Guerreiro\nMago\nLadino"
			e["cor"] = "#d9d9cc"
			e["destaque"] = "#f2b84b"
			e["fundo"] = "#00000088"
			e["fonte"] = 20.0
		"contador":
			e["alvo"] = "forca"
			e["minimo"] = 1.0
			e["maximo"] = 10.0
			e["pontos"] = "pontos_livres"
			e["cor"] = "#d9d9cc"
			e["destaque"] = "#f2b84b"
			e["fundo"] = "#00000088"
			e["fonte"] = 20.0
		"campo":
			e["alvo"] = "nome"
			e["maximo"] = 20.0
			e["cor"] = "#ffffff"
			e["destaque"] = "#f2b84b"
			e["fundo"] = "#000000aa"
			e["borda"] = "#ffffff55"
			e["fonte"] = 22.0
		"turnos":
			e["fila"] = "Combate"
			e["cor"] = "#d9d9cc"
			e["destaque"] = "#f2b84b"
			e["fundo"] = "#000000aa"
			e["fonte"] = 18.0
		"camera":
			e["borda"] = "#f2b84b88"
			e["camera"] = "Vista superior"
			e["quadros"] = 6.0
			e["raio"] = 30.0
			e["resolucao"] = 1.0
			e["luz"] = "leve"
	return e


## O canto de cima à esquerda do elemento numa tela de tamanho "tela".
static func posicao(el: Dictionary, tela: Vector2) -> Vector2:
	var p := Vector2(float(el["pos"][0]), float(el["pos"][1]))
	var t := Vector2(float(el["tam"][0]), float(el["tam"][1]))
	var a := str(el.get("ancora", "topo_esq"))
	var x := p.x
	var y := p.y
	if a in ["topo", "meio", "baixo"]:
		x = tela.x * 0.5 - t.x * 0.5 + p.x
	elif a in ["topo_dir", "dir", "baixo_dir"]:
		x = tela.x - t.x - p.x
	if a in ["esq", "meio", "dir"]:
		y = tela.y * 0.5 - t.y * 0.5 + p.y
	elif a in ["baixo_esq", "baixo", "baixo_dir"]:
		y = tela.y - t.y - p.y
	return Vector2(x, y)


## O contrário de posicao(): de um canto na tela para "pos" (para arrastar no editor).
static func pos_de(el: Dictionary, canto: Vector2, tela: Vector2) -> Array:
	var t := Vector2(float(el["tam"][0]), float(el["tam"][1]))
	var a := str(el.get("ancora", "topo_esq"))
	var x := canto.x
	var y := canto.y
	if a in ["topo", "meio", "baixo"]:
		x = canto.x - (tela.x * 0.5 - t.x * 0.5)
	elif a in ["topo_dir", "dir", "baixo_dir"]:
		x = tela.x - t.x - canto.x
	if a in ["esq", "meio", "dir"]:
		y = canto.y - (tela.y * 0.5 - t.y * 0.5)
	elif a in ["baixo_esq", "baixo", "baixo_dir"]:
		y = tela.y - t.y - canto.y
	return [snappedf(x, 1.0), snappedf(y, 1.0)]


## A entidade que o elemento mostra (ou null).
static func quem(el: Dictionary, sim: CowSim) -> CowEntidade:
	if sim == null:
		return null
	var l: Dictionary = el.get("liga", {})
	match str(l.get("quem", "jogador")):
		"ela":
			return contexto if contexto != null and contexto.viva else null
		"componente":
			return dono if dono != null and dono.viva else null
		"falante":
			var f: Variant = CowConversa.agora(sim).get("falante") if not sim.conversa.is_empty() else null
			return f if f is CowEntidade and (f as CowEntidade).viva else null
		"mundo":
			return sim.mundo
		"nome":
			return sim.achar_nome(str(l.get("nome", "")))
		"modelo":
			var t := sim.todas(sim.projeto.resolver_modelo(str(l.get("nome", ""))))
			return t[0] if not t.is_empty() else null
		_:
			var s: Variant = sim.camera.get("seguir")
			return s if s is CowEntidade and s.viva else null


## Troca {propriedade} pelo valor dela na entidade ("Vida: {vida}/{vida_max}").
static func preencher(texto: String, e: CowEntidade, sim: CowSim) -> String:
	if not texto.contains("{"):
		return texto
	var r := RegEx.create_from_string("\\{([^}]+)\\}")
	var saida := texto
	for m: RegExMatch in r.search_all(texto):
		var nome := m.get_string(1).strip_edges()
		var v: Variant = sim.ler(e, nome) if (e and sim) else null
		if v == null and e and nome == "nome":
			v = e.nome if e.nome != "" else str(sim.projeto.modelos.get(e.modelo, {}).get("nome", e.modelo))
		if v == null and sim:
			v = _especial(nome, sim)
		var s := ""
		if v is float:
			s = str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v
		elif v is CowEntidade:
			s = (v as CowEntidade).nome if (v as CowEntidade).nome != "" else (v as CowEntidade).modelo
		elif v != null:
			s = CowTipos.texto(v)
		saida = saida.replace(m.get_string(0), s)
	return saida


## {falante}, {fala}, {missão}, {objetivo}, {objetivos}, {missões} e {contagem nome}: o que não é propriedade.
static func _especial(nome: String, sim: CowSim) -> Variant:
	var s := Catalogo.simples(nome)
	if s.begins_with("contagem "):
		return sim.contagens.get(nome.substr(9).strip_edges(), 0.0)
	match s:
		"falante":
			return str(CowConversa.agora(sim).get("quem", "")) if not sim.conversa.is_empty() else ""
		"fala":
			return str(CowConversa.agora(sim).get("texto", "")) if not sim.conversa.is_empty() else ""
		"missao":
			return str(CowMissao.principal(sim).get("nome", ""))
		"objetivo":
			var m := CowMissao.principal(sim)
			return CowMissao.atual(sim, m) if not m.is_empty() else ""
		"objetivos":
			var m2 := CowMissao.principal(sim)
			return "\n".join(CowMissao.frases(sim, m2)) if not m2.is_empty() else ""
		"missoes":
			var r: Array = []
			for id: String in sim.missoes:
				if sim.missoes[id]["estado"] == "ativa" and sim.projeto.missoes.has(id):
					r.append(str(sim.projeto.missoes[id].get("nome", id)))
			return "\n".join(r)
	return null


## A fração (0 a 1) de uma barra: propriedade / máximo (o máximo pode ser um número ou outra propriedade).
static func fracao(el: Dictionary, sim: CowSim) -> float:
	var e := quem(el, sim)
	var l: Dictionary = el.get("liga", {})
	var nome := str(l.get("propriedade", ""))
	if e == null or nome == "":
		return 0.0
	var v: Variant = sim.ler(e, nome)
	var mx_t := str(l.get("maximo", "100"))
	var mx := float(mx_t) if mx_t.is_valid_float() else (float(sim.ler(e, mx_t)) if sim.ler(e, mx_t) is float else 100.0)
	return clampf(float(v) / mx, 0.0, 1.0) if (v is float and mx > 0.0) else 0.0


## Se o elemento aparece agora. memoria guarda, por elemento, o último valor visto e quando mudou.
static func visivel(el: Dictionary, sim: CowSim, memoria: Dictionary) -> bool:
	var q: Dictionary = el.get("quando", {})
	var modo := str(q.get("modo", "sempre"))
	if modo == "tem_texto":
		return preencher(str(el.get("texto", "")), quem(el, sim), sim).strip_edges() != ""
	if modo == "sempre" or sim == null:
		return true
	var e := quem(el, sim)
	var nome := str(q.get("propriedade", ""))
	if e == null or nome == "":
		return false
	var v: Variant = sim.ler(e, nome)
	match modo:
		"mudou":
			var k := str(el.get("id", ""))
			var m: Dictionary = memoria.get(k, {})
			if not m.has("v"):
				memoria[k] = {"v": v, "t": -INF}
				return false
			if str(m["v"]) != str(v):
				memoria[k] = {"v": v, "t": sim.tempo}
				return true
			return sim.tempo - float(m["t"]) < float(q.get("segundos", 3.0))
		"compara":
			return CowOps.comparar(v, str(q.get("comparacao", ">")), q.get("valor", 0.0))
	return true


## Os itens de uma grade: a lista da propriedade ligada. Cada item vira {"texto", "qtd", "icone"}.
## As colunas de uma tabela, do texto "Nome=nome, Vida=vida, Ouro=ouro:direita" (título=campo[:alinhar]).
static func colunas_tabela(el: Dictionary) -> Array:
	var r: Array = []
	for parte in str(el.get("colunas_tabela", "Nome=nome")).split(",", false):
		var p := parte.strip_edges()
		if p == "":
			continue
		var tit := p.get_slice("=", 0).strip_edges()
		var resto := p.get_slice("=", 1).strip_edges() if p.contains("=") else Catalogo.simples(tit)
		var campo := resto.get_slice(":", 0).strip_edges()
		var al := resto.get_slice(":", 1).strip_edges() if resto.contains(":") else ""
		r.append({"titulo": tit, "campo": campo, "alinhar": al})
	return r


## As linhas de uma tabela: [{"item": o original (entidade ou tabela), campo: valor...}].
static func linhas_tabela(el: Dictionary, sim: CowSim) -> Array:
	var brutas: Array = []
	match str(el.get("fonte_tabela", "lista")):
		"modelo":
			if sim:
				brutas = sim.todas(sim.projeto.resolver_modelo(str(el.get("modelo_tabela", ""))))
		"banco":
			var proj: CowProjeto = sim.projeto if sim else null
			if proj:
				brutas = (CowBanco.achar(proj.bancos, str(el.get("banco", ""))).get("linhas", []) as Array).duplicate()
		_:
			var e := quem(el, sim)
			var nome := str(el.get("liga", {}).get("propriedade", ""))
			if e != null and nome != "":
				var l: Variant = sim.ler(e, nome)
				if l is Array:
					brutas = l
	var r: Array = []
	for x: Variant in brutas:
		var linha := {"item": x}
		if x is CowEntidade:
			var ent := x as CowEntidade
			linha.merge(ent.props)
			for k: String in sim._esquema(ent.modelo):
				if not linha.has(k) or str(sim._esquema(ent.modelo)[k].get("calculo", "")) != "":
					linha[k] = sim.ler(ent, k)
			linha["nome"] = ent.nome if ent.nome != "" else str(sim.projeto.modelos.get(ent.modelo, {}).get("nome", ent.modelo))
			linha["modelo"] = str(sim.projeto.modelos.get(ent.modelo, {}).get("nome", ent.modelo))
		elif x is Dictionary:
			linha.merge(x)
			if not linha.has("nome") and linha.has("texto"):
				linha["nome"] = linha["texto"]
		else:
			linha["nome"] = x
		r.append(linha)
	return r


## O valor de uma célula como texto (número sem ",0" à toa).
static func texto_celula(v: Variant) -> String:
	if v is float:
		return str(int(v)) if is_equal_approx(v, round(v)) else "%.1f" % v
	if v is bool:
		return "sim" if v else "não"
	if v is CowEntidade:
		return (v as CowEntidade).nome
	if v == null:
		return ""
	return str(v)


static func itens(el: Dictionary, sim: CowSim) -> Array:
	var e := quem(el, sim)
	var nome := str(el.get("liga", {}).get("propriedade", ""))
	if e == null or nome == "":
		return []
	var l: Variant = sim.ler(e, nome)
	var r := []
	if l is Array:
		for x: Variant in l:
			if x is CowEntidade:
				var ent := x as CowEntidade
				r.append({"texto": ent.nome if ent.nome != "" else str(sim.projeto.modelos.get(ent.modelo, {}).get("nome", ent.modelo)),
					"qtd": ent.props.get("quantidade", 1.0), "icone": str(ent.props.get("icone", "")), "peca": sim.aparencia_de(ent)})
			elif x is Dictionary:
				r.append({"texto": str(x.get("nome", "")), "qtd": x.get("quantidade", x.get("qtd", 1.0)), "icone": str(x.get("icone", "")), "peca": peca_do_item(x, sim)})
			else:
				r.append({"texto": CowTipos.texto(x), "qtd": 1.0, "icone": ""})
	return r


## A peça de um item-tabela, para a foto na casinha: o campo "peca" (ou "peça"), ou a do "modelo".
static func peca_do_item(x: Dictionary, sim: CowSim) -> String:
	var p := str(x.get("peca", x.get("peça", "")))
	if p == "" and str(x.get("modelo", "")) != "" and sim:
		p = CowConstrucao.peca_de(sim.projeto, sim.projeto.resolver_modelo(str(x["modelo"])))
	return p


# --- componentes -------------------------------------------------------------------------------

static func novo_componente(id: String, nome: String, tam := Vector2(200, 80)) -> Dictionary:
	return {"id": id, "nome": nome, "e_componente": true, "tam": [tam.x, tam.y], "elementos": [], "parametros": []}


## O id de um componente pelo id ou pelo nome ("" se não existe).
static func achar_componente(projeto: CowProjeto, texto: String) -> String:
	if texto == "" or projeto == null:
		return ""
	if projeto.componentes.has(texto):
		return texto
	for k: String in projeto.componentes:
		if Catalogo.simples(str(projeto.componentes[k].get("nome", ""))) == Catalogo.simples(texto):
			return k
	return ""


## Os valores dos parâmetros de um componente usado: o padrão, o que o elemento diz, o que as regras
## mudaram no jogo ("sobre") e o que a grade dá a cada casa ("extra").
static func valores(inst: Dictionary, comp: Dictionary, sobre := {}, extra := {}) -> Dictionary:
	var v := {}
	for pr: Dictionary in comp.get("parametros", []):
		v[str(pr.get("nome", ""))] = str(pr.get("padrao", ""))
	var dados: Dictionary = inst.get("valores", {})
	for k: String in dados:
		v[k] = str(dados[k])
	for k2: String in sobre:
		v[k2] = str(sobre[k2])
	for k3: String in extra:
		v[k3] = str(extra[k3])
	v.erase("")
	return v


## Uma cópia do elemento com "[parâmetro]" trocado pelo valor em todos os textos dele.
static func com_parametros(el: Dictionary, vals: Dictionary) -> Dictionary:
	if vals.is_empty():
		return el.duplicate()
	return _trocar_par(el, vals)


static func _trocar_par(x: Variant, vals: Dictionary) -> Variant:
	if x is String:
		var s: String = x
		if not s.contains("["):
			return s
		for k: String in vals:
			s = s.replace("[" + k + "]", str(vals[k]))
		return s
	if x is Dictionary:
		var d := {}
		for k2: Variant in x:
			d[k2] = _trocar_par(x[k2], vals)
		return d
	if x is Array:
		return (x as Array).map(func(y: Variant) -> Variant: return _trocar_par(y, vals))
	return x


## Os parâmetros que os elementos usam ("[nome]") e ainda não estão na lista do componente.
static func parametros_usados(comp: Dictionary) -> Array:
	var r: Array = []
	var re := RegEx.create_from_string("\\[([^\\]\\[]+)\\]")
	var ja: Array = (comp.get("parametros", []) as Array).map(func(p: Dictionary) -> String: return str(p.get("nome", "")))
	var textos: Array = []
	_textos_de(comp.get("elementos", []), textos)
	for t: String in textos:
		for m: RegExMatch in re.search_all(t):
			var n := m.get_string(1)
			if not ja.has(n) and not r.has(n) and not PARAMETROS_CASA.has(n):
				r.append(n)
	return r


static func _textos_de(x: Variant, r: Array) -> void:
	if x is String:
		if (x as String).contains("["):
			r.append(x)
	elif x is Dictionary:
		for v: Variant in (x as Dictionary).values():
			_textos_de(v, r)
	elif x is Array:
		for v2: Variant in x:
			_textos_de(v2, r)


## Faz um componente com os elementos escolhidos de uma tela: devolve [componente, elemento que o usa].
## Os elementos passam a se arrumar dentro da caixa que cerca todos eles.
static func de_elementos(els: Array, base: Vector2, id: String, nome: String) -> Array:
	var caixa := Rect2()
	for i in els.size():
		var e: Dictionary = els[i]
		var r := Rect2(posicao(e, base), Vector2(float(e["tam"][0]), float(e["tam"][1])))
		caixa = r if i == 0 else caixa.merge(r)
	var comp := novo_componente(id, nome, caixa.size)
	for e2: Dictionary in els:
		var c: Dictionary = e2.duplicate(true)
		var canto := posicao(e2, base) - caixa.position
		c["ancora"] = "topo_esq"
		c["pos"] = [snappedf(canto.x, 1.0), snappedf(canto.y, 1.0)]
		comp["elementos"].append(c)
	var inst := elemento("componente", id)
	inst["componente"] = id
	inst["valores"] = {}
	inst["tam"] = [caixa.size.x, caixa.size.y]
	inst["pos"] = [snappedf(caixa.position.x, 1.0), snappedf(caixa.position.y, 1.0)]
	return [comp, inst]


## O contrário: os elementos do componente soltos na tela, no lugar e no tamanho em que ele aparece,
## com os parâmetros já trocados.
static func soltar(inst: Dictionary, comp: Dictionary, base: Vector2) -> Array:
	var r := Rect2(posicao(inst, base), Vector2(float(inst["tam"][0]), float(inst["tam"][1])))
	var ct := Vector2(float(comp["tam"][0]), float(comp["tam"][1]))
	var s := minf(r.size.x / maxf(ct.x, 1.0), r.size.y / maxf(ct.y, 1.0))
	var dentro := r.size / maxf(s, 0.001)
	var vals := valores(inst, comp)
	var saida: Array = []
	for e: Dictionary in comp.get("elementos", []):
		var c: Dictionary = _trocar_par(e.duplicate(true), vals)
		var canto := r.position + posicao(e, dentro) * s
		c["tam"] = [snappedf(float(e["tam"][0]) * s, 1.0), snappedf(float(e["tam"][1]) * s, 1.0)]
		c["fonte"] = snappedf(float(e.get("fonte", 22.0)) * s, 0.5)
		c["ancora"] = "topo_esq"
		c["pos"] = [snappedf(canto.x, 1.0), snappedf(canto.y, 1.0)]
		if str(c.get("liga", {}).get("quem", "")) == "componente":
			c["liga"] = (inst.get("liga", {}) as Dictionary).duplicate(true)
		saida.append(c)
	return saida


## Onde um componente é usado: [[tela ou componente, nome]].
static func usos(projeto: CowProjeto, comp_id: String) -> Array:
	var r: Array = []
	var nome := str(projeto.componentes.get(comp_id, {}).get("nome", comp_id))
	for fonte: Dictionary in [projeto.telas, projeto.componentes]:
		for k: String in fonte:
			for el: Dictionary in fonte[k].get("elementos", []):
				var c := str(el.get("componente", "")) if str(el.get("tipo", "")) == "componente" else str(el.get("celula", ""))
				if c != "" and (c == comp_id or Catalogo.simples(c) == Catalogo.simples(nome)):
					r.append([k, str(fonte[k].get("nome", k))])
					break
	return r


# --- camadas de interface ---------------------------------------------------------------------
## projeto.camadas_ui: [{"nome", "comeca_visivel", "alfa"}], na ordem (a de baixo primeiro). Cada tela pode
## estar numa camada ("grupo"); dentro dela, "camada" (número) ainda decide quem fica na frente. As regras
## mostram, escondem e mudam a transparência de uma camada inteira (o HUD some na cinemática).

static func camada_de(projeto: CowProjeto, t: Dictionary) -> int:
	var g := Catalogo.simples(str(t.get("grupo", "")))
	if g == "":
		return -1
	for i in projeto.camadas_ui.size():
		if Catalogo.simples(str(projeto.camadas_ui[i].get("nome", ""))) == g:
			return i
	return -1


## A ordem de desenho de uma tela: a camada dela, depois o número.
static func ordem(projeto: CowProjeto, t: Dictionary) -> float:
	return (camada_de(projeto, t) + 1) * 100000.0 + float(t.get("camada", 0.0))


## Quanto uma tela aparece agora pela camada dela (0 = escondida, 1 = inteira).
static func alfa_camada(projeto: CowProjeto, sim: CowSim, t: Dictionary) -> float:
	var i := camada_de(projeto, t)
	if i < 0:
		return 1.0
	var c: Dictionary = projeto.camadas_ui[i]
	var base := float(c.get("alfa", 1.0)) if bool(c.get("comeca_visivel", true)) else 0.0
	if sim == null:
		return float(c.get("alfa", 1.0))
	var st: Dictionary = sim.camadas_ui.get(Catalogo.simples(str(c.get("nome", ""))), {})
	if st.is_empty():
		return base
	var de := float(st.get("de", base))
	var para := float(st.get("para", base))
	var dur := float(st.get("segundos", 0.0))
	if dur <= 0.0:
		return para
	var u := clampf((sim.tempo - float(st.get("desde", 0.0))) / dur, 0.0, 1.0)
	return lerpf(de, para, u)


# --- problemas ---------------------------------------------------------------------------------

const ESPECIAIS := ["nome", "posicao", "estado", "falante", "fala", "missao", "objetivo", "objetivos", "missoes", "n", "resposta"]

## O que parece errado numa tela, em português: [[índice do elemento (-1 = a tela), texto]].
static func problemas(projeto: CowProjeto, t: Dictionary) -> Array:
	var r: Array = []
	var props := {}
	for k: String in projeto.modelos:
		for pr: Dictionary in projeto.propriedades_de(k):
			props[Catalogo.simples(str(pr["nome"]))] = true
	var existe_prop := func(nome: String) -> bool:
		var s := Catalogo.simples(nome)
		return s == "" or props.has(s) or ESPECIAIS.has(s) or s.begins_with("contagem ") or s.begins_with("[")
	var base := caixa_mundo(t)
	if base == Vector2.ZERO:
		base = Vector2(1920, 1080)
	var e_comp := bool(t.get("e_componente", false))
	var els: Array = t.get("elementos", [])
	if els.is_empty():
		r.append([-1, "A tela está vazia."])
	for i in els.size():
		var el: Dictionary = els[i]
		var nome := "%s \"%s\"" % [str(TIPOS.get(str(el.get("tipo", "")), {}).get("nome", "Elemento")), str(el.get("id", ""))]
		var tipo := str(el.get("tipo", ""))
		var l: Dictionary = el.get("liga", {})
		var prop := str(l.get("propriedade", ""))
		if tipo in ["barra", "grade"] and prop == "":
			r.append([i, "%s não mostra nada: escolha a propriedade (O que ele mostra?)." % nome])
		elif prop != "" and not existe_prop.call(prop):
			r.append([i, "%s mostra \"%s\", mas nenhum modelo tem essa propriedade." % [nome, prop]])
		if str(l.get("quem", "")) == "modelo" and str(l.get("nome", "")) != "" and projeto.resolver_modelo(str(l["nome"])) == "":
			r.append([i, "%s lê a primeira entidade do modelo \"%s\", que não existe." % [nome, l["nome"]]])
		if str(l.get("quem", "")) == "componente" and not e_comp:
			r.append([i, "%s lê \"quem o componente mostra\", mas está numa tela (não num componente)." % nome])
		var cl: Dictionary = el.get("clique", {})
		var acao := str(cl.get("acao", ""))
		var alvo := str(cl.get("alvo", ""))
		if acao == "evento" and alvo.strip_edges() == "":
			r.append([i, "%s avisa um evento sem nome ao clicar." % nome])
		if acao in ["abrir", "alternar"] or (acao == "fechar" and alvo != ""):
			if _id_tela(projeto, alvo) == "":
				r.append([i, "%s %s a tela \"%s\", que não existe." % [nome, {"abrir": "abre", "fechar": "fecha", "alternar": "abre e fecha"}[acao], alvo]])
		if tipo == "componente" and achar_componente(projeto, str(el.get("componente", ""))) == "":
			r.append([i, "%s usa um componente que não existe mais." % nome])
		var dentro := str(el.get("dentro", ""))
		if dentro != "" and not els.any(func(e: Dictionary) -> bool: return str(e.get("id", "")) == dentro and e != el):
			r.append([i, "%s é recortado pela caixa de \"%s\", que não existe nesta tela." % [nome, dentro]])
		if tipo == "efeito" and projeto.resolver_efeito(str(el.get("efeito", ""))).is_empty():
			r.append([i, "%s não tem efeito (escolha um do espaço Efeitos)." % nome])
		if tipo == "grade" and str(el.get("celula", "")) != "" and achar_componente(projeto, str(el["celula"])) == "":
			r.append([i, "%s usa como casa um componente que não existe mais." % nome])
		var q: Dictionary = el.get("quando", {})
		if str(q.get("modo", "sempre")) in ["mudou", "compara"] and str(q.get("propriedade", "")) == "":
			r.append([i, "%s só aparece quando uma propriedade muda ou compara, mas não diz qual." % nome])
		var re := RegEx.create_from_string("\\{([^}]+)\\}")
		for m: RegExMatch in re.search_all(str(el.get("texto", ""))):
			if not existe_prop.call(m.get_string(1)):
				r.append([i, "%s escreve {%s}, mas nenhum modelo tem essa propriedade." % [nome, m.get_string(1)]])
		var pos := posicao(el, base)
		var tam := Vector2(float(el["tam"][0]), float(el["tam"][1]))
		if not Rect2(Vector2.ZERO, base).intersects(Rect2(pos, tam)):
			r.append([i, "%s está fora da tela (não aparece)." % nome])
	if not e_comp and (str(projeto.conversa_tela) == str(t.get("id", "")) or projeto.conversas.values().any(func(c: Dictionary) -> bool: return str(c.get("tela", "")) == str(t.get("id", "")))):
		if not els.any(func(e: Dictionary) -> bool: return str(e.get("texto", "")).contains("{fala}")):
			r.append([-1, "É a caixa de uma conversa, mas nenhum texto tem {fala}."])
	return r


static func _id_tela(projeto: CowProjeto, nome: String) -> String:
	if projeto.telas.has(nome):
		return nome
	for k: String in projeto.telas:
		if Catalogo.simples(str(projeto.telas[k].get("nome", ""))) == Catalogo.simples(nome):
			return k
	return ""

