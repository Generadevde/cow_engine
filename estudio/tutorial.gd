class_name CowTutorial
extends PanelContainer
## Primeiros passos e desafios: pequenos objetivos que ensinam criando de verdade.
## Cada passo só avança quando você fez a coisa no próprio Studio. Tudo é opcional.

signal acabou

var logica: CowLogica
var studio: Node  ## para olhar o jogo rodando (CowStudio)
var _desafio := -1
var _passo := 0
var _modelos_antes := {}
var _regras_antes := {}
var _novo_modelo := ""
var _nova_regra := ""
var _corpo: VBoxContainer
var _t := 0.0
var _desafios: Array = []


func _ready() -> void:
	add_theme_stylebox_override("panel", CowTema.caixa(Color("1d2420"), CowTema.AMBAR, 12, 14, 2))
	custom_minimum_size = Vector2(390, 0)
	_corpo = VBoxContainer.new()
	_corpo.custom_minimum_size.x = 360
	add_child(_corpo)
	_montar_desafios()
	_menu()


func _cabecalho(texto: String) -> void:
	var hb := HBoxContainer.new()
	_corpo.add_child(hb)
	var l := CowTema.rotulo(texto, 12, CowTema.AMBAR)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)
	if _desafio >= 0 and _passo < _passos().size():
		var pula := CowTema.botao("Pular passo", "Vai para o próximo passo sem fazer este")
		pula.pressed.connect(func() -> void:
			_passo += 1
			_mostrar())
		hb.add_child(pula)
	var fecha := CowTema.botao("✕", "Fechar. Dá para abrir de novo em Ajuda (na barra da esquerda) › Primeiros passos.")
	fecha.pressed.connect(func() -> void:
		acabou.emit()
		queue_free())
	hb.add_child(fecha)


func _limpar() -> void:
	for c in _corpo.get_children():
		_corpo.remove_child(c)
		c.queue_free()
	size = Vector2(size.x, 10)


