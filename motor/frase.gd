class_name CowFrase
## Lê uma regra (ou caixinha) e escreve o que ela faz em frases: QUANDO, FAZER, SE, SENÃO.
## É feita a partir do próprio grafo, então está sempre de acordo com as caixinhas.
## Cada linha: {"nivel": recuo, "texto": frase, "no": id da caixinha, "tipo": "quando"|"se"|"senao"|"fazer"|"nota"}

const ACOES := {
	"ev.nascer": "nasce", "ev.morrer": "é destruída", "ev.cada": "a cada {segundos} segundos", "ev.quadro": "a cada quadro da tela",
	"ev.receber": "recebe o evento {evento}", "ev.mudou": "muda {propriedade}", "ev.novo_dia": "começa um novo dia",
	"ev.nova_hora": "começa uma nova hora", "ev.nova_estacao": "muda a estação", "ev.entrar_estado": "entra no estado {estado}",
	"ev.sair_estado": "sai do estado {estado}", "ev.interagir": "alguém interage com ela", "ev.gerar": "o mundo é gerado", "ev.acertar": "acerta alguém", "ev.ser_acertado": "é acertada por um projétil", "ev.bater": "bate em algo", "ev.entrar_regiao": "entra na região {região}", "ev.sair_regiao": "sai da região {região}", "ev.tecla": "o jogador aperta {tecla}", "ev.marca": "a animação chega na marca {marca}", "ev.fim_animacao": "uma animação termina", "ev.fim_cena": "uma cena termina",
	"ctl.esperar": "Esperar {segundos} segundos", "ctl.uma_vez": "Só na primeira vez:", "ctl.guardar": "Guardar {valor} com o nome {nome}",
	"ctl.mudar_estado": "Mudar o estado{de_entidade} para {estado}", "ctl.interromper": "Parar a repetição",
	"dado.mudar": "Mudar {propriedade}{de_entidade} para {valor}", "dado.apagar": "Apagar {propriedade}{de_entidade}",
	"ent.criar": "Criar {modelo}{em_posicao}", "ent.destruir": "Destruir {entidade_eu}", "ent.copiar": "Copiar {entidade_eu}",
	"ent.interagir": "{quem_eu} interage com {alvo}", "com.emitir": "Avisar {evento} para {para_todos}",
	"com.registrar": "Mostrar no registro: {texto}", "esp.mover": "Mover {entidade_eu} para {direção}, andando {distância} m",
	"esp.ir_para": "Andar {passo} m em direção a {destino}", "esp.colocar": "Pôr {entidade_eu} em {ponto}",
	"jog.camera": "A câmera passa a seguir {entidade_eu}", "jog.zoom": "Zoom da câmera: {modo} {valor}", "jog.material": "Desenhar {de} como {para}{de_entidade}", "fx.mostrar": "Mostrar o efeito {efeito}", "con.parede": "Construir uma parede de {de} até {até}", "ui.abrir": "Abrir a tela {tela}", "ui.fechar": "Fechar a tela {tela}", "ui.alternar": "Abrir ou fechar a tela {tela}", "ui.aviso": "Mostrar o aviso \"{texto}\"", "ui.balao": "Balão de fala{de_entidade}: \"{texto}\"", "conv.iniciar": "Começar a conversa {conversa}", "cmb.lancar": "Lançar {modelo}{de_entidade}", "esp.caminhar": "Ir até {destino} contornando", "cmb.empurrar": "Empurrar {entidade} com força {força}", "cmb.mudar_por": "Somar {quanto} a {propriedade} por {segundos} s", "cmb.pronto": "Se a recarga de {habilidade} está pronta ({recarga} s)", "cmb.interromper": "Interromper {entidade}", "jog.tremer": "Tremer a câmera", "ter.mudar_altura": "Mudar a altura do chão em {ponto} ({modo} {altura})", "ter.pintar": "Pintar o chão em {ponto} de {chão}", "ter.cada_casa": "Para cada casa do chão (de {passo} em {passo} m)", "ter.pincel": "Usar o pincel {pincel} em {ponto}", "ter.carimbo": "Usar o carimbo {carimbo} em {ponto}", "con.piso": "Construir um piso em {meio}", "con.telhado": "Construir um telhado em {meio}", "con.abertura": "Abrir {tipo} na parede {parede}", "fx.prender": "Prender o efeito {efeito}{de_entidade}", "jog.aparencia": "Trocar a aparência{de_entidade} para {peça}",
	"anim.tocar": "Tocar a animação {animação}{de_entidade}", "anim.parar": "Parar a animação {animação}{de_entidade}", "anim.velocidade": "Velocidade da animação {animação}: {velocidade}", "anim.mexer": "Mexer {parte}{de_entidade}: {o que} {x}, {y}, {z}", "anim.soltar": "Soltar {parte}{de_entidade}",
	"fx.equipar": "Equipar {peça} em {encaixe}{de_entidade}", "fx.desequipar": "Desequipar {encaixe}{de_entidade}",
	"cena.tocar": "Tocar a cena {cena}", "cena.parar": "Parar a cena",
	"mis.comecar": "Começar a missão {missão}", "mis.concluir": "Concluir a missão {missão}", "mis.falhar": "Falhar a missão {missão}", "mis.cumprir": "Cumprir o objetivo {objetivo} da missão {missão}",
	"dado.salvar_jogo": "Salvar o jogo no espaço {espaço}", "dado.carregar_jogo": "Carregar o jogo do espaço {espaço}", "dado.apagar_save": "Apagar o save do espaço {espaço}",
	"dado.configurar": "Gravar a configuração {nome} = {valor}", "dado.anotar": "Anotar no histórico: \"{texto}\"", "dado.contar": "Contar {quanto} em {nome}",
	"fis.impulso": "Dar um impulso de {força} em {entidade_eu}", "fis.forca": "Força {força} em {entidade_eu}", "fis.pular": "Pular {altura} m{de_entidade}",
	"fis.parar": "Parar o movimento{de_entidade}", "fis.corda": "Prender {entidade_eu} a {presa a} com corda de {comprimento} m",
	"jog.vibrar": "Vibrar o controle", "jog.girar_camera": "Girar a câmera ({modo} {graus}°)",
	"ia.decidir": "A mente{de_entidade} decide agora", "ia.ligar": "Ligar a mente{de_entidade}: {ligada}",
	"ia.lembrar": "Lembrar{de_entidade} de {assunto}: {valor}", "ia.esquecer": "Esquecer{de_entidade} {assunto}",
	"ia.contar": "Contar {assunto} para quem está a até {raio} m", "ia.mudar_relacao": "Somar {quanto} na {tipo} de {de} por {com}",
	"ia.entrar_grupo": "Pôr {entidade_eu} no grupo {grupo}", "ia.sair_grupo": "Tirar {entidade_eu} do grupo {grupo}",
	"ia.bando": "Andar em bando com {grupo}", "ia.fugir": "Fugir de {de}", "ia.reforcar": "Aprender{de_entidade}: {quanto} em {comportamento}",
	"som.tocar": "Tocar o som {som}", "som.parar": "Parar os sons{de_entidade}", "som.prender": "Prender o som {som}{de_entidade}", "som.musica": "Tocar a música {música}", "som.parar_musica": "Parar a música",
}

