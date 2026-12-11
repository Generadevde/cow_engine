class_name CowIntencoes
extends PanelContainer
## A pesquisa do alto ("O que você quer fazer?"): você escreve com as suas palavras ("criar um ataque",
## "fazer um NPC andar", "colocar uma condição", "criar uma porta", "mostrar uma barra de vida") e ela
## mostra o que fazer: ações prontas, coisas do projeto, caixinhas e páginas do Manual. Enter faz a
## primeira; as setas escolhem.

const MAX := 14

var studio: CowStudio
var _campo: LineEdit
var _lista: ItemList
var _acoes: Array = []  ## Callable de cada linha


## [palavras separadas por |, título, onde/como, ação (recebe o Studio)]
static func pedidos() -> Array:
	return [
		["criar ataque|ataque|golpe|poder|magia|habilidade|feitico|espada|tiro|arma|bola de fogo", "Criar um ataque ou poder", "Lógica › Poder: um formulário (dano, alcance, recarga, efeitos) que vira caixinhas",
			func(s: CowStudio) -> void: (s.recursos.novos("poderes")[0][1] as Callable).call()],
		["npc andar|fazer andar|andar ate|ir ate|caminhar|andar sozinho|seguir|perseguir|ir para", "Fazer uma entidade andar até um lugar", "Lógica: caixinha \"Caminhar até\" (desvia do que está no caminho)",
			func(s: CowStudio) -> void: CowIntencoes.por_caixinha(s, "esp.caminhar")],
		["npc andar|vagar|passear|rotina|necessidade|fome|dormir|decidir sozinho|inteligencia|pensar|comportamento", "Dar uma mente: decidir sozinho o que fazer", "IA: uma mente nova (necessidades, personalidade, comportamentos)",
			func(s: CowStudio) -> void: (s.recursos.novos("mentes")[0][1] as Callable).call()],
		["condicao|colocar uma condicao|decidir|comparar|verificar|se ele|se a|se o|caso", "Colocar uma condição (SE)", "Lógica: caixinha \"Se\" (segue por sim ou por não)",
			func(s: CowStudio) -> void: CowIntencoes.por_caixinha(s, "ctl.se")],
		["repetir|varias vezes|para cada|enquanto|loop", "Repetir uma ação", "Lógica: caixinha \"Repetir\"",
			func(s: CowStudio) -> void: CowIntencoes.por_caixinha(s, "ctl.repetir")],
		["porta|criar uma porta", "Construir uma porta", "Mundo › Construir › Porta: clique numa parede",
			func(s: CowStudio) -> void: CowIntencoes.construir(s, "porta")],
		["janela", "Construir uma janela", "Mundo › Construir › Janela: clique numa parede",
			func(s: CowStudio) -> void: CowIntencoes.construir(s, "janela")],
		["casa|construir|parede|sala|telhado|piso|escada|andar de cima", "Construir: sala, parede, piso, telhado, escada", "Mundo › Construir",
			func(s: CowStudio) -> void: CowIntencoes.construir(s, "sala")],
		["barra de vida|mostrar vida|vida na tela|hud|barra", "Mostrar uma barra de vida", "Telas: uma barra ligada à vida do jogador",
			func(s: CowStudio) -> void:
				s.ir_para("Telas")
				s.telas.barra_de_vida()],
		["personagem|entidade|modelo|inimigo|monstro|npc|criatura|bicho|heroi", "Criar uma entidade (modelo)", "Lógica: um tipo de coisa do jogo (Pessoa, Lobo, Espada…)",
			func(s: CowStudio) -> void: (s.recursos.novos("modelos")[0][1] as Callable).call()],
		["regra|quando acontecer|evento|quando", "Criar uma regra", "Lógica: QUANDO algo acontecer, FAZER isto",
			func(s: CowStudio) -> void: (s.recursos.novos("regras")[0][1] as Callable).call()],
		["pintar chao|grama|terra|areia|pintar|chao", "Pintar o chão", "Mundo › Pintar o chão",
			func(s: CowStudio) -> void: CowIntencoes.ferramenta(s, CowEspacoMundo.F.PINTAR)],
		["morro|montanha|esculpir|levantar|terreno|vale|buraco|cavar", "Levantar morros e cavar", "Mundo › Esculpir",
			func(s: CowStudio) -> void: CowIntencoes.ferramenta(s, CowEspacoMundo.F.TERRENO)],
		["colocar|por uma|arvore|pedra|objeto|espalhar|por coisa", "Pôr coisas no mundo", "Mundo › Pôr uma coisa",
			func(s: CowStudio) -> void: CowIntencoes.ferramenta(s, CowEspacoMundo.F.CARIMBAR)],
		["gerar|procedural|aleatorio|bioma|floresta|ilha|mapa aleatorio", "Gerar o mundo por regras ou biomas", "Mundo › Gerar",
			func(s: CowStudio) -> void: CowIntencoes.ferramenta(s, CowEspacoMundo.F.GERAR)],
		["regiao|area|zona|entrar na area", "Desenhar uma região", "Mundo › Regiões",
			func(s: CowStudio) -> void: CowIntencoes.ferramenta(s, CowEspacoMundo.F.REGIAO)],
		["fogo|fumaca|explosao|faisca|chuva|particula|efeito|brilho", "Criar um efeito (fogo, fumaça, explosão)", "Arte › Efeitos",
			func(s: CowStudio) -> void:
				s.ir_para("Efeitos")
				s.efeitos.novo_efeito("Fogo")],
		["som|barulho|audio|tocar som|passo|grito", "Criar um som", "Som: um som novo (sem arquivo) ou trazer um gravado",
			func(s: CowStudio) -> void: (s.recursos.novos("sons")[0][1] as Callable).call()],
		["musica|trilha|melodia", "Fazer uma música", "Som: música nova",
			func(s: CowStudio) -> void: (s.recursos.novos("musicas")[0][1] as Callable).call()],
		["animar|animacao|andar animado|esqueleto|mexer as partes|movimento", "Animar uma peça", "Arte › Animação",
			func(s: CowStudio) -> void: s.ir_para("Animação")],
		["material|cor|metal|brilhante|transparente|letras do", "Criar um material ou uma cor", "Arte › Materiais",
			func(s: CowStudio) -> void: (s.recursos.novos("materiais")[0][1] as Callable).call()],
		["peca|modelar|cubinho|desenhar|voxel|escultura", "Montar uma peça com cubinhos", "Arte › Peças",
			func(s: CowStudio) -> void: s.ir_para("Peças")],
		["conversa|dialogo|falar com|fala|responder", "Criar uma conversa", "Telas › Conversas",
			func(s: CowStudio) -> void: (s.recursos.novos("conversas")[0][1] as Callable).call()],
		["missao|quest|objetivo|tarefa", "Criar uma missão", "Telas › Missões",
			func(s: CowStudio) -> void: (s.recursos.novos("missoes")[0][1] as Callable).call()],
		["cena|cinematica|cutscene|filme", "Criar uma cena (cinemática)", "Telas › Cenas",
			func(s: CowStudio) -> void: (s.recursos.novos("cenas")[0][1] as Callable).call()],
		["menu|inventario|mochila|janela de|tela|interface|pausa", "Criar uma tela (menu, inventário, HUD)", "Telas: tela nova",
			func(s: CowStudio) -> void: (s.recursos.novos("telas")[0][1] as Callable).call()],
		["tecla|controle|teclado|mouse|gamepad|pular|botao", "Ligar ações às teclas e ao controle", "Lógica › Controles e física",
			func(s: CowStudio) -> void: s.recursos.abrir("jogo", "controles")],
		["comeco|onde comeca|quem existe|inicio do jogo", "Quem existe no começo do jogo", "Lógica › Começo do jogo",
			func(s: CowStudio) -> void: s.recursos.abrir("jogo", "comeco")],
		["banco de dados|tabela de|lista de itens|planilha|dados", "Criar um banco de dados", "Lógica: uma tabela que as regras leem",
			func(s: CowStudio) -> void: (s.recursos.novos("bancos")[0][1] as Callable).call()],
		["dano|vida|morrer|combate|atacar|inimigo que ataca", "Como fazer combate (vida, dano, morrer)", "Manual: passo a passo",
			func(s: CowStudio) -> void: s.abrir_manual("combate")],
		["testar|jogar|rodar o jogo|ver o jogo", "Testar o jogo", "Joga o mundo aberto (Esc para parar)",
			func(s: CowStudio) -> void: s.testar()],
		["exportar|distribuir|publicar|executavel|programa do jogo", "Exportar o jogo", "Uma pasta para jogar em outro computador",
			func(s: CowStudio) -> void: s.exportar()],
		["salvar|guardar", "Salvar o projeto", "Também salva sozinho",
			func(s: CowStudio) -> void: s.salvar()],
		["copia|voltar versao|backup|recuperar|desfazer tudo", "Voltar uma cópia de segurança", "Projeto › Cópias",
			func(s: CowStudio) -> void: s._mostrar_copias()],
		["tamanho|letra grande|escala|atalho|interface pequena|zoom da interface|ajuste", "Ajustes da interface e atalhos", "Tamanho, texto, explicações, atalhos",
			func(s: CowStudio) -> void: s.abrir_preferencias()],
	]