func _menu() -> void:
	_desafio = -1
	_limpar()
	_cabecalho("PRIMEIROS PASSOS E DESAFIOS")
	var ex := CowTema.explica("Escolha um. Cada desafio ensina uma ideia que você vai usar em muitas outras criações. Nenhum é obrigatório.")
	ex.custom_minimum_size.x = 360
	_corpo.add_child(ex)
	for i in _desafios.size():
		var d: Dictionary = _desafios[i]
		var b := CowTema.botao("%d. %s" % [i + 1, d["nome"]], d["conceitos"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func() -> void: _comecar(i))
		_corpo.add_child(b)
	reset_size()


func _comecar(i: int) -> void:
	_desafio = i
	_passo = 0
	_modelos_antes = logica.projeto.modelos.duplicate()
	_regras_antes = logica.projeto.regras.duplicate()
	_novo_modelo = ""
	_nova_regra = ""
	_mostrar()


func _passos() -> Array:
	return _desafios[_desafio]["passos"] if _desafio >= 0 else []


func _mostrar() -> void:
	_limpar()
	var d: Dictionary = _desafios[_desafio]
	var ps := _passos()
	if _passo >= ps.size():
		_cabecalho("PRONTO!")
		var t := CowTema.rotulo(d["fim"], 15)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size.x = 360
		_corpo.add_child(t)
		var ex := CowTema.explica("O que você usou: " + d["conceitos"])
		ex.custom_minimum_size.x = 360
		_corpo.add_child(ex)
		var b := CowTema.botao("Outro desafio", "Volta para a lista de desafios")
		b.pressed.connect(_menu)
		_corpo.add_child(b)
		reset_size()
		return
	_cabecalho("%s · %d de %d" % [d["nome"].to_upper(), _passo + 1, ps.size()])
	var tt := CowTema.rotulo(ps[_passo][0], 16)
	tt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tt.custom_minimum_size.x = 360
	_corpo.add_child(tt)
	var tx := CowTema.rotulo(ps[_passo][1], 14, Color("d8ddd6"))
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size.x = 360
	_corpo.add_child(tx)
	reset_size()


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or _desafio < 0 or _passo >= _passos().size():
		return
	_t = 0.4
	var ok: bool = _passos()[_passo][2].call()
	if ok:
		_passo += 1
		_mostrar()


# --- ajudas para conferir o que a pessoa fez ------------------------------------------

func _modelo(nome: String) -> String:
	return logica.projeto.resolver_modelo(nome)


func _novo() -> String:
	for k in logica.projeto.modelos:
		if not _modelos_antes.has(k):
			_novo_modelo = k
			return k
	return _novo_modelo


func _regras(mid: String) -> Array:
	var r := []
	if mid == "":
		return r
	for rid in logica.projeto.regras_de(mid):
		if logica.projeto.regras.has(rid):
			r.append(logica.projeto.regras[rid])
	return r


func _nos(mid: String, op: String) -> Array:
	var r := []
	for g: CowGrafo in _regras(mid):
		for k in g.nos:
			if g.nos[k]["op"] == op:
				r.append([g, k])
	return r


func _fio(mid: String, op_de: String, op_para: String, porta_para := ">") -> bool:
	for g: CowGrafo in _regras(mid):
		for f: Array in g.fios:
			if g.nos.has(f[0]) and g.nos.has(f[2]) and g.nos[f[0]]["op"] == op_de and g.nos[f[2]]["op"] == op_para and f[3] == porta_para:
				return true
	return false


## Um fio de uma caixinha "op_de" para "op_para" (na porta) em qualquer regra do projeto.
func _fio_em_alguma(op_de: String, op_para: String, porta_para: String) -> bool:
	for g: CowGrafo in logica.projeto.regras.values():
		for f: Array in g.fios:
			if g.nos.has(f[0]) and g.nos.has(f[2]) and g.nos[f[0]]["op"] == op_de and g.nos[f[2]]["op"] == op_para and f[3] == porta_para:
				return true
	return false


func _valor(mid: String, op: String, porta: String, quer: String) -> bool:
	for x: Array in _nos(mid, op):
		var v: Variant = x[0].nos[x[1]]["v"].get(porta, "")
		if v is String and (CowBusca.sem_acento(v) == CowBusca.sem_acento(quer) or _modelo(v) == _modelo(quer) and _modelo(quer) != ""):
			return true
	return false


## O número escrito numa entrada de uma caixinha de um modelo (ou -1).
func _num(mid: String, op: String, porta: String) -> float:
	for x: Array in _nos(mid, op):
		var v: Variant = x[0].nos[x[1]]["v"].get(porta)
		if v is float or v is int:
			return float(v)
	return -1.0


func _no_lab(nome: String) -> int:
	var s: CowSim = logica.lab.sim
	return s.todas(_modelo(nome)).size() if s and _modelo(nome) != "" else 0


func _no_mundo(nome: String) -> bool:
	var mid := _modelo(nome)
	for w: Dictionary in logica.projeto.mundos.values():
		for e: Dictionary in w.get("entidades", []):
			if logica.projeto.resolver_modelo(str(e.get("modelo", ""))) == mid and e.get("props", {}).get("posicao") is Vector3:
				return true
	return false


func _aparencia(nome: String) -> bool:
	var mid := _modelo(nome)
	return mid != "" and str(logica.projeto.modelos[mid].get("aparencia", "")) != ""


## "peça|parte" de uma parte (que não seja o corpo) com cubinhos pintados, ou "".
func _parte_pintada() -> String:
	for pc: String in logica.projeto.esqueletos:
		var m := CowEsqueleto.mapa(logica.projeto.esqueletos[pc])
		for c: Vector3i in m:
			return "%s|%s" % [pc, m[c]]
	return ""


## O maior número de quadros-chave numa faixa de parte de alguma animação.
func _chaves_na_animacao() -> int:
	var n := 0
	for a: Dictionary in logica.projeto.animacoes.values():
		for f: Dictionary in a.get("faixas", []):
			if str(f["alvo"]) == "parte":
				n = maxi(n, (f.get("chaves", []) as Array).size())
	return n


## Uma peça do projeto cujo nome tem "parte" ("" se nenhuma).
func _peca_com(parte: String) -> String:
	for k: String in logica.projeto.pecas:
		if Catalogo.simples(k).contains(parte):
			return k
	return ""


## A rocha escavável de algum mundo tem uma coluna com ar entre pedras (caverna, túnel, arco).
func _rocha_com_vao() -> bool:
	for w: Dictionary in logica.projeto.mundos.values():
		for peca: String in CowRocha.pedacos(w):
			var m := CowRocha.modelo(logica.projeto, peca)
			if m == null:
				continue
			var cols := {}
			for c: Vector3i in m.cubos:
				var k := Vector2i(c.x, c.z)
				var d: Array = cols.get(k, [0, 0])
				cols[k] = [int(d[0]) + 1, maxi(int(d[1]), c.y)]
			for k2: Vector2i in cols:
				if int(cols[k2][0]) < int(cols[k2][1]) + 1:
					return true
	return false


func _jogando() -> CowSim:
	if studio and studio.get("jogar") and studio.jogar.sim:
		return studio.jogar.sim
	return null


# --- os desafios ---------------------------------------------------------------------

func _montar_desafios() -> void:
	_desafios = [
		{"nome": "Uma galinha com fome", "conceitos": "modelo (um tipo de coisa), propriedade (o que ela guarda), regra, evento (o QUANDO) e ação.",
			"fim": "Você fez sua primeira mecânica, sem escrever código. A mesma ideia faz sede, cansaço, medo, sujeira…",
			"passos": [
				["Crie um tipo de coisa", "No explorador (à esquerda), clique no + ao lado de Entidades. Um modelo é um tipo de coisa: Galinha, Lobo, Vila…", func() -> bool: return _novo() != ""],
				["Dê um nome e uma propriedade", "No inspetor (à direita), mude o nome para Galinha e aperte \"+ Propriedade\". Chame a propriedade de fome e aperte Enter.",
					func() -> bool: return logica.projeto.propriedade(_novo(), "fome").size() > 0],
				["Crie uma regra para ela", "Com a Galinha escolhida no explorador, aperte o + ao lado de Regras. A regra já nasce presa nela.", func() -> bool:
					for k in logica.projeto.regras:
						if not _regras_antes.has(k) and logica.projeto.modelos.get(_novo(), {}).get("regras", []).has(k):
							_nova_regra = k
							return true
					return false],
				["Ponha um relógio", "No quadro, aperte Espaço (ou \"+ Caixinha\"). Em \"Quando alguma coisa acontecer\", escolha \"A cada\".", func() -> bool: return not _nos(_novo(), "ev.cada").is_empty()],
				["Ponha \"Somar à propriedade\"", "Puxe a bolinha branca da direita de \"A cada\" e solte no vazio: aparecem as que encaixam, com as sugeridas em cima. Escolha \"Somar à propriedade\".", func() -> bool: return _fio(_novo(), "ev.cada", "dado.somar")],
				["Diga qual propriedade", "Na caixinha \"Somar à propriedade\", escreva fome em \"propriedade\" (ou use a setinha ▾) e aperte Enter.", func() -> bool: return _valor(_novo(), "dado.somar", "propriedade", "fome")],
				["Ponha uma no começo do jogo", "No explorador, em \"Dados e começo do jogo\", clique em \"Quem existe no começo\" e aperte \"+ Pôr no começo\". Escolha a Galinha.", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						for e: Dictionary in w.get("entidades", []):
							if logica.projeto.resolver_modelo(str(e.get("modelo", ""))) == _novo():
								return true
					return false],
				["Rode!", "Lá embaixo, aperte ↺ Recomeçar e ▶ Rodar. Abra a Galinha em \"Entidades\" e veja a fome subir. As caixinhas acendem quando rodam.", func() -> bool:
					var s: CowSim = logica.lab.sim
					if s:
						for e: CowEntidade in s.todas(_novo()):
							if CowTipos.para("num", e.props.get("fome", 0.0)) > 0.0:
								return true
					return false],
			]},
		{"nome": "A galinha procura comida", "conceitos": "encontrar (a mais perto), movimentar (ir em direção a) e o fio de valor: a entidade achada vai para o destino.",
			"fim": "A galinha anda até a comida mais perto. Troque Comida por Inimigo e a mesma regra faz um bicho perseguir. Troque \"Ir em direção a\" por \"Mover\" com a direção contrária e ele foge.",
			"passos": [
				["Crie o modelo Comida", "O + ao lado de Entidades, e mude o nome para Comida.", func() -> bool: return _modelo("comida") != ""],
				["Procure a comida mais perto", "Abra uma regra da Galinha e ponha \"A mais perto\" (em \"Encontrar alguma coisa\"). Em \"modelo\", escreva Comida.", func() -> bool: return _valor(_modelo("galinha"), "esp.mais_perto", "modelo", "comida")],
				["Ande até ela", "Ponha \"Ir em direção a\". Ligue a bolinha \"entidade\" de \"A mais perto\" na entrada \"destino\".", func() -> bool: return _fio(_modelo("galinha"), "esp.mais_perto", "esp.ir_para", "destino")],
				["Faça isso sempre", "Ligue o fio branco de um \"A cada\" (0,2 segundos é bom) até \"Ir em direção a\".", func() -> bool: return _fio(_modelo("galinha"), "ev.cada", "esp.ir_para") or _fio(_modelo("galinha"), "ev.quadro", "esp.ir_para")],
				["Dê uma aparência às duas", "Clique em cada modelo no explorador e escolha uma peça em \"Aparência\" (qualquer uma serve para testar).", func() -> bool: return _aparencia("galinha") and _aparencia("comida")],
				["Ponha as duas no mundo", "No espaço Mundo, ferramenta 4 Carimbar: carimbe uma Galinha e, longe dela, uma Comida.", func() -> bool: return _no_mundo("galinha") and _no_mundo("comida")],
				["Teste", "Aperte Testar (o botão verde lá em cima) e veja a galinha ir até a comida.", func() -> bool: return _jogando() != null and not _jogando().todas(_modelo("galinha")).is_empty()],
			]},
		{"nome": "A galinha bota ovos", "conceitos": "sorte (com chance de), criar entidade e passar um lugar (a posição de quem bota).",
			"fim": "De vez em quando nasce um ovo onde a galinha está. Com a mesma ideia: árvores soltam frutas, inimigos soltam moedas.",
			"passos": [
				["Crie o modelo Ovo", "O + ao lado de Entidades, e mude o nome para Ovo.", func() -> bool: return _modelo("ovo") != ""],
				["De vez em quando", "Numa regra da Galinha, ligue \"A cada\" (5 segundos) a \"Com chance de\" (30%).", func() -> bool: return _fio(_modelo("galinha"), "ev.cada", "ctl.chance")],
				["Nasce um ovo", "No caminho \"sim\" de \"Com chance de\", ponha \"Criar entidade\" e escreva Ovo em \"modelo\".", func() -> bool: return _fio(_modelo("galinha"), "ctl.chance", "ent.criar") and _valor(_modelo("galinha"), "ent.criar", "modelo", "ovo")],
				["Onde a galinha está", "Ponha \"Posição de\" (ela já lê de quem roda a regra) e ligue em \"posição\" de \"Criar entidade\".", func() -> bool: return _fio(_modelo("galinha"), "esp.posicao", "ent.criar", "posição")],
				["Rode", "Recomece e rode o laboratório numa velocidade alta (30×). Veja ovos aparecendo em Entidades.", func() -> bool: return _no_lab("ovo") > 0],
			]},
		{"nome": "Os ovos chocam", "conceitos": "esperar, criar e destruir; e uma regra num outro modelo (o Ovo tem a sua).",
			"fim": "O ovo espera, vira galinha e some. Com galinhas botando ovos e ovos chocando, você tem uma população que cresce sozinha.",
			"passos": [
				["Uma regra para o Ovo", "Clique no modelo Ovo e aperte o + ao lado de Regras. Ela vem com \"Ao nascer\".", func() -> bool: return not _regras(_modelo("ovo")).is_empty()],
				["Espere um pouco", "Ligue \"Ao nascer\" a \"Esperar\" (20 segundos).", func() -> bool: return _fio(_modelo("ovo"), "ev.nascer", "ctl.esperar")],
				["Nasce a galinha", "Depois de esperar, \"Criar entidade\" com modelo Galinha, e a \"Posição de\" (o ovo) em \"posição\".", func() -> bool: return _fio(_modelo("ovo"), "ctl.esperar", "ent.criar") and _valor(_modelo("ovo"), "ent.criar", "modelo", "galinha")],
				["O ovo some", "Depois de criar, ponha \"Destruir\" (sem fio, ela destrói quem roda a regra: o ovo).", func() -> bool: return _fio(_modelo("ovo"), "ent.criar", "ent.destruir")],
				["Rode", "Recomece e rode a 30×. Conte as galinhas em Entidades.", func() -> bool: return _no_lab("galinha") > 1],
			]},
		{"nome": "Uma árvore que cresce", "conceitos": "a propriedade especial \"tamanho\" muda o tamanho da aparência no mundo; máximo de uma propriedade.",
			"fim": "A árvore cresce até o máximo. Outras propriedades especiais: \"giro\" (para onde olha), \"luz\" (brilha como fogueira) e \"aparencia\" (troca a peça).",
			"passos": [
				["A propriedade tamanho", "Clique no modelo Árvore e crie a propriedade tamanho, começando com 0,3.", func() -> bool: return logica.projeto.propriedade(_modelo("arvore"), "tamanho").size() > 0],
				["Um limite", "Na propriedade tamanho, abra \"mais\" e ponha máximo 1,5.", func() -> bool: return logica.projeto.propriedade(_modelo("arvore"), "tamanho").get("max") != null],
				["Cresça com o tempo", "Numa regra da Árvore: \"A cada\" (1 segundo) ligado a \"Somar à propriedade\" tamanho 0,05.", func() -> bool: return _fio(_modelo("arvore"), "ev.cada", "dado.somar") and _valor(_modelo("arvore"), "dado.somar", "propriedade", "tamanho")],
				["Veja crescer", "Aperte Testar e espere: as árvores crescem até o máximo.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Um personagem que anda", "conceitos": "esqueleto (partes, pai, ponto de giro), quadros-chave numa linha do tempo, e animação que toca sozinha quando a entidade anda.",
			"fim": "Seu personagem anda balançando as pernas. Com marcas na linha do tempo (\"Ao chegar na marca\") dá para pôr som de passo, ou o dano no instante certo de um golpe.",
			"passos": [
				["Abra o espaço Animação", "Na barra da esquerda, clique em Arte e depois na aba Animação. Escolha a peça do personagem (em cima) e aperte \"Esqueleto\" e depois \"Criar esqueleto\".", func() -> bool: return not logica.projeto.esqueletos.is_empty()],
				["Uma perna", "Aperte \"+ Parte nova\", mude o nome para perna e pinte os cubinhos de uma perna na prévia (Pintar parte).", func() -> bool: return _parte_pintada() != ""],
				["Onde ela gira", "Ferramenta \"◎ Ponto de giro\" e clique no quadril, em cima da perna.", func() -> bool:
					var x := _parte_pintada()
					if x == "":
						return false
					var pc := x.split("|")
					var esq: Dictionary = logica.projeto.esqueletos[pc[0]]
					var pai := str(CowEsqueleto.parte(esq, pc[1]).get("pai", ""))
					return CowEsqueleto.pivo(esq, pc[1]) != CowEsqueleto.pivo(esq, pai)],
				["Uma animação", "Aperte \"Movimento\" e, no explorador, o + ao lado de Animações. Escolha a perna e mexa em \"Giro x\": um quadro-chave aparece na linha do tempo.", func() -> bool: return _chaves_na_animacao() >= 1],
				["O outro lado do passo", "Clique na régua da linha do tempo mais adiante (o tempo anda) e mexa o Giro x para o outro lado. Aperte ▶ Tocar para ver.", func() -> bool: return _chaves_na_animacao() >= 2],
				["Tocar sozinho", "Em \"Tocar sozinho no jogo\", escolha o modelo do personagem e aperte \"+ Regra\": andando → a sua animação.", func() -> bool:
					for m: Dictionary in logica.projeto.modelos.values():
						for r: Dictionary in m.get("movimentos", []):
							if not logica.projeto.resolver_animacao(str(r.get("animacao", ""))).is_empty():
								return true
					return false],
				["Teste", "Aperte Testar e ande com o personagem (W A S D).", func() -> bool:
					var s := _jogando()
					if s == null:
						return false
					for e: CowEntidade in s.entidades.values():
						if not (e.anim.get("tocando", []) as Array).is_empty():
							return true
					return false],
			]},
		{"nome": "Uma cesta de ovos", "conceitos": "itens numa lista (a cesta), guardar com limite de casas e de pilha, e uma grade na tela que mostra a lista.",
			"fim": "A galinha enche a cesta até não caber mais. Com \"Tirar item\", \"Passar item\" (do baú para o jogador) e \"Tem os ingredientes?\" você monta inventários, lojas e receitas do jeito do seu jogo.",
			"passos": [
				["Uma cesta", "Clique no modelo Galinha e crie a propriedade cesta (é nela que os ovos ficam).", func() -> bool: return logica.projeto.propriedade(_modelo("galinha"), "cesta").size() > 0],
				["Guarde de vez em quando", "Numa regra da Galinha, ligue \"A cada\" (2 segundos) a \"Guardar item\" (em \"Itens e inventários\").", func() -> bool: return _fio(_modelo("galinha"), "ev.cada", "it.guardar")],
				["O que e onde", "Em \"Guardar item\", escreva cesta em \"lista\" e Ovo em \"item\".", func() -> bool: return _valor(_modelo("galinha"), "it.guardar", "lista", "cesta") and _valor(_modelo("galinha"), "it.guardar", "item", "ovo")],
				["Um limite", "Ponha 2 em \"pilha\" e 3 em \"casas\": cabem 3 pilhas de 2 ovos.", func() -> bool: return _num(_modelo("galinha"), "it.guardar", "casas") >= 1.0 and _num(_modelo("galinha"), "it.guardar", "pilha") >= 1.0],
				["Rode", "Recomece e rode a 30×. Abra uma Galinha em Entidades e olhe a cesta encher até o limite.", func() -> bool:
					var s: CowSim = logica.lab.sim
					if s:
						for e: CowEntidade in s.todas(_modelo("galinha")):
							var c: Variant = e.props.get("cesta")
							if c is Array and (c as Array).size() >= 2:
								return true
					return false],
				["Mostre numa tela", "No espaço Telas, crie uma tela, ponha uma \"Grade (slots)\" e escolha cesta em \"Propriedade\". Em \"De quem\", escolha \"A primeira do modelo...\" e escreva Galinha.", func() -> bool:
					for t: Dictionary in logica.projeto.telas.values():
						for el: Dictionary in t.get("elementos", []):
							if str(el.get("tipo", "")) == "grade" and str(el.get("liga", {}).get("propriedade", "")) == "cesta":
								return true
					return false],
			]},
		{"nome": "O ovo com cara de ovo", "conceitos": "o ícone de um item no inventário: a foto da peça (sozinha ou do seu jeito) ou um desenho seu de 32 × 32.",
			"fim": "A casinha da cesta mostra o seu ovo. Todo item com peça ganha foto sozinho; para itens que são só tabela, ponha o campo peca com o nome da peça.",
			"passos": [
				["Uma peça de ovo", "Em Arte › Peças, desenhe um ovo (uns cubinhos brancos, redondo) e salve com o nome ovo.", func() -> bool: return _peca_com("ovo") != ""],
				["O Ovo usa a peça", "Clique no modelo Ovo no explorador e escolha a peça ovo em \"Aparência\".", func() -> bool: return _aparencia("ovo")],
				["O ícone do seu jeito", "Em Peças, com o ovo aberto, no Inspetor (à direita), em Peça, aperte \"Ícone no inventário…\" e escolha \"Foto do meu jeito\" (arraste na foto para girar) ou \"Desenho meu\" (\"Começar da foto\" ajuda). Salve a peça.", func() -> bool:
					var cam := str(logica.projeto.pecas.get(_peca_com("ovo"), ""))
					var m := Modelo.abrir(cam) if cam != "" else null
					return m != null and str(CowIcones.ajustes(m.icone)["modo"]) != "auto"],
				["Veja na cesta", "Aperte Testar com a tela da cesta aberta: cada casinha mostra o ovo.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Uma caverna no morro", "conceitos": "o chão é um mapa de alturas (não tem \"dentro\"); a rocha escavável tem: cave cavernas, túneis e arcos.",
			"fim": "Você entrou numa caverna cavada por você. Com Encher (botão direito) faz arcos e paredes que dobram por cima; com Pintar, veios de outra pedra.",
			"passos": [
				["Faça um morro", "No espaço Mundo, Esculpir › Subir: levante um morro de uns 4 metros (segure e passe o mouse).", func() -> bool:
					var t: Variant = studio.mundo.get("_terreno") if studio and studio.get("mundo") else null
					if t is CowTerreno:
						for h: float in (t as CowTerreno).alturas:
							if h >= 3.0:
								return true
					return false],
				["Vire rocha", "Selecionar área: arraste em volta do morro todo (com um pouco de chão em volta) e aperte \"Virar rocha escavável\".", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						if not CowRocha.pedacos(w).is_empty():
							return true
					return false],
				["Cave a boca", "Esculpir › Rocha escavável, modo Cavar: arraste no lado do morro, na altura do chão, até abrir um buraco que entra.", func() -> bool: return _rocha_com_vao()],
				["Entre", "Aperte Testar e ande para dentro: o teto some em volta de você. Lá dentro é escuro: um lampião ajuda.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Uma picareta", "conceitos": "cavar a rocha durante o jogo (minerar): só na partida, o save guarda; veios pintados dizem o que saiu.",
			"fim": "Você minerou. Com \"Se\" material = \"Veio de ouro\" → \"Guardar item\" vira recompensa; \"Pôr pedra\" faz muro e magia de terra.",
			"passos": [
				["Pinte um veio", "Precisa de um morro de rocha escavável (o desafio da caverna). Esculpir › Rocha escavável, modo Pintar, pedra \"Veio de ouro\": pinte uma faixa no morro.", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						for pc: String in CowRocha.pedacos(w):
							var m := CowRocha.modelo(logica.projeto, pc)
							if m and Modelo.valor(9, 6) in m.cubos.values():
								return true
					return false],
				["A regra da picareta", "Lógica, nas regras do herói: \"Ao apertar tecla\" (C) → \"Cavar a rocha\". O ponto: \"Posição de\" → \"Andar a partir de\" (direção: \"Para onde olha\", 0,9) → \"Andar a partir de\" (\"Ponto\" 0, 1, 0; 1). Raio 1.", func() -> bool: return _fio_em_alguma("ev.tecla", "ter.cavar_rocha", ">")],
				["Mostre o que saiu", "Ligue o \"material\" do Cavar a rocha no texto de um \"Aviso na tela\".", func() -> bool: return _fio_em_alguma("ter.cavar_rocha", "ui.aviso", "texto")],
				["Cave", "Testar: vá até o morro e aperte C de frente para ele. Quando acertar o veio, aparece \"Veio de ouro\".", func() -> bool: return _jogando() != null and CowRocha.jogo_mexeu()],
			]},
		{"nome": "Um mapa grande com fim", "conceitos": "mundo aberto (regiões, o \"chunk\") com limite: tamanho certo, borda de mar ou montanha, ninguém passa da beira.",
			"fim": "Seu mundo tem tamanho. Para ficar maior, aumente o limite: o que já estava feito continua lá.",
			"passos": [
				["Vire mundo aberto", "No espaço Mundo, sem nada escolhido, à direita: escolha a Região (64 m) e aperte \"Fazer este mundo aberto\".", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						if CowMundoAberto.ligado(w):
							return true
					return false],
				["Ponha o limite", "Limite do mundo › \"Com fim (tamanho fixo)\". Mude para 6 × 6 regiões e aperte \"Mudar o tamanho\".", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						if CowMundoAberto.ligado(w) and CowMundoAberto.limite_de(CowMundoAberto.config(w)).has_area():
							return true
					return false],
				["Escolha a beira", "Depois da beira: Montanhas (ou Mar, com praia).", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						if CowMundoAberto.ligado(w) and str(CowMundoAberto.config(w).get("borda", "mar")) == "montanha":
							return true
					return false],
				["Ande até a beira", "Testar e ande sempre para um lado: você para na beira e vê as montanhas do outro lado.", func() -> bool:
					var j := _jogando()
					return j != null and j.limites.has_area()],
			]},
		{"nome": "Capim alto", "conceitos": "capim de traços (folhas em pé, não letras) e capim vivo: a altura em cada lugar, no editor e pelas regras.",
			"fim": "O capim é seu: alto, cortado, crescendo. Com \"Altura do capim aqui\", um bicho pode se esconder no capim alto.",
			"passos": [
				["Ligue os traços", "Materiais › Chão de grama › Capim de traços: suba \"Capim de traços\" (ou o jeito pronto \"Capim de traços\"). No Mundo, a ferramenta Capim tem um botão que faz o mesmo.", func() -> bool: return float(Catalogo.representacao(62, "tracos")) > 0.001],
				["Corte um caminho", "Mundo › Capim › Cortar: arraste por cima da grama.", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						if str((w.get("terreno", {}) as Dictionary).get("capim", "")) != "":
							return true
					return false],
				["Capim que cresce", "Lógica, regra do Mundo: \"A cada novo dia\" → \"Mudar o capim\" (Crescer, quanto 0,1, raio 999).", func() -> bool: return _fio_em_alguma("ev.novo_dia", "ter.mudar_capim", ">")],
				["Veja", "Testar: o vento balança o capim; ande no meio dele.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Chuva de riscos", "conceitos": "partículas desenhadas como traços (riscos finos na direção em que andam) em vez de letras.",
			"fim": "A chuva agora é de riscos. Qualquer camada de qualquer efeito pode ser traço: faísca riscando, estrela cadente, flecha de luz.",
			"passos": [
				["Um efeito de traços", "Efeitos › + Efeito novo, Começar de \"Chuva em traços\" (ou, numa camada sua, Desenho: traços).", func() -> bool:
					for ef: Dictionary in logica.projeto.efeitos.values():
						for c: Dictionary in ef.get("camadas", []):
							if str(c.get("desenho", "")) == "traços":
								return true
					return false],
				["Ajuste o risco", "Na camada de traços: Comprimento (quanto do caminho o risco mostra) e Grossura (em pixels).", func() -> bool:
					for ef: Dictionary in logica.projeto.efeitos.values():
						for c: Dictionary in ef.get("camadas", []):
							if str(c.get("desenho", "")) == "traços" and (absf(float(c.get("rastro", 0.06)) - 0.06) > 0.001 and absf(float(c.get("rastro", 0.06)) - 0.05) > 0.001 or absf(float(c.get("grossura", 1.5)) - 1.5) > 0.01 and absf(float(c.get("grossura", 1.5)) - 1.3) > 0.01):
								return true
					return false],
				["Chova com ele", "Mundo › Céu e clima › o clima Chuva › Efeito: escolha o seu efeito de traços.", func() -> bool:
					var nomes: Array = []
					for ef: Dictionary in logica.projeto.efeitos.values():
						for c: Dictionary in ef.get("camadas", []):
							if str(c.get("desenho", "")) == "traços":
								nomes.append(str(ef.get("nome", "")))
					for cl: Dictionary in logica.projeto.climas.values():
						if nomes.has(str(cl.get("efeito_ar", ""))):
							return true
					return false],
				["Veja", "Testar (no Ajustes do teste, ponha o clima Chuva, ou espere ele chegar).", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Cabelo de verdade", "conceitos": "fios em traços nas peças (pelo, cabelo, barba), que acompanham a animação.",
			"fim": "Os fios andam com a parte que se mexe. Pelo curto num bicho é o jeito Pelo de traços.",
			"passos": [
				["Ligue os fios", "Materiais › Pelo (ou o material do cabelo) › jeito pronto \"Cabelo de traços\", ou suba \"Fios\" na seção Fios.", func() -> bool:
					for id in range(1, 64):
						if float(Catalogo.representacao_base(id, "fios")) > 0.0:
							return true
					return false],
				["Escolha o jeito", "Na seção Fios: Comprimento, Cair (reto ou caindo) e Bagunça. Ponha Cair perto de 0 para pelo eriçado.", func() -> bool:
					for id in range(1, 64):
						if float(Catalogo.representacao_base(id, "fios")) > 0.0 and absf(float(Catalogo.representacao_base(id, "fios_cair")) - 0.85) > 0.01 and absf(float(Catalogo.representacao_base(id, "fios_cair")) - 0.15) > 0.01:
							return true
					return false],
				["Veja andando", "Pinte a cabeça de alguém com esse material (Peças) e Testar: o cabelo vai junto quando ele anda.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Uma vila de carimbo", "conceitos": "carimbo ligado (o prefab de outros motores): as cópias acompanham o carimbo.",
			"fim": "Você mudou uma casa e as outras mudaram juntas. Para uma ser diferente, \"Soltar a cópia toda\" (ou só uma coisa).",
			"passos": [
				["Uma casa mobiliada", "Ponha uma casa e umas coisas em volta (Pôr uma coisa ou Construir). Selecionar área em volta e aperte \"Virar carimbo\".", func() -> bool: return not logica.projeto.carimbos.is_empty()],
				["Três cópias", "Na ferramenta Carimbos, clique em três lugares do mundo.", func() -> bool:
					for w: Dictionary in logica.projeto.mundos.values():
						for id: String in logica.projeto.carimbos:
							if CowCarimbo.quantas_copias(w, id) >= 3:
								return true
					return false],
				["Mude uma e mande", "Mexa numa cópia (mova uma coisa, ou ponha uma árvore dentro do contorno). Escolha uma coisa dela e, no inspetor, \"Mandar esta cópia para o carimbo\".", func() -> bool:
					for c: Dictionary in logica.projeto.carimbos.values():
						if int(c.get("versao", 0)) >= 1:
							return true
					return false],
				["Veja a vila", "As outras cópias mudaram junto. Aperte Testar e passeie.", func() -> bool: return _jogando() != null],
			]},
		{"nome": "Uma capa que balança", "conceitos": "faixa com fórmula (o movimento sai de uma conta, sem quadros-chave), camada própria e tocar sempre.",
			"fim": "A capa balança parada e levanta quando ele corre, por cima de qualquer outra animação. Mude os números: * 6 mais alto balança mais rápido, * 10 mais alto, mais largo.",
			"passos": [
				["Uma parte capa", "Em Arte › Animação › Esqueleto, crie a parte capa (ou cabelo), pinte os cubinhos dela e marque o ponto de giro nos ombros (ou na nuca).", func() -> bool:
					for pc: String in logica.projeto.esqueletos:
						var m := CowEsqueleto.mapa(logica.projeto.esqueletos[pc])
						for c: Vector3i in m:
							if Catalogo.simples(str(m[c])).contains("capa") or Catalogo.simples(str(m[c])).contains("cabelo"):
								return true
					return false],
				["A fórmula", "Movimento › + Animação nova. + Faixa: a parte capa, canal giro, tipo fórmula. Escreva sin(t * 6) * 10 + min(p.velocidade, 5) * 4 e deixe \"Quanto vai em x\" = 1. Ponha a animação numa camada só dela (1).", func() -> bool:
					for a: Dictionary in logica.projeto.animacoes.values():
						for f: Dictionary in a.get("faixas", []):
							if str(f.get("tipo", "")) == "formula" and str(f.get("formula", {}).get("texto", "")).contains("sin"):
								return true
					return false],
				["Toca sempre", "Em \"Tocar sozinho no jogo\", o modelo do personagem: + Regra, sempre → a animação da capa.", func() -> bool:
					for m2: Dictionary in logica.projeto.modelos.values():
						for r: Dictionary in m2.get("movimentos", []):
							if str(r.get("quando", "")) == "sempre":
								var a2 := logica.projeto.resolver_animacao(str(r.get("animacao", "")))
								for f2: Dictionary in a2.get("faixas", []):
									if str(f2.get("tipo", "")) == "formula":
										return true
					return false],
				["Teste", "Aperte Testar: parado ela balança devagar; correndo, levanta.", func() -> bool: return _jogando() != null],
			]},
	]