const VALORES := {
	"dado.ler": "{propriedade}{de_entidade}", "log.comparar": "{a} {comparação} {b}", "log.e": "{a} e {b}", "log.ou": "{a} ou {b}",
	"log.nao": "não {valor}", "log.entre": "{valor} entre {mínimo} e {máximo}", "log.vazio": "{valor} está vazio",
	"mat.somar": "{a} + {b}", "mat.subtrair": "{a} − {b}", "mat.multiplicar": "{a} × {b}", "mat.dividir": "{a} ÷ {b}",
	"mat.sorte": "a sorte, com {porcento} por cento de chance", "mat.aleatorio": "um número sorteado de {de} a {até}", "mat.numero": "{valor}",
	"mat.formula": "a conta {fórmula}", "mat.porcentagem": "{porcento}% de {de}", "mat.limitar": "{valor} preso entre {mínimo} e {máximo}",
	"ent.eu": "eu", "ent.mundo": "o mundo", "ent.existe": "{entidade} existe", "ent.todas": "todas as entidades {modelo}",
	"ent.contar": "quantas entidades {modelo} existem", "ent.nome": "o nome{de_entidade}", "ent.e_do_modelo": "{entidade} é {modelo}",
	"con.livre": "se cabe em {ponto}", "ui.aberta": "a tela {tela} aberta", "conv.falando": "se há conversa aberta", "cmb.area": "quem está na área ({forma}, {alcance} m)", "cmb.olhando": "para onde{de_entidade} olha", "ter.altura": "a altura do chão em {ponto}", "ter.chao": "o chão em {ponto}", "ter.ruido": "o ruído em {ponto} (escala {escala})", "ter.inclinacao": "a inclinação em {ponto}", "ter.tamanho": "o tamanho do mundo", "reg.dentro": "{entidade_eu} na região {região}", "reg.valor": "o {propriedade} da região {região}", "reg.em": "as regiões em {ponto}", "esp.mais_perto": "{modelo_algo} mais perto (até {raio} m)", "esp.perto": "{modelo_algo} a até {raio} m", "esp.posicao": "o lugar{de_entidade}",
	"esp.distancia": "a distância entre {a} e {b}", "jog.direcao": "a direção do teclado", "jog.tecla": "a tecla {tecla} apertada", "jog.zoom_agora": "o zoom da câmera", "anim.tocando": "a animação {animação} tocando{de_entidade}", "anim.tempo": "o tempo da animação {animação}", "som.musica_agora": "a música tocando", "cena.em": "se há uma cena tocando", "fx.equipado": "o que está em {encaixe}{de_entidade}",
	"mis.estado": "como está a missão {missão}", "mis.objetivos": "os objetivos da missão {missão}", "mis.ativas": "as missões ativas",
	"banco.valor": "o {coluna} de {linha} no banco {banco}", "banco.linha": "a linha do banco {banco} com {coluna} = {valor}", "banco.linhas": "as linhas do banco {banco}",
	"banco.sortear": "uma linha sorteada do banco {banco}", "banco.coluna": "a coluna {coluna} do banco {banco}", "dado.save": "o save do espaço {espaço}", "dado.saves": "a lista de saves",
	"dado.configuracao": "a configuração {nome}", "dado.historico": "o histórico", "dado.contagem": "a contagem {nome}",
	"fis.no_chao": "se {entidade_eu} está no chão", "fis.velocidade": "a velocidade{de_entidade}", "jog.mira": "a mira do jogador", "jog.mouse": "o mouse",
	"ia.comportamento": "o que{de_entidade} está fazendo", "ia.nota": "a nota de {comportamento}{de_entidade}", "ia.percebe": "se{de_entidade} percebe {alvo}",
	"ia.percebidos": "quem{de_entidade} percebe", "ia.lembranca": "a lembrança de {assunto}{de_entidade}", "ia.relacao": "a {tipo} de {de} por {com}",
	"ia.preferido": "quem{de_entidade} mais sente {tipo}", "ia.membros": "os membros do grupo {grupo}", "ia.no_grupo": "se {entidade_eu} está no grupo {grupo}",
	"ia.aprendido": "o que{de_entidade} aprendeu de {comportamento}",
	"txt.texto": "{texto}", "txt.juntar": "{a}{b}{c}{d}", "tmp.calendario": "o calendário", "tmp.agora": "o tempo de jogo",
	"col.sortear": "um item sorteado de {lista}", "col.tamanho": "o tamanho de {lista}", "dado.guardado": "o valor guardado {nome}",
}