func ligar(campo: LineEdit) -> void:
	_campo = campo
	top_level = true
	visible = false
	z_index = 100
	add_theme_stylebox_override("panel", CowTema.caixa(CowTema.PAINEL_2, CowTema.BORDA_FORTE, 10, 6))
	_lista = ItemList.new()
	_lista.auto_height = true
	_lista.focus_mode = Control.FOCUS_NONE
	_lista.add_theme_constant_override("icon_margin", 8)
	_lista.add_theme_constant_override("v_separation", 8)
	_lista.fixed_icon_size = Vector2i(18, 18)
	_lista.item_clicked.connect(func(i: int, _p: Vector2, _b: int) -> void: _fazer(i))
	add_child(_lista)
	campo.text_changed.connect(_procurar)
	campo.focus_entered.connect(func() -> void: _procurar(campo.text))
	campo.focus_exited.connect(func() -> void: _esconder.call_deferred())
	campo.text_submitted.connect(func(_t: String) -> void:
		var sel := _lista.get_selected_items()
		_fazer(sel[0] if not sel.is_empty() else 0))
	campo.gui_input.connect(_teclas)


func _esconder() -> void:
	# espera o clique na lista terminar
	await get_tree().create_timer(0.15).timeout
	if not _campo.has_focus():
		visible = false