static func ler(p: CowProjeto, g: CowGrafo) -> Array:
	var linhas := []
	var comecos := []
	for k: String in g.nos:
		var m := p.meta(g, g.nos[k])
		if m["evento"] or g.nos[k]["op"] == "cx.entrada":
			comecos.append(k)
	comecos.sort_custom(func(a: String, b: String) -> bool: return g.nos[a]["pos"][1] < g.nos[b]["pos"][1] or (g.nos[a]["pos"][1] == g.nos[b]["pos"][1] and g.nos[a]["pos"][0] < g.nos[b]["pos"][0]))
	for k in comecos:
		var no: Dictionary = g.nos[k]
		var t := ""
		if no["op"] == "cx.entrada":
			t = "QUANDO a caixinha é usada:"
		else:
			t = "QUANDO " + _preencher(p, g, k, ACOES.get(no["op"], p.meta(g, no)["nome"].to_lower()), 0) + ":"
		linhas.append({"nivel": 0, "texto": t, "no": k, "tipo": "quando"})
		var visto := {}
		var porta := "começo" if no["op"] == "cx.entrada" else "então"
		var antes := linhas.size()
		_seguir(p, g, k, porta, 1, linhas, visto)
		if linhas.size() == antes:
			linhas.append({"nivel": 1, "texto": "(nada ainda: ligue um fio branco aqui)", "no": k, "tipo": "nota"})
	if comecos.is_empty() and not g.nos.is_empty():
		linhas.append({"nivel": 0, "texto": "Esta regra ainda não tem um QUANDO (uma caixinha amarela \"Ao …\").", "no": "", "tipo": "nota"})
	return linhas


static func _seguir(p: CowProjeto, g: CowGrafo, no_id: String, porta: String, nivel: int, linhas: Array, visto: Dictionary) -> void:
	for alvo in g.alvos(no_id, porta):
		_fazer(p, g, alvo, nivel, linhas, visto)


static func _fazer(p: CowProjeto, g: CowGrafo, k: String, nivel: int, linhas: Array, visto: Dictionary) -> void:
	if nivel > 12:
		return
	var no: Dictionary = g.nos[k]
	var m := p.meta(g, no)
	if visto.has(k):
		linhas.append({"nivel": nivel, "texto": "(segue como em \"%s\", acima)" % m["nome"], "no": k, "tipo": "nota"})
		return
	visto[k] = true
	var op: String = no["op"]
	match op:
		"ctl.se":
			linhas.append({"nivel": nivel, "texto": "SE " + _valor(p, g, k, "condição", 0) + ":", "no": k, "tipo": "se"})
			_seguir_ou_nada(p, g, k, "sim", nivel + 1, linhas, visto)
			if not g.alvos(k, "não").is_empty():
				linhas.append({"nivel": nivel, "texto": "SENÃO:", "no": k, "tipo": "senao"})
				_seguir(p, g, k, "não", nivel + 1, linhas, visto)
			return
		"ctl.chance":
			linhas.append({"nivel": nivel, "texto": "COM %s%% DE CHANCE:" % _valor(p, g, k, "porcento", 0), "no": k, "tipo": "se"})
			_seguir_ou_nada(p, g, k, "sim", nivel + 1, linhas, visto)
			if not g.alvos(k, "não").is_empty():
				linhas.append({"nivel": nivel, "texto": "SENÃO:", "no": k, "tipo": "senao"})
				_seguir(p, g, k, "não", nivel + 1, linhas, visto)
			return
		"ctl.repetir", "ctl.para_cada", "ctl.enquanto":
			var t: String = {"ctl.repetir": "REPETIR %s VEZES:" % _valor(p, g, k, "vezes", 0), "ctl.para_cada": "PARA CADA ITEM DE %s:" % _valor(p, g, k, "lista", 0),
				"ctl.enquanto": "ENQUANTO %s:" % _valor(p, g, k, "condição", 0)}[op]
			linhas.append({"nivel": nivel, "texto": t, "no": k, "tipo": "se"})
			_seguir_ou_nada(p, g, k, m["fsai"][0], nivel + 1, linhas, visto)
			_seguir(p, g, k, "fim", nivel, linhas, visto)
			return
		"ctl.sequencia":
			for x in ["primeiro", "segundo", "terceiro"]:
				_seguir(p, g, k, x, nivel, linhas, visto)
			return
		"ctl.escolher":
			linhas.append({"nivel": nivel, "texto": "CONFORME %s:" % _valor(p, g, k, "valor", 0), "no": k, "tipo": "se"})
			for c in m["fsai"]:
				if not g.alvos(k, c).is_empty():
					linhas.append({"nivel": nivel + 1, "texto": "se for %s:" % c, "no": k, "tipo": "senao"})
					_seguir(p, g, k, c, nivel + 2, linhas, visto)
			return
		"cx.saida":
			var porta := str(no["v"].get("porta", ""))
			linhas.append({"nivel": nivel, "texto": "A caixinha termina" + ((" por \"%s\"" % porta) if porta != "" else ""), "no": k, "tipo": "fazer"})
			return
		"dado.somar":
			var q: Variant = _literal(g, k, "quanto", m)
			var alvo := _valor(p, g, k, "propriedade", 0) + _de(p, g, k, "entidade")
			var t: String
			if q is float and q < 0.0:
				t = "Tirar %s de %s" % [CowTipos.texto(-q), alvo]
			else:
				t = "Somar %s a %s" % [_valor(p, g, k, "quanto", 0), alvo]
			linhas.append({"nivel": nivel, "texto": t, "no": k, "tipo": "fazer"})
		_:
			var t := ""
			if op.begins_with("cx:"):
				var cx: CowGrafo = p.caixinhas.get(op.substr(3))
				t = "Usar a caixinha \"%s\"" % (cx.nome if cx else op.substr(3))
				var partes := []
				for e: Array in m["ent"]:
					partes.append("%s %s" % [e[0], _valor(p, g, k, e[0], 0)])
				if not partes.is_empty():
					t += " (" + ", ".join(partes) + ")"
			elif ACOES.has(op):
				t = _preencher(p, g, k, ACOES[op], 0)
			else:
				t = m["nome"]
			linhas.append({"nivel": nivel, "texto": t, "no": k, "tipo": "fazer"})
	var fs: Array = m["fsai"]
	if fs.size() == 1:
		_seguir(p, g, k, fs[0], nivel, linhas, visto)
	elif fs.size() > 1:
		for porta in fs:
			if not g.alvos(k, porta).is_empty():
				linhas.append({"nivel": nivel, "texto": "se terminar por \"%s\":" % porta, "no": k, "tipo": "senao"})
				_seguir(p, g, k, porta, nivel + 1, linhas, visto)