func _teclas(ev: InputEvent) -> void:
	if not (ev is InputEventKey) or not ev.pressed or not visible:
		return
	var n := _lista.item_count
	if n == 0:
		return
	var sel := _lista.get_selected_items()
	var i := sel[0] if not sel.is_empty() else -1
	match (ev as InputEventKey).keycode:
		KEY_DOWN:
			_lista.select(mini(i + 1, n - 1))
			_campo.accept_event()
		KEY_UP:
			_lista.select(maxi(i - 1, 0))
			_campo.accept_event()
		KEY_ESCAPE:
			visible = false
			_campo.release_focus()
			_campo.accept_event()


## O que combina com o texto: [[ícone, título, onde, Callable]].
func resultados(texto: String) -> Array:
	var q := CowBusca.sem_acento(texto.strip_edges())
	var r: Array = []
	if q.length() < 2:
		# sem texto: os exemplos
		for i in [0, 1, 3, 5, 8]:
			var p: Array = pedidos()[i]
			r.append(["busca", p[1], p[2], p[3]])
		return r
	var achados: Array = []
	for p2: Array in pedidos():
		var pontos := 0
		for alt: String in str(p2[0]).split("|"):
			if q.contains(alt) or (alt.contains(q) and q.length() >= 3):
				pontos += alt.length()
		if CowBusca.sem_acento(str(p2[1])).contains(q):
			pontos += 20
		if pontos > 0:
			achados.append([pontos, p2])
	achados.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for a2: Array in achados.slice(0, 5):
		r.append(["busca", a2[1][1], a2[1][2], a2[1][3]])
	# coisas do projeto
	if studio.projeto:
		var n := 0
		for s: Array in CowRecursos.SECOES:
			for c: String in s[2]:
				for it: Dictionary in studio.recursos.itens(c):
					if n < 4 and CowBusca.sem_acento(str(it["nome"])).contains(q):
						var cat := c
						var rid: String = it["id"]
						r.append([CowExplorador.ICONES.get(s[0], "pasta"), "Abrir: " + str(it["nome"]), str(CowRecursos.NOMES_CATS.get(c, c)) + " · " + str(CowRecursos.ESTUDIO.get(c, "")),
							func(st: CowStudio) -> void: st.recursos.abrir(cat, rid)])
						n += 1
	# caixinhas (pelo nome e pelas palavras da intenção)
	var por_intencao := {}
	var frase := " " + q + " "
	for chave: String in CowBusca.INTENCOES:
		if frase.contains(chave):
			for op: String in CowBusca.INTENCOES[chave]:
				por_intencao[op] = true
	var cx := 0
	var ops := CowOps.lista()
	for op2: String in ops:
		if cx >= 4:
			break
		var d: Dictionary = ops[op2]
		if CowBusca.sem_acento(str(d["nome"])).contains(q) or por_intencao.has(op2):
			var o := op2
			r.append(["caixinha", "Pôr a caixinha \"%s\"" % d["nome"], "Lógica · " + str(d["cat"]), func(st: CowStudio) -> void: CowIntencoes.por_caixinha(st, o)])
			cx += 1
	# páginas do Manual
	var pg := 0
	for id: String in CowManualPaginas.todas():
		var p3: Dictionary = CowManualPaginas.todas()[id]
		if pg >= 3 or str(p3.get("grupo", "")) == "Referência":
			continue
		if CowBusca.sem_acento(str(p3.get("titulo", ""))).contains(q) or CowBusca.sem_acento(str(p3.get("palavras", ""))).contains(q):
			var pid := id
			r.append(["ajuda", "Ajuda: " + str(p3["titulo"]), "Manual", func(st: CowStudio) -> void: st.abrir_manual(pid)])
			pg += 1
	return r.slice(0, MAX)