static func _seguir_ou_nada(p: CowProjeto, g: CowGrafo, k: String, porta: String, nivel: int, linhas: Array, visto: Dictionary) -> void:
	if g.alvos(k, porta).is_empty():
		linhas.append({"nivel": nivel, "texto": "(nada)", "no": k, "tipo": "nota"})
	else:
		_seguir(p, g, k, porta, nivel, linhas, visto)


static func _literal(g: CowGrafo, k: String, porta: String, m: Dictionary) -> Variant:
	if not g.fonte(k, porta).is_empty():
		return null
	var v: Dictionary = g.nos[k]["v"]
	if v.has(porta):
		return v[porta]
	for e: Array in m["ent"]:
		if e[0] == porta:
			return e[2]
	return null


## Troca {porta} pelo valor descrito. Formas especiais: {de_entidade}, {entidade_eu}, {quem_eu},
## {para_todos}, {em_posicao}, {modelo_algo}.
static func _preencher(p: CowProjeto, g: CowGrafo, k: String, modelo: String, prof: int) -> String:
	var r := modelo
	var rx := RegEx.create_from_string("\\{([^}]+)\\}")
	for achado in rx.search_all(modelo):
		var chave: String = achado.get_string(1)
		var troca := ""
		match chave:
			"de_entidade":
				troca = _de(p, g, k, "entidade")
			"entidade_eu":
				troca = _valor_ou(p, g, k, "entidade", "a si mesma", prof)
			"quem_eu":
				troca = _valor_ou(p, g, k, "quem", "Ela", prof)
			"para_todos":
				troca = _valor_ou(p, g, k, "para", "todos", prof)
			"em_posicao":
				var x := _valor_ou(p, g, k, "posição", "", prof)
				troca = (" em " + x) if x != "" else ""
			"modelo_algo":
				troca = _valor_ou(p, g, k, "modelo", "a entidade", prof)
			_:
				troca = _valor(p, g, k, chave, prof)
		r = r.replace("{" + chave + "}", troca)
	return r.replace(" de o ", " do ").replace(" de a ", " da ")


static func _de(p: CowProjeto, g: CowGrafo, k: String, porta: String) -> String:
	var x := _valor_ou(p, g, k, porta, "", 0)
	return (" de " + x) if x != "" else ""


static func _valor_ou(p: CowProjeto, g: CowGrafo, k: String, porta: String, se_vazio: String, prof: int) -> String:
	var f := g.fonte(k, porta)
	if f.is_empty():
		var v: Variant = g.nos[k]["v"].get(porta)
		if v == null or (v is String and v == ""):
			return se_vazio
	return _valor(p, g, k, porta, prof)


## Descreve o valor que chega numa entrada.
static func _valor(p: CowProjeto, g: CowGrafo, k: String, porta: String, prof: int) -> String:
	var f := g.fonte(k, porta)
	if f.is_empty():
		var m := p.meta(g, g.nos[k])
		var v: Variant = _literal(g, k, porta, m)
		if v == null:
			for e: Array in m["ent"]:
				if e[0] == porta and e[1] == "entidade":
					return "eu"
			return "nada"
		if v is String:
			for e: Array in m["ent"]:
				if e[0] == porta:
					var extra: Dictionary = e[3] if e.size() > 3 and e[3] is Dictionary else {}
					if e[1] == "opcao" or extra.get("dica", "") == "prop":
						return v
					if extra.get("dica", "") == "modelo":
						var mid := p.resolver_modelo(v)
						return p.modelos[mid]["nome"] if mid != "" else v
			return "\"%s\"" % v
		return CowTipos.texto(v)
	var src: String = f[0]
	var sp: String = f[1]
	var no: Dictionary = g.nos[src]
	var ms := p.meta(g, no)
	if ms["evento"] or no["op"] == "cx.entrada":
		return sp if no["op"] == "cx.entrada" else "o %s do evento" % sp
	if not ms["pura"]:
		if no["op"] == "dado.somar" and sp == "novo":
			return "o novo valor de " + _valor(p, g, src, "propriedade", prof + 1)
		return "o %s de \"%s\"" % [sp, ms["nome"]]
	if prof > 3:
		return ms["nome"].to_lower()
	var op: String = no["op"]
	if VALORES.has(op):
		var t := _preencher(p, g, src, VALORES[op], prof + 1)
		if ms["sai"].size() > 1 and sp != ms["sai"][0][0]:
			t = "%s (%s)" % [t, sp]
		return t
	if op.begins_with("cx:"):
		return "o %s da caixinha \"%s\"" % [sp, ms["nome"]]
	return "%s (%s)" % [ms["nome"].to_lower(), sp]