func _procurar(texto: String) -> void:
	_lista.clear()
	_acoes.clear()
	for res: Array in resultados(texto):
		var i := _lista.add_item("%s     %s" % [res[1], res[2]], CowTema.icone(res[0]))
		_lista.set_item_tooltip(i, str(res[2]))
		_lista.set_item_icon_modulate(i, CowTema.APAGADO)
		_acoes.append(res[3])
	if _lista.item_count == 0:
		_lista.add_item("Nada encontrado. Tente outras palavras (ex.: \"inimigo\", \"porta\", \"barra de vida\").")
		_lista.set_item_selectable(0, false)
		_acoes.append(Callable())
	else:
		_lista.select(0)
	var r := _campo.get_global_rect()
	global_position = Vector2(r.position.x, r.end.y + 4)
	size = Vector2(maxf(r.size.x, 460.0), 0)
	reset_size()
	size.x = maxf(r.size.x, 460.0)
	visible = true


func _fazer(i: int) -> void:
	if i < 0 or i >= _acoes.size() or not (_acoes[i] as Callable).is_valid():
		return
	visible = false
	_campo.text = ""
	_campo.release_focus()
	if studio._espaco == "Jogar":
		studio.parar_jogo()
	(_acoes[i] as Callable).call(studio)


## Vai para a Lógica e põe uma caixinha no quadro (abre uma regra se nenhuma estiver aberta).
static func por_caixinha(s: CowStudio, op: String) -> void:
	if s._espaco != "Lógica":
		s.ir_para("Lógica")
	if s.logica.grafo == null:
		for k: String in s.projeto.regras:
			s.logica.abrir_grafo("regra", k)
			break
	if s.logica.grafo == null:
		s.logica._nova_regra()
	if s.logica.por_caixinha_do_manual(op):
		s.avisar("Caixinha posta no quadro: ligue os fios dela.")


static func ferramenta(s: CowStudio, f: int) -> void:
	s.ir_para("Mundo")
	s.mundo.escolher_ferramenta(f)


static func construir(s: CowStudio, modo: String) -> void:
	s.ir_para("Mundo")
	s.mundo.modo_construir = modo
	s.mundo.escolher_ferramenta(CowEspacoMundo.F.CONSTRUIR)
