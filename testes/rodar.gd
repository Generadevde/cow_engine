extends SceneTree
## Testes do núcleo. Rodar:
##   godot --headless --path . -s testes/rodar.gd
## Com COW_MEDIR=1, mede também o desempenho. Com COW_GRAVAR_EXEMPLO=1, grava projetos/exemplo.

var ok := 0
var falhas := 0


func _init() -> void:
	_teste_fome_e_sede()
	_teste_crise()
	_teste_salvar_e_reabrir()
	_teste_salvar_partida()
	_teste_protecoes()
	_teste_esperar_e_estados()
	_teste_calculo_e_propriedade_calculada()
	_teste_espaco()
	_teste_exportar_importar()
	_teste_checar()
	_teste_heranca()
	_teste_fabrica()
	_teste_clareira()
	_teste_frase()
	_teste_zoom()
	_teste_materiais()
	_teste_efeitos()
	_teste_terreno()
	_teste_pincel_e_carimbo()
	_teste_carimbo_ligado()
	_teste_rocha()
	_teste_relogio()
	_teste_varredura()
	_teste_rocha_jogo()
	_teste_construcao()
	_teste_volumes()
	_teste_desfazer_geral()
	_teste_formato()
	_teste_manual()
	_teste_demos()
	_teste_exportar_portatil()
	_teste_atualizar()
	_teste_particulas_chao()
	_teste_corpos()
	_teste_tabela_e_mapa()
	_teste_som_altura()
	_teste_interface_nova()
	_teste_representacao()
	_teste_geracao_e_regioes()
	_teste_combate()
	_teste_telas_e_conversas()
	_teste_caminho()
	_teste_animacao()
	_teste_esqueleto()
	_teste_som()
	_teste_escala()
	_teste_equipar_e_telas_no_mundo()
	_teste_biblioteca()
	_teste_cenas()
	_teste_ia()
	_teste_controles_e_fisica()
	_teste_saves()
	_teste_bancos()
	_teste_missoes()
	_teste_caixa_conversa()
	_teste_pecas_formas()
	_teste_acompanhar_eventos()
	_teste_biblioteca_renomear()
	_teste_componentes()
	_teste_mundo_aberto()
	_teste_mundo_com_fim()
	_teste_instrumentos()
	_teste_capim_vivo()
	_teste_chuva_tracos()
	_teste_fios()
	_teste_sons_gravados()
	_teste_poderes()
	_teste_anim_procedural()
	_teste_viajar_mundos()
	_teste_camadas_ui()
	_teste_biomas()
	_teste_recortes_e_efeitos_ui()
	_teste_climas()
	_teste_itens()
	_teste_interacoes_ui()
	_teste_combos()
	_teste_conversa_entre_npcs()
	_teste_construcao_jogador()
	_teste_liquidos()
	_teste_formas_terreno()
	_teste_toda_caixinha_tem_grupo()
	_teste_numeros()
	_teste_desafio_cesta()
	_teste_64_materiais()
	_teste_scripts_do_studio()
	if OS.get_environment("COW_GRAVAR_EXEMPLO") == "1":
		var p := CowExemplos.projeto()
		var pasta := ProjectSettings.globalize_path("res://projetos/exemplo")
		_ok(p.salvar(pasta), "gravar projetos/exemplo")
		CowExemplos.gravar_pecas(pasta.path_join("pecas"))
	if OS.get_environment("COW_MEDIR") == "1":
		_medir()
	print("\n%d ok, %d falhas" % [ok, falhas])
	quit(1 if falhas > 0 else 0)


func _ok(cond: bool, texto: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("FALHOU: ", texto)


func _sem_avisos(s: CowSim, onde: String) -> void:
	_ok(s.avisos.is_empty(), onde + ": sem avisos (" + str(s.avisos.map(func(a: Dictionary) -> String: return a["texto"])) + ")")


func _quem(s: CowSim, nome: String) -> CowEntidade:
	for e: CowEntidade in s.entidades.values():
		if e.nome == nome:
			return e
	return null


func _teste_fome_e_sede() -> void:
	var s := CowSim.new(CowExemplos.projeto())
	s.iniciar("inicio")
	var ana := _quem(s, "Ana")
	s.avancar(49.0)
	_ok(ana.props["fome"] == 49.0 and ana.props["sede"] == 98.0 and ana.props["vida"] == 100.0, "fome e sede aos 49 s: %s" % ana.props)
	s.avancar(11.0)
	_ok(ana.props["sede"] == 100.0, "sede para no máximo 100")
	_ok(ana.props["vida"] == 45.0, "vida aos 60 s deve ser 45: %s" % ana.props["vida"])
	s.emitir("beber", 50.0, {}, ana)
	s.emitir("comer", null, {}, null)
	s.avancar(0.0)
	_ok(ana.props["sede"] == 50.0, "beber 50 baixa a sede para 50: %s" % ana.props["sede"])
	_ok(ana.props["fome"] == 30.0, "comer baixa a fome em 30: %s" % ana.props["fome"])
	s.avancar(10.0)
	_ok(s.todas("pessoa").size() == 1, "aos 70 s só quem bebeu está viva: %d" % s.todas("pessoa").size())
	_ok(s.registro.filter(func(l: String) -> bool: return l.contains("morreu")).size() == 2, "duas mortes no registro")
	s.avancar(30.0)
	_ok(s.todas("pessoa").is_empty(), "aos 100 s todas morreram")
	_sem_avisos(s, "fome e sede")


func _teste_crise() -> void:
	var s := CowSim.new(CowExemplos.projeto(), 7)
	s.iniciar("inicio")
	var seco := _quem(s, "Vale Seco")
	var verde := _quem(s, "Vale Verde")
	s.avancar(s.segundos_por_dia() * 38.0)  # 38 viradas de dia
	_ok(seco.props["revoltas"] == 1.0, "Vale Seco: primeira revolta na 38ª virada de dia (revoltas = %s, insatisfação = %s)" % [seco.props["revoltas"], seco.props["insatisfacao"]])
	_ok(seco.props["governo"] == "Junta Revolucionária", "Vale Seco: o governo caiu")
	_ok(seco.props["preco_comida"] > 20.0, "Vale Seco: comida cara (%s)" % seco.props["preco_comida"])
	_ok(verde.props["dias_sem_chuva"] == 0.0 and verde.props["insatisfacao"] == 0.0 and verde.props["governo"] == "Conselho", "Vale Verde: tudo calmo")
	s.avancar(s.segundos_por_dia() * 82.0)
	_ok(seco.props["revoltas"] >= 3.0, "Vale Seco: várias revoltas em 120 dias (%s)" % seco.props["revoltas"])
	_ok(s.mundo.props["revoltas_no_reino"] == seco.props["revoltas"], "o reino contou as revoltas pelo evento")
	_ok(s.registro.any(func(l: String) -> bool: return l.contains("Revolta em Vale Seco")), "registro da revolta")
	_ok(s.dia() == 121, "dia 121 depois de 120 dias: %d" % s.dia())
	_sem_avisos(s, "crise")


func _teste_salvar_e_reabrir() -> void:
	var p := CowExemplos.projeto()
	var pasta := OS.get_temp_dir().path_join("cow_teste_projeto")
	_ok(p.salvar(pasta), "salvar o projeto")
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null, "abrir o projeto")
	if p2 == null:
		return
	_ok(p2.modelos.size() == p.modelos.size() and p2.regras.size() == p.regras.size() and p2.caixinhas.size() == p.caixinhas.size(), "mesma quantidade de recursos")
	for k in p.regras:
		_ok(JSON.stringify(p.regras[k].para_json()) == JSON.stringify(p2.regras[k].para_json()), "regra %s igual depois de reabrir" % k)
	for k in p.caixinhas:
		_ok(JSON.stringify(p.caixinhas[k].para_json()) == JSON.stringify(p2.caixinhas[k].para_json()), "caixinha %s igual depois de reabrir" % k)
	for k in p.modelos:
		_ok(JSON.stringify(CowTipos.para_json(p.modelos[k])) == JSON.stringify(CowTipos.para_json(p2.modelos[k])), "modelo %s igual" % k)
	var a := CowSim.new(p, 3)
	var b := CowSim.new(p2, 3)
	a.iniciar("inicio")
	b.iniciar("inicio")
	a.avancar(600.0 * 50)
	b.avancar(600.0 * 50)
	_ok(JSON.stringify(a.salvar_estado()) == JSON.stringify(b.salvar_estado()), "o projeto reaberto roda igual")


func _teste_salvar_partida() -> void:
	var p := CowExemplos.projeto()
	var a := CowSim.new(p, 5)
	a.iniciar("inicio")
	a.avancar(30.5)
	var texto := JSON.stringify(a.salvar_estado())
	var b := CowSim.carregar_estado(p, JSON.parse_string(texto))
	a.avancar(40.0)
	b.avancar(40.0)
	var ea: Dictionary = a.salvar_estado()
	var eb: Dictionary = b.salvar_estado()
	_ok(JSON.stringify(ea["entidades"]) == JSON.stringify(eb["entidades"]), "partida salva e carregada continua igual")


func _teste_protecoes() -> void:
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("eco", "Eco")
	m["regras"] = ["eco"]
	p.modelos["eco"] = m
	var g := CowGrafo.new()
	g.id = "eco"
	g.nome = "Eco"
	var ouve := g.novo_no("ev.receber", {"evento": "ping"})
	var fala := g.novo_no("com.emitir", {"evento": "ping"})
	g.ligar(ouve, "então", fala, ">")
	var sem_fim := g.novo_no("ev.receber", {"evento": "travar"})
	var enq := g.novo_no("ctl.enquanto", {"condição": true})
	g.ligar(sem_fim, "então", enq, ">")
	p.regras["eco"] = g
	var s := CowSim.new(p)
	s.criar("eco")
	s.avancar(0.0)
	var t0 := Time.get_ticks_msec()
	s.emitir("ping")
	s.avancar(0.0)
	_ok(s.avisos.any(func(a: Dictionary) -> bool: return a["texto"].contains("ciclo")), "evento que se repete para sozinho com aviso")
	s.emitir("travar")
	s.avancar(0.0)
	_ok(s.avisos.any(func(a: Dictionary) -> bool: return a["texto"].contains("10.000 voltas")), "Enquanto sem fim para com aviso")
	_ok(Time.get_ticks_msec() - t0 < 5000, "as proteções não travam o jogo")


func _teste_esperar_e_estados() -> void:
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	m["regras"] = ["bicho"]
	p.modelos["bicho"] = m
	var g := CowGrafo.new()
	g.id = "bicho"
	var nasce := g.novo_no("ev.nascer")
	var dorme := g.novo_no("ctl.mudar_estado", {"estado": "dormindo"})
	var espera := g.novo_no("ctl.esperar", {"segundos": 5.0})
	var acorda := g.novo_no("ctl.mudar_estado", {"estado": "caçando"})
	g.ligar(nasce, "então", dorme, ">")
	g.ligar(dorme, "então", espera, ">")
	g.ligar(espera, "depois", acorda, ">")
	var entra := g.novo_no("ev.entrar_estado", {"estado": "caçando"})
	var diz := g.novo_no("com.registrar", {"texto": "acordou com fome"})
	g.ligar(entra, "então", diz, ">")
	var sai := g.novo_no("ev.sair_estado", {"estado": "dormindo"})
	var conta := g.novo_no("dado.somar", {"propriedade": "acordadas", "quanto": 1.0})
	g.ligar(sai, "então", conta, ">")
	p.regras["bicho"] = g
	var s := CowSim.new(p)
	var b := s.criar("bicho")
	s.avancar(4.9)
	_ok(b.props.get("estado") == "dormindo" and s.registro.is_empty(), "dormindo antes dos 5 s")
	s.avancar(0.2)
	_ok(b.props.get("estado") == "caçando", "acordou aos 5 s")
	_ok(s.registro.size() == 1 and s.registro[0].contains("acordou"), "\"Ao entrar no estado\" rodou")
	_ok(b.props.get("acordadas") == 1.0, "\"Ao sair do estado\" rodou e criou a propriedade nova")
	_sem_avisos(s, "esperar e estados")


func _teste_calculo_e_propriedade_calculada() -> void:
	var p := CowProjeto.new()
	var cx := CowGrafo.new()
	cx.id = "forca_total"
	cx.nome = "Força total"
	cx.tipo = "caixinha"
	cx.fluxo = false
	cx.fluxo_saidas = []
	cx.entradas = [{"nome": "entidade", "tipo": "entidade", "padrao": null}]
	cx.saidas = [{"nome": "valor", "tipo": "num"}]
	var en := cx.novo_no("cx.entrada")
	var lf := cx.novo_no("dado.ler", {"propriedade": "força"})
	var lb := cx.novo_no("dado.ler", {"propriedade": "bônus"})
	var so := cx.novo_no("mat.somar")
	var sa := cx.novo_no("cx.saida")
	cx.ligar(en, "entidade", lf, "entidade")
	cx.ligar(en, "entidade", lb, "entidade")
	cx.ligar(lf, "valor", so, "a")
	cx.ligar(lb, "valor", so, "b")
	cx.ligar(so, "resultado", sa, "valor")
	p.caixinhas[cx.id] = cx
	var m := CowProjeto.novo_modelo_vazio("heroi", "Herói")
	m["propriedades"] = [{"nome": "força", "tipo": "num", "inicial": 7.0}, {"nome": "bônus", "tipo": "num", "inicial": 3.0},
		{"nome": "total", "tipo": "num", "inicial": 0.0, "calculo": "forca_total"}]
	m["regras"] = ["golpe"]
	p.modelos["heroi"] = m
	var g := CowGrafo.new()
	g.id = "golpe"
	var ev := g.novo_no("ev.receber", {"evento": "golpear"})
	var usa := g.novo_no("cx:forca_total")
	var eu := g.novo_no("ent.eu")
	var dobra := g.novo_no("mat.formula", {"fórmula": "a * 2"})
	var guarda := g.novo_no("dado.mudar", {"propriedade": "último golpe"})
	g.ligar(ev, "então", guarda, ">")
	g.ligar(eu, "eu", usa, "entidade")
	g.ligar(usa, "valor", dobra, "a")
	g.ligar(dobra, "resultado", guarda, "valor")
	p.regras["golpe"] = g
	var s := CowSim.new(p)
	var h := s.criar("heroi")
	s.avancar(0.0)
	_ok(s.ler(h, "total") == 10.0, "propriedade calculada por uma caixinha: %s" % s.ler(h, "total"))
	s.mudar(h, "bônus", 5.0)
	_ok(s.ler(h, "total") == 12.0, "a propriedade calculada acompanha a mudança")
	s.emitir("golpear")
	s.avancar(0.0)
	_ok(h.props.get("último golpe") == 24.0, "caixinha de cálculo dentro de uma regra: %s" % h.props.get("último golpe"))
	_sem_avisos(s, "cálculo")


func _teste_espaco() -> void:
	var p := CowProjeto.new()
	p.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	p.modelos["pedra"] = CowProjeto.novo_modelo_vazio("pedra", "Pedra")
	var s := CowSim.new(p)
	for i in 10:
		s.criar("arvore", {"posicao": Vector3(i * 3.0, 0, 0)})
	s.criar("pedra", {"posicao": Vector3(1, 0, 1)})
	s.avancar(0.0)
	_ok(s.perto(Vector3.ZERO, 7.0).size() == 4, "três árvores e uma pedra a até 7 m: %d" % s.perto(Vector3.ZERO, 7.0).size())
	_ok(s.perto(Vector3.ZERO, 7.0, "arvore").size() == 3, "só árvores: 3")
	var a: CowEntidade = s.todas("arvore")[0]
	s.mudar(a, "posicao", Vector3(100, 0, 100))
	_ok(s.perto(Vector3.ZERO, 7.0, "arvore").size() == 2, "o índice acompanha quem se move")


func _teste_exportar_importar() -> void:
	var p := CowExemplos.projeto()
	var pasta := OS.get_temp_dir().path_join("cow_teste_biblioteca")
	var levou := p.exportar_caixinhas(["crise_climatica"], pasta)
	_ok(levou.has("crise_climatica") and levou.has("preco_da_comida"), "exportar leva junto a caixinha de dentro: %s" % str(levou))
	var q := CowProjeto.new()
	var veio := q.importar_caixinhas(pasta)
	_ok(veio.size() == 2 and q.caixinhas.has("preco_da_comida"), "importar traz as duas")
	_ok(p.quem_usa("preco_da_comida") == ["caixinha:crise_climatica"], "quem usa a caixinha de preço")
	q.caixinhas["crise_climatica"].versao = 5
	q.exportar_caixinhas(["crise_climatica"], pasta)
	var r := CowExemplos.projeto()
	r.importar_caixinhas(pasta)
	_ok(r.caixinhas["crise_climatica"].versao == 5, "importar fica com a versão mais nova")


func _teste_checar() -> void:
	var p := CowExemplos.projeto()
	for k in p.regras:
		_ok(p.checar(p.regras[k]).is_empty(), "regra %s sem problemas: %s" % [k, p.checar(p.regras[k])])
	for k in p.caixinhas:
		_ok(p.checar(p.caixinhas[k]).is_empty(), "caixinha %s sem problemas: %s" % [k, p.checar(p.caixinhas[k])])
	var g := CowGrafo.new()
	g.id = "torta"
	var t := g.novo_no("txt.texto")
	var se := g.novo_no("ctl.se")
	var solto := g.novo_no("dado.somar")
	g.fios.append([t, "texto", se, "condição"])
	g.indexar()
	var probs := p.checar(g)
	var textos := " | ".join(probs.map(func(x: Dictionary) -> String: return x["texto"]))
	_ok(textos.contains("espera Sim ou não"), "aponta tipo errado: " + textos)
	_ok(textos.contains("Nada leva até"), "aponta caixinha que nunca acontece")
	_ok(textos.contains("não tem nenhum evento"), "aponta regra sem evento")
	var cx := CowGrafo.new()
	cx.id = "a"
	cx.tipo = "caixinha"
	cx.novo_no("cx:b")
	var cx2 := CowGrafo.new()
	cx2.id = "b"
	cx2.tipo = "caixinha"
	cx2.novo_no("cx:a")
	p.caixinhas["a"] = cx
	p.caixinhas["b"] = cx2
	_ok(p.checar(cx).any(func(x: Dictionary) -> bool: return x["texto"].contains("usa a si mesma")), "aponta caixinha que usa a si mesma")
	_ok(solto != "", "")


func _teste_heranca() -> void:
	var p := CowProjeto.new()
	var animal := CowProjeto.novo_modelo_vazio("animal", "Animal")
	animal["propriedades"] = [{"nome": "fome", "tipo": "num", "inicial": 10.0}, {"nome": "patas", "tipo": "num", "inicial": 4.0}]
	animal["regras"] = ["respira"]
	p.modelos["animal"] = animal
	var ave := CowProjeto.novo_modelo_vazio("ave", "Ave")
	ave["herda"] = "animal"
	ave["propriedades"] = [{"nome": "patas", "tipo": "num", "inicial": 2.0}, {"nome": "asas", "tipo": "num", "inicial": 2.0}]
	p.modelos["ave"] = ave
	var g := CowGrafo.new()
	g.id = "respira"
	var c := g.novo_no("ev.cada", {"segundos": 1.0})
	var s_ := g.novo_no("dado.somar", {"propriedade": "fome", "quanto": 1.0})
	g.ligar(c, "então", s_, ">")
	p.regras["respira"] = g
	var s := CowSim.new(p)
	var x := s.criar("ave")
	s.avancar(3.0)
	_ok(x.props["patas"] == 2.0 and x.props["asas"] == 2.0 and x.props["fome"] == 13.0, "ave herda de animal e troca as patas: %s" % x.props)
	_ok(s.todas("animal").size() == 1, "a ave conta como animal")


func _teste_fabrica() -> void:
	var p := CowExemplos.projeto()
	var g: CowGrafo = p.regras["fome_e_sede"]
	# n9 = perde vida, n10 compara, n11 se, n12 registra, n13 destrói; n3..n7 = a conta da condição
	var r := CowFabrica.agrupar(p, g, ["n10", "n11", "n12", "n13", "n14"], "Perder vida")
	_ok(r["ok"], "agrupar a parte de perder vida: %s" % r.get("erro"))
	var r2 := CowFabrica.agrupar(p, g, ["n4", "n5", "n6", "n7", "n8"], "Fome ou sede no máximo")
	_ok(r2["ok"], "agrupar a condição: %s" % r2.get("erro"))
	var cx: CowGrafo = p.caixinhas.get("fome_ou_sede_no_maximo")
	_ok(cx != null and not cx.fluxo and cx.saidas.size() == 1, "a condição virou caixinha de cálculo com uma saída")
	var cx2: CowGrafo = p.caixinhas.get("perder_vida")
	_ok(cx2 != null and cx2.fluxo, "perder vida virou caixinha de ação")
	for k in [g, cx, cx2]:
		if k:
			_ok(p.checar(k).is_empty(), "%s sem problemas depois de agrupar: %s" % [k.id, p.checar(k)])
	var a := CowSim.new(CowExemplos.projeto())
	var b := CowSim.new(p)
	a.iniciar("inicio")
	b.iniciar("inicio")
	for t in [30.0, 30.0, 40.0]:
		a.avancar(t)
		b.avancar(t)
		_ok(JSON.stringify(a.salvar_estado()["entidades"]) == JSON.stringify(b.salvar_estado()["entidades"]), "depois de agrupar o jogo continua igual (t = %s)" % a.tempo)
	_sem_avisos(b, "fábrica")
	var r3 := CowFabrica.agrupar(p, g, ["n1"], "x")
	_ok(not r3["ok"], "evento não entra em caixinha")
	# promover um valor escrito a entrada configurável
	var q := CowExemplos.projeto()
	var gq: CowGrafo = q.regras["fome_e_sede"]
	var an := CowFabrica.analisar(q, gq, ["n2", "n3"])
	_ok(an["valores"].size() == 4, "a Fábrica acha os 4 valores escritos (propriedade e quanto, duas vezes): %d" % an["valores"].size())
	var r4 := CowFabrica.agrupar(q, gq, ["n2", "n3"], "Cansar", [{"no": "n2", "porta": "quanto", "nome": "fome por segundo"}], {"descricao": "sobe fome e sede", "categoria": "Vida", "icone": "♥"})
	var cx4: CowGrafo = q.caixinhas.get("cansar")
	_ok(r4["ok"] and cx4.entradas.size() == 1 and cx4.entradas[0]["nome"] == "fome por segundo" and cx4.entradas[0]["padrao"] == 1.0, "valor virou entrada com o padrão certo")
	_ok(gq.nos[r4["no"]]["v"].get("fome por segundo") == 1.0 and cx4.categoria == "Vida" and cx4.icone == "♥", "a caixinha usada guarda o valor, categoria e ícone")
	var sa := CowSim.new(CowExemplos.projeto())
	var sb := CowSim.new(q)
	sa.iniciar("inicio")
	sb.iniciar("inicio")
	sa.avancar(40.0)
	sb.avancar(40.0)
	_ok(JSON.stringify(sa.salvar_estado()["entidades"]) == JSON.stringify(sb.salvar_estado()["entidades"]), "com o valor promovido o jogo continua igual")


func _teste_clareira() -> void:
	var p := CowExemplos.projeto()
	var s := CowSim.new(p)
	s.iniciar("clareira")
	_ok(s.hora() == 8, "o jogo começa às 8 h: %d" % s.hora())
	var h: CowEntidade = s.todas("heroi")[0]
	_ok(s.camera["seguir"] == h, "a câmera segue o herói (regra Ao nascer)")
	var antes: Vector3 = h.props["posicao"]
	s.teclas = {"W": true}
	for i in 30:
		s.avancar(1.0 / 30.0)
	s.teclas = {}
	var andou: Vector3 = h.props["posicao"] - antes
	_ok(absf(andou.length() - 4.0) < 0.2, "andou 4 m em 1 s com velocidade 4: %s" % str(andou.length()))
	_ok(andou.x < 0 and andou.z < 0, "W anda para longe da câmera (giro 45): %s" % str(andou))
	var arv: CowEntidade = null
	var md := INF
	for a: CowEntidade in s.todas("arvore"):
		if a.modelo == "arvore":
			var d: float = a.props["posicao"].distance_to(h.props["posicao"])
			if d < md:
				md = d
				arv = a
	s.mudar(h, "posicao", arv.props["posicao"] + Vector3(1.5, 0, 0))
	for i in 3:
		s.tecla("E")
	_ok(arv.props.get("estado") == "toco" and arv.props.get("aparencia") == "toco", "três golpes viram toco: %s" % str(arv.props))
	_ok(h.props["madeira"] == 3.0, "o herói ganhou 3 de madeira: %s" % str(h.props["madeira"]))
	s.tecla("E")
	_ok(arv.props["vida"] == 0.0 and h.props["madeira"] == 3.0, "toco não se corta de novo")
	s.avancar(30.5)
	_ok(arv.props.get("estado") == "" and arv.props.get("aparencia") == "" and arv.props["vida"] == 3.0, "a árvore cresceu de novo depois de 30 s: %s" % str(arv.props))
	var pin: CowEntidade = s.todas("pinheiro")[0]
	s.mudar(h, "posicao", pin.props["posicao"] + Vector3(0, 0, 1.2))
	for i in 3:
		s.tecla("E")
	_ok(pin.props.get("estado") == "toco", "o pinheiro herda a regra da árvore")
	_ok(s.registro.any(func(l: String) -> bool: return l.contains("cresceu")), "registro da árvore crescendo")
	_sem_avisos(s, "clareira")


func _teste_frase() -> void:
	var p := CowExemplos.projeto()
	var linhas := CowFrase.ler(p, p.regras["fome_e_sede"])
	var txt := "\n".join(linhas.map(func(l: Dictionary) -> String: return "  ".repeat(l["nivel"]) + l["texto"]))
	_ok(txt.contains("QUANDO a cada 1 segundos:"), "frase do evento:\n" + txt)
	_ok(txt.contains("SE fome ≥ 100 ou sede ≥ 100:"), "frase da condição")
	_ok(txt.contains("Tirar 5 de vida"), "frase de tirar vida")
	_ok(txt.contains("QUANDO recebe o evento \"beber\":"), "frase do segundo evento")
	var t2 := "\n".join(CowFrase.ler(p, p.caixinhas["crise_climatica"]).map(func(l: Dictionary) -> String: return l["texto"]))
	_ok(t2.contains("QUANDO a caixinha é usada:") and t2.contains("A caixinha termina por \"revolta\""), "frase da caixinha:\n" + t2)
	if OS.get_environment("COW_MOSTRAR_FRASE") == "1":
		print(txt)
		print(t2)


func _medir() -> void:
	for n in [500, 2000, 8000]:
		var p := CowExemplos.projeto()
		p.mundos["inicio"]["entidades"] = [{"modelo": "pessoa", "quantidade": n, "props": {"vida": 100.0}}]
		var s := CowSim.new(p)
		s.iniciar("inicio")
		var t0 := Time.get_ticks_usec()
		s.avancar(10.0)
		var us := Time.get_ticks_usec() - t0
		var cx: int = s.n_caixinhas
		print("MEDIDA: %d pessoas, 10 s de jogo: %.1f ms de processador; %d execuções de regra; %d caixinhas; %.0f mil caixinhas por segundo; %.1f ms por segundo de jogo" % [
			n, us / 1000.0, s.n_eventos, cx, cx / (us / 1000000.0) / 1000.0, us / 10000.0])


func _teste_zoom() -> void:
	# o tamanho das letras anda sem pulos quando o zoom anda, e fica sempre entre a menor e a maior
	for cfg: Dictionary in [CowProjeto.LETRAS_PADRAO, {"densidade": 2.0, "menor": 4.0, "maior": 10.0}, {"densidade": 6.0, "menor": 2.0, "maior": 40.0}]:
		var pior := 0.0
		var fora := 0
		var menor := float(cfg["menor"])
		var maior := maxf(float(cfg["maior"]), menor * 2.5)
		var antes := NAN
		var ppm := 1.0
		while ppm < 4000.0:
			var nv := CowVistaMundo.niveis(ppm, cfg)
			for k in ["a", "b"]:
				if nv[k] < menor - 0.001 or nv[k] > maior + 0.001:
					fora += 1
			var e := lerpf(log(nv["a"]), log(nv["b"]), nv["w"]) / log(2.0)
			if not is_nan(antes):
				pior = maxf(pior, absf(e - antes))
			antes = e
			ppm *= 1.003
		_ok(fora == 0 and pior < 0.06, "letras de %s a %s px sem pulos (maior salto %.4f, fora %d)" % [menor, maior, pior, fora])
	# a caixinha Zoom da câmera respeita os limites do projeto
	var p := CowProjeto.new()
	p.letras["perto"] = 5.0
	p.letras["longe"] = 40.0
	var m := CowProjeto.novo_modelo_vazio("olho", "Olho")
	m["regras"] = ["olho"]
	p.modelos["olho"] = m
	var g := CowGrafo.new()
	g.id = "olho"
	var nasce := g.novo_no("ev.nascer")
	var z1 := g.novo_no("jog.zoom", {"modo": "ver", "valor": 20.0})
	var z2 := g.novo_no("jog.zoom", {"modo": "aproximar", "valor": 2.0})
	var guarda := g.novo_no("dado.mudar", {"propriedade": "visto"})
	var agora := g.novo_no("jog.zoom_agora")
	g.ligar(nasce, "então", z1, ">")
	g.ligar(z1, "então", z2, ">")
	g.ligar(z2, "então", guarda, ">")
	g.ligar(agora, "metros", guarda, "valor")
	var tecla := g.novo_no("ev.tecla", {"tecla": "Z"})
	var z3 := g.novo_no("jog.zoom", {"modo": "afastar", "valor": 100.0})
	g.ligar(tecla, "então", z3, ">")
	p.regras["olho"] = g
	var s := CowSim.new(p)
	var o := s.criar("olho")
	s.avancar(0.1)
	_ok(o.props.get("visto") == 10.0, "ver 20 m e aproximar 2 vezes = 10 m: %s" % str(o.props.get("visto")))
	s.tecla("Z")
	_ok(s.camera["zoom"] == 40.0, "afastar muito para no limite de longe: %s" % str(s.camera["zoom"]))
	_ok(p.checar(g).is_empty(), "regra de zoom sem problemas: %s" % str(p.checar(g)))
	# as letras e o zoom ficam salvos no projeto
	var pasta := OS.get_temp_dir().path_join("cow_teste_zoom")
	p.letras["densidade"] = 5.5
	p.letras["rodinha"] = false
	p.salvar(pasta)
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null and p2.letras["densidade"] == 5.5 and p2.letras["rodinha"] == false and p2.letras["longe"] == 40.0, "letras e zoom salvos e reabertos")


func _teste_materiais() -> void:
	var p := CowProjeto.new()
	p.materiais[18] = {"nome": "Pedra quente", "rampa": "*+#@@@@", "emissao": 2.0, "brilho": 1.3}
	p.materiais[10] = {"rugosidade": 0.2}
	p.cores[28] = {"nome": "Lava", "cor": Color(1.0, 0.3, 0.0)}
	p.aplicar_catalogo()
	_ok(Catalogo.id_de("pedra QUENTE") == 18 and Catalogo.id_de("Água") == 14, "acha material pelo nome, sem ligar para acento")
	_ok(Catalogo.rampas()[18 * 7] == Catalogo.GLIFOS.find("*"), "as letras do material novo vão para o shader")
	_ok(Catalogo.paleta()[28].is_equal_approx(Vector3(1.0, 0.3, 0.0)), "a cor nova vai para a paleta")
	_ok(Catalogo.material(10)["nome"] == "Pedra" and is_equal_approx(Catalogo.material(10)["rugosidade"], 0.2), "mudar um material pronto guarda o resto dele")
	_ok(is_equal_approx(Catalogo.campo("emissao", 0.0)[18], 2.0) and is_equal_approx(Catalogo.campo("brilho", 1.0)[18], 1.3), "emissão e brilho do material novo")
	var m := CowProjeto.novo_modelo_vazio("pedra", "Pedra")
	m["regras"] = ["pedra"]
	p.modelos["pedra"] = m
	var g := CowGrafo.new()
	g.id = "pedra"
	var nasce := g.novo_no("ev.nascer")
	var troca := g.novo_no("jog.material", {"de": "pedra", "para": "Pedra quente"})
	g.ligar(nasce, "então", troca, ">")
	p.regras["pedra"] = g
	var s := CowSim.new(p)
	var e := s.criar("pedra")
	s.avancar(0.1)
	_ok(e.props.get("troca_material") == {"10": 18}, "Trocar material guarda a troca na entidade: %s" % str(e.props.get("troca_material")))
	_ok(p.checar(g).is_empty(), "regra de material sem problemas")
	var pasta := OS.get_temp_dir().path_join("cow_teste_materiais")
	p.salvar(pasta)
	Catalogo.do_projeto = {}
	Catalogo.cores_do_projeto = {}
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null and Catalogo.id_de("Pedra quente") == 18 and Catalogo.tinta(28)["nome"] == "Lava", "materiais e cores salvos e reabertos")
	Catalogo.do_projeto = {}
	Catalogo.cores_do_projeto = {}


func _teste_efeitos() -> void:
	var p := CowProjeto.new()
	p.efeitos["faisca"] = CowEfeito.novo("faisca", "Faíscas azuis", "Faíscas")
	p.efeitos["boom"] = CowEfeito.novo("boom", "Explosão", "Explosão")
	_ok(not p.resolver_efeito("faiscas AZUIS").is_empty() and not p.resolver_efeito("boom").is_empty(), "acha efeito pelo nome ou id")
	_ok(CowEfeito.peso(p.efeitos["boom"]) <= 400.0, "a explosão pronta tem um limite de letras: %d" % int(CowEfeito.peso(p.efeitos["boom"])))
	var m := CowProjeto.novo_modelo_vazio("mago", "Mago")
	m["regras"] = ["mago"]
	p.modelos["mago"] = m
	var g := CowGrafo.new()
	g.id = "mago"
	var nasce := g.novo_no("ev.nascer")
	var mostra := g.novo_no("fx.mostrar", {"efeito": "Explosão", "duração": 2.0})
	var prende := g.novo_no("fx.prender", {"efeito": "faisca"})
	var errado := g.novo_no("fx.mostrar", {"efeito": "não existe"})
	g.ligar(nasce, "então", mostra, ">")
	g.ligar(mostra, "então", prende, ">")
	g.ligar(prende, "então", errado, ">")
	p.regras["mago"] = g
	var s := CowSim.new(p)
	var e := s.criar("mago", {"posicao": Vector3(2, 0, 3)})
	s.avancar(0.1)
	_ok(s.visuais.size() == 1 and s.visuais[0]["efeito"] == "Explosão" and s.visuais[0]["ponto"] == Vector3(2, 0, 3), "Mostrar efeito pede para a tela, no lugar da entidade: %s" % str(s.visuais))
	_ok(e.props.get("efeito") == "faisca", "Prender efeito põe a propriedade efeito")
	_ok(s.avisos.any(func(a: Dictionary) -> bool: return str(a["texto"]).contains("não existe")), "efeito que não existe vira aviso em português")
	var pasta := OS.get_temp_dir().path_join("cow_teste_efeitos")
	p.salvar(pasta)
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null and p2.efeitos.size() == 2 and (p2.efeitos["boom"]["camadas"] as Array).size() == 2, "efeitos salvos e reabertos")
	# as partículas andam e acabam
	var fx := CowParticulas.new()
	fx.montar(p.efeitos["boom"])
	for i in 6:
		fx.passo(1.0 / 30.0)
	var vivas := 0
	for k: Dictionary in fx._camadas:
		vivas += k["p"].size()
	_ok(vivas > 50, "a explosão soltou letras: %d" % vivas)
	for i in 120:
		fx.passo(1.0 / 30.0)
	_ok(fx.acabou(), "a explosão acaba sozinha")
	fx.free()


func _teste_terreno() -> void:
	var t := CowTerreno.novo(32, 1.0)
	t.esculpir("subir", Vector3.ZERO, 4.0, 1.0)
	_ok(t.altura_em(0, 0) > 0.9 and t.altura_em(6, 6) == 0.0, "subir mexe só dentro do pincel")
	_ok(is_equal_approx(CowTerreno.peso_pincel(3.0, 3.0, 4.0, "quadrado", 0.0), 1.0) and CowTerreno.peso_pincel(3.0, 3.0, 4.0, "redondo", 0.0) == 0.0, "pincel quadrado pega o canto; redondo não")
	for i in 20:
		t.esculpir("nivelar", Vector3.ZERO, 6.0, 0.5, "redondo", 0.0, 0.25)
	_ok(absf(t.altura_em(0, 0) - 0.25) < 0.02 and absf(t.altura_em(1, 1) - 0.25) < 0.02, "nivelar leva até a altura pedida: %.3f" % t.altura_em(0, 0))
	var morro := CowTerreno.novo(32, 1.0)
	morro.esculpir("subir", Vector3.ZERO, 3.0, 6.0, "redondo", 0.0)
	var antes := morro.inclinacao_em(2.5, 0)
	for i in 10:
		morro.esculpir("erosao", Vector3.ZERO, 8.0, 0.5)
	_ok(morro.inclinacao_em(2.5, 0) < antes, "erosão deixa a encosta menos íngreme: %.2f -> %.2f" % [antes, morro.inclinacao_em(2.5, 0)])
	var a := CowTerreno.novo(32, 1.0)
	a.esculpir("subir", Vector3(-8, 0, -8), 2.0, 2.0, "redondo", 0.0)
	a.pintar_pincel(Vector3(-8, 0, -8), 2.0, 3)
	var copia := a.copiar_regiao(Vector2(-11, -11), Vector2(-5, -5))
	a.colar_regiao(copia, Vector2(5, 5))
	_ok(absf(a.altura_em(8, 8) - a.altura_em(-8, -8)) < 0.05 and a.tipo_em(8, 8) == 3, "copiar e colar uma região leva alturas e chão")
	a.elevar_regiao(Vector2(-2, -2), Vector2(2, 2), 1.0, 1.0)
	_ok(is_equal_approx(a.altura_em(0, 0), 1.0) and a.altura_em(4, 4) == 0.0, "subir uma área inteira")


func _teste_pincel_e_carimbo() -> void:
	var p := CowProjeto.new()
	for k in ["arvore", "pedra"]:
		p.modelos[k] = CowProjeto.novo_modelo_vazio(k, k.capitalize())
	var t := CowTerreno.novo(40, 1.0)
	var pc := CowPincel.novo("floresta", "Floresta")
	pc["elementos"] = [CowPincel.elemento("arvore"), CowPincel.elemento("pedra")]
	pc["elementos"][1]["chance"] = 0.25
	pc["semente"] = 4242  # a semente de um pincel novo é sorteada: fixa aqui para o teste não variar
	pc["densidade"] = 0.3
	pc["espaco"] = 1.5
	var ents := []
	var novos := CowPincel.planejar(p, pc, t, ents, Vector3.ZERO, 8.0)
	_ok(novos.size() > 20, "o pincel espalha coisas: %d" % novos.size())
	var arv := novos.filter(func(e: Dictionary) -> bool: return e["modelo"] == "arvore").size()
	_ok(arv > novos.size() * 0.6, "a chance pesa: %d árvores de %d" % [arv, novos.size()])
	var perto := 0
	for i in novos.size():
		for j in range(i + 1, novos.size()):
			if (novos[i]["props"]["posicao"] as Vector3).distance_to(novos[j]["props"]["posicao"]) < 1.49:
				perto += 1
	_ok(perto == 0, "respeita a distância mínima")
	ents.append_array(novos)
	_ok(CowPincel.planejar(p, pc, t, ents, Vector3.ZERO, 8.0).is_empty(), "passar de novo no mesmo lugar não empilha")
	t.pintar_pincel(Vector3(10, 0, 10), 4.0, 3)
	pc["so_chao"] = [3]
	var so := CowPincel.planejar(p, pc, t, [], Vector3(10, 0, 10), 8.0)
	_ok(not so.is_empty() and so.all(func(e: Dictionary) -> bool: return t.tipo_em(e["props"]["posicao"].x, e["props"]["posicao"].z) == 3), "só põe no chão escolhido")
	pc["so_chao"] = []
	_ok(CowPincel.apagar(p, pc, ents, Vector3.ZERO, 3.0) > 0, "botão direito tira as coisas do pincel")
	# a caixinha decide: só onde a altura passa de 0,5
	var cx := CowGrafo.new()
	cx.id = "alto"
	cx.nome = "Só no alto"
	cx.tipo = "caixinha"
	cx.fluxo = false
	cx.fluxo_saidas = []
	cx.entradas = [{"nome": "altura", "tipo": "num", "padrao": 0.0}]
	cx.saidas = [{"nome": "colocar", "tipo": "sim_nao"}]
	var ce := cx.novo_no("cx.entrada")
	var cc := cx.novo_no("log.comparar", {"comparação": ">", "b": 0.5})
	var cs := cx.novo_no("cx.saida")
	cx.ligar(ce, "altura", cc, "a")
	cx.ligar(cc, "sim", cs, "colocar")
	p.caixinhas["alto"] = cx
	t.esculpir("subir", Vector3(-10, 0, -10), 4.0, 2.0, "redondo", 0.0)
	pc["caixinha"] = "alto"
	pc["inclinacao_max"] = 5.0
	var sim := CowSim.new(p, 1)
	var alto := CowPincel.planejar(p, pc, t, [], Vector3(-10, 0, -10), 9.0, sim)
	_ok(not alto.is_empty() and alto.all(func(e: Dictionary) -> bool: return t.altura_em(e["props"]["posicao"].x, e["props"]["posicao"].z) > 0.5), "a caixinha do pincel decide ponto por ponto: %d" % alto.size())
	# carimbo: girar 90 graus leva o que estava a leste para o norte
	var c := CowCarimbo.novo("cabana", "Cabana", [{"modelo": "pedra", "nome": "", "props": {"posicao": Vector3(4, 0, 2), "giro": 10.0}}], Vector2(4, 4))
	var pos: Vector3 = CowCarimbo.planejar(c, Vector2(10, 10), 0.0)[0]["props"]["posicao"]
	_ok(pos.is_equal_approx(Vector3(12, 0, 10)), "carimbo no lugar: %s" % pos)
	var g90: Dictionary = CowCarimbo.planejar(c, Vector2(10, 10), 90.0)[0]
	_ok((g90["props"]["posicao"] as Vector3).is_equal_approx(Vector3(10, 0, 8)) and is_equal_approx(g90["props"]["giro"], 100.0), "carimbo girado 90: %s" % g90["props"])
	c["variar"]["faltar"] = 1.0
	_ok(CowCarimbo.planejar(c, Vector2.ZERO, 0.0).is_empty(), "variação: coisas podem faltar")
	p.pinceis["floresta"] = pc
	p.carimbos["cabana"] = c
	var pasta := OS.get_temp_dir().path_join("cow_teste_pinceis")
	p.salvar(pasta)
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null and p2.pinceis.has("floresta") and p2.carimbos["cabana"]["entidades"][0]["props"]["posicao"] is Vector3, "pincéis e carimbos salvos e reabertos")


## Carimbo ligado: duas cópias (uma girada e maior); mexer numa e mandar para o carimbo muda a outra;
## o que foi solto não muda; o que faltou pelo acaso continua no carimbo.
func _teste_carimbo_ligado() -> void:
	var c := CowCarimbo.novo("casa", "Casa", [
		{"modelo": "mesa", "nome": "", "props": {"posicao": Vector3(2, 0, 2), "giro": 0.0}},
		{"modelo": "cadeira", "nome": "", "props": {"posicao": Vector3(3, 0, 2), "giro": 90.0}}], Vector2(4, 4))
	var w := {"entidades": []}
	(w["entidades"] as Array).append_array(CowCarimbo.por_ligado(w, c, Vector2(10, 10), 0.0, 1.0, 5))
	(w["entidades"] as Array).append_array(CowCarimbo.por_ligado(w, c, Vector2(-20, 0), 90.0, 2.0, 6))
	var ents: Array = w["entidades"]
	_ok(ents.size() == 4 and CowCarimbo.quantas_copias(w, "casa") == 2 and CowCarimbo.copia_de(ents[0]) != CowCarimbo.copia_de(ents[2]), "carimbo ligado: duas cópias, cada coisa sabe de qual é")
	# na cópia 1: a cadeira anda 1 m e um baú posto dentro do contorno entra nela; uma árvore que já estava
	# ali (solta) e um vaso fora não entram
	var c1 := CowCarimbo.copia_de(ents[0])
	(ents[1]["props"] as Dictionary)["posicao"] = Vector3(11, 0, 11)
	ents.append({"modelo": "arvore", "nome": "", "props": {"posicao": Vector3(8.5, 0, 9.5), "giro": 0.0}})
	var bau := {"modelo": "bau", "nome": "", "props": {"posicao": Vector3(9, 0, 9), "giro": 0.0}}
	_ok(CowCarimbo.copia_em(w, {"casa": c}, Vector2(9, 9)) == c1 and CowCarimbo.copia_em(w, {"casa": c}, Vector2(30, 30)) == "", "o ponto dentro do contorno de uma cópia acha a cópia")
	CowCarimbo.juntar(w, bau, c1)
	ents.append(bau)
	ents.append({"modelo": "vaso", "nome": "", "props": {"posicao": Vector3(30, 0, 30), "giro": 0.0}})
	_ok(CowCarimbo.guardar_copia(w, c, c1) == 3, "mandar a cópia: o carimbo fica com mesa, cadeira mexida e o baú juntado (a árvore solta não)")
	var cad: Dictionary = (c["entidades"] as Array).filter(func(e: Dictionary) -> bool: return e["modelo"] == "cadeira")[0]
	_ok((cad["props"]["posicao"] as Vector3).is_equal_approx(Vector3(3, 0, 3)) and not cad.has("carimbo"), "a cadeira ficou no carimbo onde foi posta na cópia (%s)" % cad["props"]["posicao"])
	# a outra cópia (girada 90 e com o dobro do tamanho) se refaz com o baú
	var c2 := CowCarimbo.copia_de(ents[2])
	_ok(CowCarimbo.atualizar_copias(w, c, c1) == 1, "as outras cópias se refazem")
	var da2: Array = (w["entidades"] as Array).filter(func(e: Dictionary) -> bool: return CowCarimbo.copia_de(e) == c2)
	var bau2: Array = da2.filter(func(e: Dictionary) -> bool: return e["modelo"] == "bau")
	var esperado: Vector3 = CowCarimbo.planejar(c, Vector2(-20, 0), 90.0, 2.0, 6).filter(func(e: Dictionary) -> bool: return e["modelo"] == "bau")[0]["props"]["posicao"]
	_ok(da2.size() == 3 and bau2.size() == 1 and (bau2[0]["props"]["posicao"] as Vector3).is_equal_approx(esperado) and is_equal_approx(float(bau2[0]["props"]["tamanho"]), 2.0), "a cópia girada e maior ganhou o baú no lugar certo")
	# soltar: a coisa solta não muda mais
	var mesa2: Dictionary = da2.filter(func(e: Dictionary) -> bool: return e["modelo"] == "mesa")[0]
	mesa2.erase("carimbo")
	(mesa2["props"] as Dictionary)["posicao"] = Vector3(-50, 0, -50)
	CowCarimbo.atualizar_copias(w, c)
	_ok((w["entidades"] as Array).has(mesa2) and (mesa2["props"]["posicao"] as Vector3).is_equal_approx(Vector3(-50, 0, -50)), "o que foi solto fica onde está")
	# faltar: a coisa que não saiu numa cópia pelo acaso não some do carimbo ao mandar a cópia
	var c3 := CowCarimbo.novo("vila", "Vila", [], Vector2(10, 10))
	for i in 12:
		(c3["entidades"] as Array).append({"modelo": "casa%d" % i, "nome": "", "props": {"posicao": Vector3(i % 4 * 2 + 1, 0, i / 4 * 3 + 1), "giro": 0.0}})
	c3["variar"]["faltar"] = 0.5
	var w3 := {"entidades": []}
	(w3["entidades"] as Array).append_array(CowCarimbo.por_ligado(w3, c3, Vector2.ZERO, 0.0, 1.0, 11))
	var saiu := (w3["entidades"] as Array).size()
	var cid3 := CowCarimbo.copia_de(w3["entidades"][0])
	_ok(saiu < 12 and CowCarimbo.guardar_copia(w3, c3, cid3) == 12, "faltar: a vila tinha %d de 12 casas e o carimbo continua com as 12" % saiu)
	CowCarimbo.soltar_copia(w3, cid3)
	_ok(CowCarimbo.quantas_copias(w3, "vila") == 0 and (w3["entidades"] as Array).all(func(e: Dictionary) -> bool: return not e.has("carimbo")), "soltar a cópia toda")


## Rocha escavável: o morro vira rocha, cava uma caverna (chão e teto na colisão), enche em cima do chão
## liso, a camada de baixo não se cava, desfazer volta, e o arquivo guarda o fundo.
func _teste_rocha() -> void:
	var p := CowProjeto.new()
	p.pasta = OS.get_temp_dir().path_join("cow_teste_rocha")
	DirAccess.make_dir_recursive_absolute(p.pasta.path_join("pecas"))
	var t := CowTerreno.novo(48, 1.0)
	t.esculpir("subir", Vector3(8, 0, 8), 6.0, 6.0, "redondo", 0.0)
	var h0 := t.altura_em(8, 8)
	var w := {"entidades": [{"modelo": "pedra", "nome": "", "props": {"posicao": Vector3(8, 0, 8)}}]}
	var antes := {}
	var r := CowRocha.do_chao(p, w, "ilha", t, Vector2(2, 2), Vector2(14, 14), 1, antes)
	var peca := CowRocha.nome_pedaco("ilha", Vector2i(1, 1))
	var m := CowRocha.modelo(p, peca)
	_ok(int(r[0]) == 4 and int(r[1]) > 400 and m != null and p.modelos.has("rocha"), "rocha: o morro virou %d pedaços e %d colunas" % [int(r[0]), int(r[1])])
	_ok(t.altura_em(8, 8) < h0 - 2.0, "rocha: o chão do mapa desceu para baixo da rocha (%.1f → %.1f)" % [h0, t.altura_em(8, 8)])
	var pedra: Dictionary = w["entidades"][0]
	_ok(absf(t.altura_em(8, 8) + (pedra["props"]["posicao"] as Vector3).y - h0) < 0.01, "rocha: a pedra que estava em cima ficou na mesma altura")
	# a altura do topo da rocha bate com o morro (meio cubinho de erro)
	var col := Vector2i(0, 0)  # o canto (8, 8) é o cubinho (0, 0) do pedaço (1, 1)
	var topo := -1
	for c: Vector3i in m.cubos:
		if c.x == col.x and c.z == col.y:
			topo = maxi(topo, c.y)
	_ok(absf((CowRocha.base_de(m) + topo + 1) * CowRocha.VOX - h0) <= CowRocha.VOX * 0.75, "rocha: o topo bate com o morro (%.2f × %.2f)" % [(CowRocha.base_de(m) + topo + 1) * CowRocha.VOX, h0])
	# o raio de cima acha a rocha no topo
	var hit := CowRocha.raio(p, w, Vector3(8.2, 60, 8.2), Vector3.DOWN)
	_ok(not hit.is_empty() and absf((hit["ponto"] as Vector3).y - h0) < 0.8 and (hit["normal"] as Vector3i) == Vector3i(0, 1, 0), "rocha: o raio acha o topo (y %.2f, normal %s)" % [float((hit.get("ponto", Vector3.ZERO) as Vector3).y), str(hit.get("normal"))])
	# cava uma caverna no meio da rocha: a coluna fica com chão e teto
	var meio := Vector3(8.25, (CowRocha.base_de(m) + 4) * CowRocha.VOX, 8.25)
	var traco := {}
	var mud := CowRocha.mexer(p, w, "ilha", t, meio, 1.2, "cavar", 0, 1, traco)
	CowRocha.salvar(p)
	var vol := CowVolume.de_cubos(m.cubos, CowRocha.VOX)
	var fx: PackedFloat32Array = vol["col"][0 + 0 * int(vol["nx"])]
	_ok(not mud.is_empty() and fx.size() >= 4, "rocha: a caverna tem chão e teto na colisão (%d faixas)" % (fx.size() / 2))
	# a camada de baixo não se cava
	CowRocha.mexer(p, w, "ilha", t, Vector3(8.25, CowRocha.base_de(m) * CowRocha.VOX, 8.25), 3.0, "cavar", 0, 1)
	_ok(m.cubos.has(Vector3i(0, 0, 0)), "rocha: a camada de baixo segura o pedaço (não se cava)")
	# encher em cima do chão liso cria um pedaço novo
	var n0 := CowRocha.pedacos(w).size()
	CowRocha.mexer(p, w, "ilha", t, Vector3(-12, 0.5, -12), 1.5, "encher", Modelo.valor(9, 2), 1)
	_ok(CowRocha.pedacos(w).size() == n0 + 1, "rocha: encher no chão liso cria pedra nova")
	# desfazer: o pedaço volta como estava antes do traço
	_ok(str(antes.get(peca, "x")) == "", "rocha: desfazer o \"virar rocha\" apaga o pedaço novo")
	var era: Array = traco[peca]
	CowRocha.restaurar(p, peca, era)
	_ok(m.cubos.size() == era.size() / 4, "rocha: desfazer volta os cubinhos")
	# o arquivo guarda o fundo
	CowRocha.salvar(p)
	var m2 := Modelo.abrir(str(p.pecas[peca]))
	_ok(m2 != null and CowRocha.base_de(m2) == CowRocha.base_de(m) and m2.cubos.size() == m.cubos.size(), "rocha: o arquivo guarda o fundo e os cubinhos")
	# a casca olha o vizinho: a parede entre dois pedaços cheios não vira face
	var so := CowMalhas.de_cubos(m.cubos, CowRocha.VOX)
	var com := CowRocha.construir(p, peca, m)
	_ok(com.get_surface_count() == 1 and so.surface_get_array_len(0) > com.surface_get_array_len(0), "rocha: sem emenda entre pedaços (%d → %d pontos)" % [so.surface_get_array_len(0), com.surface_get_array_len(0)])
	CowRocha.esquecer()


## O relógio: começa na hora escolhida, "Ir até a hora" dorme até de manhã (o dia vira e avisa), a
## espera de 5 s não pula, e o save guarda o relógio.
func _teste_relogio() -> void:
	var p := CowProjeto.new()
	p.calendario["segundos_por_hora"] = 10.0
	p.calendario["hora_inicial"] = 20.0
	var m := CowProjeto.novo_modelo_vazio("cama", "Cama")
	m["regras"] = ["dormir", "dia_novo"]
	p.modelos["cama"] = m
	var g := CowGrafo.new()
	g.id = "dormir"
	var nasce := g.novo_no("ev.nascer")
	var vai := g.novo_no("tmp.ir_hora", {"hora": 6.0})
	var espera := g.novo_no("ctl.esperar", {"segundos": 5.0})
	var marca := g.novo_no("dado.somar", {"propriedade": "esperou", "quanto": 1.0})
	g.ligar(nasce, "então", vai, ">")
	g.ligar(vai, "então", espera, ">")
	g.ligar(espera, "depois", marca, ">")
	p.regras["dormir"] = g
	var g2 := CowGrafo.new()
	g2.id = "dia_novo"
	var nd := g2.novo_no("ev.novo_dia")
	var conta := g2.novo_no("dado.somar", {"propriedade": "dias", "quanto": 1.0})
	g2.ligar(nd, "então", conta, ">")
	p.regras["dia_novo"] = g2
	var s := CowSim.new(p)
	_ok(s.hora() == 20, "relógio: começa às 20 h (hora escolhida)")
	var c := s.criar("cama")
	s.avancar(0.2)
	_ok(s.hora() == 6 and s.dia() == 2, "relógio: \"Ir até a hora\" dormiu até as 6 do dia 2 (%d h, dia %d)" % [s.hora(), s.dia()])
	_ok(float(c.props.get("dias", 0.0)) >= 1.0, "relógio: a virada do dia avisou \"A cada novo dia\"")
	_ok(float(c.props.get("esperou", 0.0)) == 0.0, "relógio: a espera de 5 s não pulou junto")
	s.avancar(5.0)
	_ok(float(c.props.get("esperou", 0.0)) == 1.0, "relógio: a espera terminou no tempo dela")
	var sv := CowSalvar.foto(s)
	_ok(sv.has("relogio") and float(sv["relogio"]) > 0.0, "relógio: o save guarda o adiantamento")


## O que a varredura achou faltando: clima por estação, virar para alguém, pausar, câmera lenta, sair e
## novo jogo.
func _teste_varredura() -> void:
	var p := CowProjeto.new()
	p.calendario["segundos_por_hora"] = 1.0
	p.calendario["dias_por_estacao"] = 1
	p.climas["neve"] = CowClima.novo("neve", "Neve")
	var wid := "w"
	p.mundos[wid] = {"id": wid, "nome": "W", "entidades": [], "climas": [{"clima": "", "chance": 1.0}, {"clima": "neve", "chance": 1000.0, "estacoes": "Inverno"}]}
	p.mundo_inicial = wid
	var s := CowSim.new(p)
	var neve_fora := 0
	for i in 40:
		if CowClima.sortear(s, p.mundos[wid]["climas"]) == "neve":
			neve_fora += 1
	s.adiantar_relogio(24.0 * 3.0)  # dia 4: inverno (1 dia por estação)
	var neve_inverno := 0
	for i in 40:
		if CowClima.sortear(s, p.mundos[wid]["climas"]) == "neve":
			neve_inverno += 1
	_ok(s.estacao() == "Inverno" and neve_fora == 0 and neve_inverno > 30, "clima por estação: neve só no inverno (%d fora, %d no inverno)" % [neve_fora, neve_inverno])
	# caixinhas: virar para, pausar, velocidade, sair, novo jogo
	var m := CowProjeto.novo_modelo_vazio("npc", "NPC")
	m["regras"] = ["r"]
	p.modelos["npc"] = m
	var g := CowGrafo.new()
	g.id = "r"
	var nasce := g.novo_no("ev.nascer")
	var vira := g.novo_no("esp.virar_para", {"ponto": Vector3(10, 0, 0)})
	var pausa := g.novo_no("tmp.pausar_jogo", {"pausar": true})
	var lento := g.novo_no("tmp.velocidade", {"velocidade": 0.3})
	var novo := g.novo_no("jog.novo_jogo")
	g.ligar(nasce, "então", vira, ">")
	g.ligar(vira, "então", pausa, ">")
	g.ligar(pausa, "então", lento, ">")
	g.ligar(lento, "então", novo, ">")
	p.regras["r"] = g
	var s2 := CowSim.new(p)
	var n := s2.criar("npc", {"posicao": Vector3.ZERO})
	s2.avancar(0.1)
	_ok(absf(float(n.props.get("giro", 0.0)) - 90.0) < 0.5, "virar para: olha para o ponto (giro %.0f)" % float(n.props.get("giro", 0.0)))
	_ok(s2.jogo_pausado and is_equal_approx(s2.velocidade_jogo, 0.3) and s2.pedido == "recomecar", "pausar o jogo, câmera lenta e novo jogo chegam em quem roda o jogo")


## Cavar a rocha durante o jogo: a picareta tira pedra (e diz de que era), a colisão abre, o projeto não
## muda, o save guarda o buraco, "Pôr pedra" tapa e cria pedra no chão liso.
func _teste_rocha_jogo() -> void:
	var p := CowProjeto.new()
	p.pasta = OS.get_temp_dir().path_join("cow_teste_rocha_jogo")
	DirAccess.make_dir_recursive_absolute(p.pasta.path_join("pecas"))
	var t := CowTerreno.novo(48, 1.0)
	t.esculpir("subir", Vector3(8, 0, 8), 7.0, 6.0, "redondo", 0.0)
	var w := {"id": "w", "nome": "W", "entidades": []}
	CowRocha.do_chao(p, w, "w", t, Vector2(-4, -4), Vector2(12, 12), 1)
	CowRocha.salvar(p)
	w["terreno"] = t.para_json()
	p.mundos["w"] = w
	p.mundo_inicial = "w"
	var peca := CowRocha.nome_pedaco("w", Vector2i(0, 0))
	var antes_editor := CowRocha.modelo(p, peca).cubos.size()
	# o ponto: no alto do morro, meio metro para dentro da rocha
	var alto := Vector3i(-1, -1, -1)
	for c: Vector3i in CowRocha.modelo(p, peca).cubos:
		if c.y > alto.y:
			alto = c
	var ponto := Vector3((alto.x + 0.5) * CowRocha.VOX, (CowRocha.base_de(CowRocha.modelo(p, peca)) + alto.y) * CowRocha.VOX, (alto.z + 0.5) * CowRocha.VOX)
	# um veio de ouro pequeno ali dentro (pintado no editor)
	CowRocha.mexer(p, w, "w", t, ponto + Vector3(0, -0.3, 0), 0.5, "pintar", Modelo.valor(9, 6), 1)
	CowRocha.salvar(p)
	antes_editor = CowRocha.modelo(p, peca).cubos.size()
	# nas regras o ponto é como "posicao": y acima do chão do terreno
	var ponto_regra := ponto - Vector3(0, t.altura_em(ponto.x, ponto.z), 0)
	var m := CowProjeto.novo_modelo_vazio("mineiro", "Mineiro")
	m["regras"] = ["minerar"]
	p.modelos["mineiro"] = m
	var g := CowGrafo.new()
	g.id = "minerar"
	var nasce := g.novo_no("ev.nascer")
	var cava := g.novo_no("ter.cavar_rocha", {"ponto": ponto_regra, "raio": 1.2})
	var guarda := g.novo_no("dado.mudar", {"propriedade": "saiu"})
	var guarda2 := g.novo_no("dado.mudar", {"propriedade": "material"})
	var guarda3 := g.novo_no("dado.mudar", {"propriedade": "ouro"})
	g.ligar(nasce, "então", cava, ">")
	g.ligar(cava, "então", guarda, ">")
	g.ligar(cava, "cubinhos", guarda, "valor")
	g.ligar(guarda, "então", guarda2, ">")
	g.ligar(cava, "material", guarda2, "valor")
	g.ligar(guarda2, "então", guarda3, ">")
	g.ligar(cava, "quantos desse", guarda3, "valor")
	p.regras["minerar"] = g
	CowRocha.jogo_limpar()
	var s := CowSim.new(p)
	s.iniciar("w")
	var mi := s.criar("mineiro", {"posicao": Vector3(0, 0, 20)})
	s.avancar(0.1)
	var rocha_e: CowEntidade = null
	for e: CowEntidade in s.entidades.values():
		if CowRocha.base_de_versao(str(e.props.get("aparencia", ""))) == peca:
			rocha_e = e
	_ok(float(mi.props.get("saiu", 0.0)) > 10.0 and str(mi.props.get("material", "")) == "Veio de ouro" and float(mi.props.get("ouro", 0.0)) < float(mi.props.get("saiu", 0.0)), "minerar: a picareta tirou %d cubinhos e achou o veio (%s: %d)" % [int(float(mi.props.get("saiu", 0.0))), str(mi.props.get("material", "")), int(float(mi.props.get("ouro", 0.0)))])
	_ok(rocha_e != null and str(rocha_e.props["aparencia"]).contains("#"), "minerar: o pedaço virou uma versão da partida (%s)" % (str(rocha_e.props["aparencia"]) if rocha_e else "?"))
	_ok(CowRocha.modelo(p, peca).cubos.size() == antes_editor, "minerar: o projeto não muda (só a partida)")
	var vol := CowVolume.da_peca(p, str(rocha_e.props["aparencia"])) if rocha_e else {}
	_ok(not vol.is_empty() and CowRocha.modelo_jogo(p, str(rocha_e.props["aparencia"])).cubos.size() < antes_editor, "minerar: a colisão usa a rocha cavada")
	_ok(not (CowMalhas.da_peca(p, str(rocha_e.props["aparencia"])) as Array).is_empty(), "minerar: a malha da versão sai")
	# save: o buraco volta
	var sv := CowSalvar.foto(s)
	var cavada := CowRocha.modelo_jogo(p, str(rocha_e.props["aparencia"])).cubos.size()
	CowRocha.jogo_limpar()
	_ok(CowRocha.modelo_jogo(p, str(rocha_e.props["aparencia"])).cubos.size() == antes_editor, "minerar: limpar a partida volta a rocha do projeto")
	CowRocha.jogo_do_save(sv.get("rocha"))
	_ok(CowRocha.modelo_jogo(p, str(rocha_e.props["aparencia"])).cubos.size() == cavada, "minerar: o save guarda o buraco")
	# pôr pedra: tapa o buraco e cria pedra no chão liso
	var r := CowRocha.mexer_jogo(s, ponto, 1.2, "encher", Modelo.valor(9, 2))
	var n_antes := s.entidades.size()
	var r2 := CowRocha.mexer_jogo(s, Vector3(-20, 0.5, -20), 1.0, "encher", Modelo.valor(9, 2))
	_ok(int(r["cubinhos"]) > 10 and int(r2["cubinhos"]) > 0 and s.entidades.size() == n_antes + 1, "pôr pedra: tapa o buraco e nasce pedra nova no chão liso")
	_ok(CowRocha.em_jogo(s, Vector3(-20, 0.3, -20)) >= 0 and CowRocha.em_jogo(s, Vector3(-20, 30, -20)) < 0, "tem rocha?: sim onde pôs, não no ar")
	CowRocha.jogo_limpar()
	CowRocha.esquecer()


func _teste_construcao() -> void:
	var p := CowProjeto.new()
	CowConstrucao.preparar(p)
	_ok(p.modelos.has("parede") and p.modelos.has("porta") and p.regras.has("porta_abre"), "a construção cria os modelos e a regra da porta")
	for f: String in CowConstrucao.FORMAS:
		var m: Array = CowConstrucao.malha(f, {"aberturas": [{"tipo": "porta", "centro": 0.0, "largura": 1.0, "altura": 2.1, "base": 0.0}]} if f == "@parede" else {})
		_ok(m[0] is ArrayMesh and (m[0] as ArrayMesh).get_surface_count() == 1, "a forma %s vira malha" % f)
	var parede := {"posicao": Vector3(0, 0, 0), "giro": 0.0, "comprimento": 6.0}
	var r := CowConstrucao.abrir(p, parede, Vector3(0.2, 0, 0.1), "porta")
	_ok(not r.is_empty() and (r["aberturas"] as Array).size() == 1 and r["modelo"] == "porta", "abre uma porta na parede")
	parede["aberturas"] = r["aberturas"]
	_ok(CowConstrucao.abrir(p, parede, Vector3(0.5, 0, 0), "janela").is_empty(), "não abre outra em cima da porta")
	# andar contra a parede: para nela; pela porta aberta: passa
	var m := CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	m["regras"] = ["anda"]
	p.modelos["bicho"] = m
	var g := CowGrafo.new()
	g.id = "anda"
	var cada := g.novo_no("ev.cada", {"segundos": 0.1})
	var mv := g.novo_no("esp.mover", {"direção": Vector3(0, 0, -1), "distância": 0.2})
	g.ligar(cada, "então", mv, ">")
	p.regras["anda"] = g
	var s := CowSim.new(p)
	var w := s.criar("parede", {"posicao": Vector3(0, 0, 0), "giro": 0.0, "comprimento": 6.0, "aberturas": r["aberturas"]})
	var porta := s.criar(r["modelo"], r["props"])
	var b1 := s.criar("bicho", {"posicao": Vector3(2.0, 0, 2.0)})
	var b2 := s.criar("bicho", {"posicao": Vector3(r["aberturas"][0]["centro"], 0, 2.0)})
	s.avancar(3.0)
	_ok(b1.props["posicao"].z > 0.1, "a parede segura quem anda contra ela: z = %.2f" % b1.props["posicao"].z)
	_ok(b2.props["posicao"].z > 0.1, "a porta fechada também segura: z = %.2f" % b2.props["posicao"].z)
	s.interagir(null, porta)
	s.avancar(3.0)
	_ok(porta.props.get("aberta") == true, "E na porta abre (regra Porta abre e fecha)")
	_ok(b2.props["posicao"].z < -1.0, "pela porta aberta passa: z = %.2f" % b2.props["posicao"].z)
	_ok(b1.props["posicao"].z > 0.1, "pela parede continua sem passar")
	_ok(not s.livre(null, Vector3(2, 0, 0)) and s.livre(null, Vector3(2, 0, 3)), "Cabe aqui? responde certo")
	_ok(w.viva, "a parede é uma coisa comum do mundo")
	# caixinhas de construção
	var p2 := CowProjeto.new()
	var m2 := CowProjeto.novo_modelo_vazio("mestre", "Mestre de obras")
	m2["regras"] = ["obra"]
	p2.modelos["mestre"] = m2
	var g2 := CowGrafo.new()
	g2.id = "obra"
	var n0 := g2.novo_no("ev.nascer")
	var n1 := g2.novo_no("con.piso", {"meio": Vector3(10, 0, 10), "largura": 5.0, "fundo": 4.0})
	var n2 := g2.novo_no("con.parede", {"de": Vector3(7.5, 0, 8), "até": Vector3(12.5, 0, 8)})
	var n3 := g2.novo_no("con.abertura", {"ponto": Vector3(10, 0, 8), "tipo": "janela"})
	var n4 := g2.novo_no("con.telhado", {"meio": Vector3(10, 0, 10), "largura": 5.0, "fundo": 4.0, "altura": 3.0})
	g2.ligar(n0, "então", n1, ">")
	g2.ligar(n1, "então", n2, ">")
	g2.ligar(n2, "então", n3, ">")
	g2.ligar(n2, "parede", n3, "parede")
	g2.ligar(n3, "então", n4, ">")
	p2.regras["obra"] = g2
	var s2 := CowSim.new(p2)
	s2.criar("mestre")
	s2.avancar(0.1)
	_ok(s2.todas("piso").size() == 1 and s2.todas("parede").size() == 1 and s2.todas("janela").size() == 1 and s2.todas("telhado").size() == 1, "as caixinhas de construção constroem uma casinha")
	_ok((s2.todas("parede")[0].props.get("aberturas") as Array).size() == 1, "a janela abriu o buraco na parede")
	_ok(s2.avisos.is_empty(), "sem avisos: %s" % str(s2.avisos))


## Andar em cima e dentro das coisas: escada e piso do andar de cima, ponte de cubinhos (passa por baixo,
## anda em cima, cai da ponta), caverna (parede, teto, bate a cabeça) e ilha no alto (cai em cima dela).
func _teste_volumes() -> void:
	var p := CowProjeto.new()
	CowConstrucao.preparar(p)
	var m := CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	m["regras"] = ["anda"]
	p.modelos["bicho"] = m
	p.modelos["pedra"] = CowProjeto.novo_modelo_vazio("pedra", "Pedra")
	var g := CowGrafo.new()
	g.id = "anda"
	var cada := g.novo_no("ev.cada", {"segundos": 0.1})
	var mv := g.novo_no("esp.mover", {"direção": Vector3(0, 0, 1), "distância": 0.2})
	g.ligar(cada, "então", mv, ">")
	p.regras["anda"] = g
	var s := CowSim.new(p, 1)
	s.terreno = CowTerreno.novo(48, 1.0)
	# a escada sobe de z = -6 (chão) até z = -2 (3 m); o piso do andar de cima vai de z = -2 a 2
	s.criar("escada", {"posicao": Vector3(10, 0, -4) + Vector3(0, 0, 20), "giro": 0.0, "largura": 1.2, "comprimento": 4.0, "altura": 3.0})
	s.criar("piso", {"posicao": Vector3(10, 3, 20), "giro": 0.0, "largura": 4.0, "fundo": 4.0, "espessura": 0.15})
	_ok(s._volumes.size() == 2, "piso e escada são volumes (dá para subir)")
	var b := s.criar("bicho", {"posicao": Vector3(10, 0, 13), "gravidade": 9.8})
	var embaixo := s.criar("bicho", {"posicao": Vector3(11.5, 0, 17)})
	var alturas: Array = []
	for i in 40:
		s.avancar(0.1)
		alturas.append(snappedf(b.props["posicao"].y, 0.01))
	_ok(float(alturas[20]) > 1.0 and float(alturas[20]) < 3.0, "sobe a escada: y = %.2f no meio" % alturas[20])
	_ok(absf(float(b.props["posicao"].y) - 3.0) < 0.01 and b.props["posicao"].z > 18.5, "anda no piso do andar de cima: y = %.2f z = %.2f" % [b.props["posicao"].y, b.props["posicao"].z])
	_ok(embaixo.props["posicao"].z > 20.5 and absf(float(embaixo.props["posicao"].y)) < 0.01, "quem está no térreo passa por baixo do piso: z = %.2f" % embaixo.props["posicao"].z)
	s.avancar(4.0)
	_ok(b.props["posicao"].z > 22.5 and absf(float(b.props["posicao"].y)) < 0.01, "passa da beirada e cai no chão (tem gravidade): y = %.2f" % b.props["posicao"].y)
	# achar caminho de um andar para o outro: do chão até o meio do piso de cima, contornando pela escada
	var gc := CowGrafo.new()
	gc.id = "sobe"
	var cada_c := gc.novo_no("ev.cada", {"segundos": 0.05})
	gc.ligar(cada_c, "então", gc.novo_no("esp.caminhar", {"destino": Vector3(10, 3, 21), "passo": 0.2}), ">")
	p.regras["sobe"] = gc
	var mc0 := CowProjeto.novo_modelo_vazio("visita", "Visita")
	mc0["regras"] = ["sobe"]
	p.modelos["visita"] = mc0
	var v := s.criar("visita", {"posicao": Vector3(14, 0, 12)})
	var cam_v := s.caminho(v, v.props["posicao"], Vector3(10, 3, 21))
	_ok(cam_v.size() >= 2 and absf(float((cam_v[-1] as Vector3).y) - 3.0) < 0.01, "o caminho até o andar de cima passa pela escada (%d pontos)" % cam_v.size())
	s.avancar(8.0)
	_ok(Vector2(v.props["posicao"].x - 10, v.props["posicao"].z - 21).length() < 0.3 and absf(float(v.props["posicao"].y) - 3.0) < 0.01, "e chega lá em cima andando: %s" % str(v.props["posicao"]))
	var cam_b := s.caminho(v, v.props["posicao"], Vector3(13, 0, 21))
	_ok(not cam_b.is_empty() and absf(float((cam_b[-1] as Vector3).y)) < 0.01, "e acha o caminho de volta para o chão")
	# a ponte: uma peça de cubinhos com "forma sólida"
	var ponte := Modelo.new()
	ponte.vox = 0.1
	for x in 40:
		for y in 3:
			for z in 15:
				ponte.cubos[Vector3i(x, y, z)] = 70
	var cam := OS.get_user_data_dir().path_join("teste_volumes/ponte.cubos")
	DirAccess.make_dir_recursive_absolute(cam.get_base_dir())
	ponte.salvar(cam)
	p.pecas["ponte"] = cam
	var mp := CowProjeto.novo_modelo_vazio("ponte", "Ponte")
	mp["aparencia"] = "ponte"
	p.modelos["ponte"] = mp
	var d := CowVolume.da_peca(p, "ponte")
	_ok(d.get("nx") == 40 and d.get("nz") == 15 and (d["col"][0] as PackedFloat32Array) == PackedFloat32Array([0.0, 0.3]), "a peça vira colunas cheias (%s)" % str(d.get("col", [[]])[0]))
	var gx := CowGrafo.new()
	gx.id = "anda_x"
	var cada_x := gx.novo_no("ev.cada", {"segundos": 0.1})
	gx.ligar(cada_x, "então", gx.novo_no("esp.mover", {"direção": Vector3(1, 0, 0), "distância": 0.2}), ">")
	p.regras["anda_x"] = gx
	var mx := CowProjeto.novo_modelo_vazio("bicho_x", "Bicho X")
	mx["regras"] = ["anda_x"]
	p.modelos["bicho_x"] = mx
	var s2 := CowSim.new(p, 1)
	s2.terreno = CowTerreno.novo(48, 1.0)
	var pt := s2.criar("ponte", {"posicao": Vector3(10, 2, 10), "giro": 0.0})
	_ok(not s2._volumes.has(pt.id), "sem \"forma sólida\" é só enfeite")
	s2.mudar(pt, "forma_solida", true)
	_ok(s2._volumes.has(pt.id), "com \"forma sólida\" vira volume")
	_ok(absf(s2.apoio(10, 10, 2.3) - 2.3) < 0.001 and absf(s2.apoio(10, 10, 0.0)) < 0.001, "em cima da ponte fica em 2,3 m; embaixo, no chão")
	_ok(s2.livre(null, Vector3(10, 0, 10)) and not s2.livre(null, Vector3(10, 1.2, 10)), "passa por baixo da ponte, mas não atravessa ela na altura do corpo")
	var em_cima := s2.criar("bicho_x", {"posicao": Vector3(8.4, 2.3, 10), "gravidade": 9.8})
	var por_baixo := s2.criar("bicho_x", {"posicao": Vector3(6, 0, 10.2)})
	s2.avancar(1.5)
	_ok(absf(float(em_cima.props["posicao"].y) - 2.3) < 0.01 and em_cima.props["posicao"].x > 10.5, "anda em cima da ponte: y = %.2f" % em_cima.props["posicao"].y)
	s2.avancar(2.0)
	_ok(em_cima.props["posicao"].x > 12.5 and absf(float(em_cima.props["posicao"].y)) < 0.01, "cai da ponta da ponte: y = %.2f" % em_cima.props["posicao"].y)
	_ok(por_baixo.props["posicao"].x > 12.5 and absf(float(por_baixo.props["posicao"].y)) < 0.01, "o outro passou por baixo: x = %.2f" % por_baixo.props["posicao"].x)
	var pedra := s2.criar("pedra", {"posicao": Vector3(10.5, 6, 10.5), "gravidade": 9.8, "velocidade": Vector3(0, -0.1, 0)})
	s2.avancar(2.0)
	_ok(absf(float(pedra.props["posicao"].y) - 2.3) < 0.02, "o que cai do alto para em cima da ponte: y = %.2f" % pedra.props["posicao"].y)
	# subsolo: um buraco de 3 m cavado no chão, coberto por um piso no nível do chão
	var s4 := CowSim.new(p, 1)
	s4.terreno = CowTerreno.novo(48, 1.0)
	var t4 := s4.terreno
	for j4 in range(14, 22):
		for i4 in range(14, 22):
			t4.alturas[j4 * (t4.n + 1) + i4] = -3.0
	var meio4 := Vector3(t4.canto.x + 18.0, 0, t4.canto.y + 18.0)
	_ok(absf(t4.altura_em(meio4.x, meio4.z) + 3.0) < 0.01, "o buraco tem 3 m")
	s4.criar("piso", {"posicao": meio4 + Vector3(0, 3, 0), "largura": 10.0, "fundo": 10.0, "espessura": 0.2})
	var por_cima := s4.criar("bicho_x", {"posicao": meio4 + Vector3(-6.5, 0, 0.5)})
	var no_porao := s4.criar("bicho_x", {"posicao": meio4 + Vector3(-3, 0, -1)})
	var alturas_m: Array = []
	for k4 in 40:
		s4.avancar(0.1)
		var pc: Vector3 = por_cima.props["posicao"]
		alturas_m.append(snappedf(t4.altura_em(pc.x, pc.z) + pc.y, 0.01))
	var pc2: Vector3 = por_cima.props["posicao"]
	var pp: Vector3 = no_porao.props["posicao"]
	_ok(alturas_m.max() < 0.3 and alturas_m.min() > -0.3 and pc2.x > meio4.x + 1.0, "anda por cima do piso que cobre o buraco sem cair (alturas do mundo %.2f a %.2f)" % [alturas_m.min(), alturas_m.max()])
	_ok(t4.altura_em(pp.x, pp.z) + pp.y <= -1.9 and pp.x > meio4.x + 1.0, "e o do porão anda lá embaixo e para quando a cabeça chega no piso (pés a %.2f m)" % (t4.altura_em(pp.x, pp.z) + pp.y))
	# escada de cubinhos a 45 graus (degraus de 25 cm): dá para subir
	var deg := Modelo.new()
	deg.vox = 0.25
	for x3 in 12:
		for y3 in x3 + 1:
			for z3 in 4:
				deg.cubos[Vector3i(x3, y3, z3)] = 70
	var cam3 := OS.get_user_data_dir().path_join("teste_volumes/degraus.cubos")
	deg.salvar(cam3)
	p.pecas["degraus"] = cam3
	var mdg := CowProjeto.novo_modelo_vazio("degraus", "Degraus")
	mdg["aparencia"] = "degraus"
	p.modelos["degraus"] = mdg
	s2.criar("degraus", {"posicao": Vector3(30, 0, 30), "forma_solida": true})
	var sobe := s2.criar("bicho_x", {"posicao": Vector3(27.8, 0, 30)})
	var subiu := 0.0
	for i3 in 25:
		s2.avancar(0.1)
		subiu = maxf(subiu, float(sobe.props["posicao"].y))
	_ok(subiu > 2.5, "sobe a escada de cubinhos de 45 graus: até y = %.2f" % subiu)
	# a caverna: caixa oca de 4 x 3 x 4 m com uma boca
	var cav := Modelo.new()
	cav.vox = 0.25
	for x in 16:
		for y in 12:
			for z in 16:
				var borda := x == 0 or x == 15 or y == 0 or y == 11 or z == 0 or z == 15
				var boca := z == 0 and x >= 6 and x <= 9 and y >= 1 and y <= 9
				if borda and not boca:
					cav.cubos[Vector3i(x, y, z)] = 70
	var cam2 := OS.get_user_data_dir().path_join("teste_volumes/caverna.cubos")
	cav.salvar(cam2)
	p.pecas["caverna"] = cam2
	var mc := CowProjeto.novo_modelo_vazio("caverna", "Caverna")
	mc["aparencia"] = "caverna"
	p.modelos["caverna"] = mc
	var s3 := CowSim.new(p, 1)
	s3.terreno = CowTerreno.novo(48, 1.0)
	s3.criar("caverna", {"posicao": Vector3(20, 0, 20), "giro": 0.0, "forma_solida": true})
	_ok(absf(s3.apoio(20, 20, 0.0) - 0.25) < 0.001 and absf(s3.teto(20, 20, 0.25) - 2.75) < 0.001, "dentro da caverna: chão a 0,25 m, teto a 2,75 m (%.2f, %.2f)" % [s3.apoio(20, 20, 0.0), s3.teto(20, 20, 0.25)])
	_ok(not s3.livre(null, Vector3(21.9, 0.25, 20)) and s3.livre(null, Vector3(20, 0.25, 18.1)), "a parede da caverna segura; a boca deixa passar")
	var pula := s3.criar("pedra", {"posicao": Vector3(20, 0.25, 20), "gravidade": 9.8, "velocidade": Vector3(0, 8, 0)})
	var mais_alto := 0.0
	for i2 in 20:
		s3.avancar(0.05)
		mais_alto = maxf(mais_alto, float(pula.props["posicao"].y))
	_ok(mais_alto + 1.7 <= 2.76, "pulando lá dentro bate a cabeça no teto (pés até %.2f m)" % mais_alto)
	_ok(absf(float(pula.props["posicao"].y) - 0.25) < 0.02, "e volta para o chão da caverna")
	var gq := CowGrafo.new()
	var nq := gq.novo_no("con.coberto", {"ponto": Vector3(20, 0.25, 20)})
	var rq: Dictionary = s3._calcular(CowQuadro.new(gq, s3.mundo), nq, s3.meta(gq, nq))
	var np2 := gq.novo_no("con.onde_pisa", {"ponto": Vector3(20, 0.0, 20)})
	var rp: Dictionary = s3._calcular(CowQuadro.new(gq, s3.mundo), np2, s3.meta(gq, np2))
	_ok(rq.get("coberto") == true and absf(float(rq.get("altura do teto")) - 2.75) < 0.01 and rp.get("em cima") == true and absf(float(rp.get("altura")) - 0.25) < 0.01, "caixinhas \"Tem teto em cima?\" e \"Onde pisa\" (%s, %s)" % [str(rq), str(rp)])
	var dentro := s3.criar("pedra", {"posicao": Vector3(20, 0.25, 20)})
	var fora := s3.criar("pedra", {"posicao": Vector3(26, 0, 20)})
	var na_boca := s3.criar("pedra", {"posicao": Vector3(20, 0, 14)})
	_ok(not CowIA.linha_livre(s3, fora, dentro, fora.props["posicao"], dentro.props["posicao"]), "a parede da caverna tapa a vista")
	_ok(CowIA.linha_livre(s3, na_boca, dentro, na_boca.props["posicao"], dentro.props["posicao"]), "pela boca da caverna dá para ver dentro")
	_ok(s3.avisos.is_empty() and s2.avisos.is_empty() and s.avisos.is_empty(), "sem avisos")


## Desfazer dos espaços sem desfazer próprio: passos, juntar mudanças seguidas, refazer, e o
## dicionário de cima continua o mesmo (o catálogo de materiais guarda referência a ele).
func _teste_desfazer_geral() -> void:
	var p := CowProjeto.new()
	p.efeitos["fogo"] = {"nome": "Fogo", "camadas": []}
	var d := CowDesfazer.new(p)
	var dic_antes := p.efeitos
	d.comecar("Efeitos")
	p.efeitos["fogo"]["nome"] = "Fogo 2"
	d.mudou("Efeitos")
	p.efeitos["fogo"]["nome"] = "Fogo 3"
	d.mudou("Efeitos")  # logo em seguida: junta com o passo de antes
	d._por["Efeitos"]["quando"] = -100000
	p.efeitos["gelo"] = {"nome": "Gelo", "camadas": []}
	d.mudou("Efeitos")
	_ok(d.desfazer("Efeitos") and not p.efeitos.has("gelo") and p.efeitos["fogo"]["nome"] == "Fogo 3", "desfaz o último passo (o gelo some)")
	_ok(d.desfazer("Efeitos") and p.efeitos["fogo"]["nome"] == "Fogo", "as duas mudanças seguidas voltam num passo só")
	_ok(not d.desfazer("Efeitos"), "não tem mais o que desfazer")
	_ok(d.refazer("Efeitos") and p.efeitos["fogo"]["nome"] == "Fogo 3" and d.refazer("Efeitos") and p.efeitos.has("gelo"), "refaz os dois passos")
	_ok(is_same(p.efeitos, dic_antes), "o dicionário dos efeitos é o mesmo (só o conteúdo volta)")
	p.cores[40] = {"nome": "Roxo", "cor": Color(0.5, 0.1, 0.6)}
	d.comecar("Materiais")
	p.cores[40]["cor"] = Color(0.1, 0.9, 0.1)
	d.mudou("Materiais")
	_ok(d.desfazer("Materiais") and (p.cores[40]["cor"] as Color).is_equal_approx(Color(0.5, 0.1, 0.6)), "desfaz a cor nova em Materiais")
	p.efeitos["x"] = {}
	d.mudou("Efeitos")
	_ok(not d.pode_refazer("Efeitos"), "mudar depois de desfazer limpa o refazer")


## Formato do projeto: o que este Studio não conhece volta igual ao salvar; formato mais novo não abre;
## gravar não deixa arquivo pela metade (.tmp some).
func _teste_formato() -> void:
	var pasta := OS.get_user_data_dir().path_join("teste_formato")
	DirAccess.make_dir_recursive_absolute(pasta)
	var p := CowProjeto.new()
	p.nome = "Formato"
	_ok(p.salvar(pasta), "salva")
	var cab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta.path_join("projeto.cow.json")))
	_ok(int(cab.get("formato", 0)) == CowProjeto.FORMATO and not FileAccess.file_exists(pasta.path_join("projeto.cow.json.tmp")), "grava o formato %d e não sobra .tmp" % CowProjeto.FORMATO)
	cab["coisa_do_futuro"] = {"a": 1}
	FileAccess.open(pasta.path_join("projeto.cow.json"), FileAccess.WRITE).store_string(JSON.stringify(cab))
	var p2 := CowProjeto.abrir(pasta)
	p2.salvar()
	var cab2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pasta.path_join("projeto.cow.json")))
	_ok(cab2.get("coisa_do_futuro") is Dictionary and int(cab2["coisa_do_futuro"]["a"]) == 1, "o que este Studio não conhece volta igual ao salvar")
	cab2["formato"] = CowProjeto.FORMATO + 1
	FileAccess.open(pasta.path_join("projeto.cow.json"), FileAccess.WRITE).store_string(JSON.stringify(cab2))
	var p3 := CowProjeto.abrir(pasta)
	_ok(p3 != null and p3.formato_lido == CowProjeto.FORMATO + 1 and p3.pasta == "", "formato mais novo: avisa e não carrega nada")
	CowProjeto._MIGRACOES[0] = func(c: Dictionary) -> Dictionary:
		c["migrou"] = true
		return c
	_ok(CowProjeto.migrar({"formato": 0}).get("migrou") == true and int(CowProjeto.migrar({"formato": 0})["formato"]) == 1, "as migrações levam um formato antigo até o de agora")
	CowProjeto._MIGRACOES.erase(0)


## O Manual: as páginas leem, os links, caixinhas, espaços, demonstrações e imagens existem; cada
## espaço tem a sua página de ajuda; a busca acha pelo que se quer fazer; as propriedades especiais
## citadas existem no motor; cada página vira BBCode que o RichTextLabel entende.
func _teste_manual() -> void:
	CowManualPaginas.recarregar()
	var todas := CowManualPaginas.todas()
	_ok(todas.size() >= 30, "o Manual tem %d páginas" % todas.size())
	var probs := CowManualPaginas.problemas()
	_ok(probs.is_empty(), "sem links quebrados no Manual: %s" % str(probs.slice(0, 5)))
	var sem: Array = []
	for p: Dictionary in todas.values():
		if str(p["titulo"]) == str(p["id"]) or str(p["resumo"]) == "":
			sem.append(p["id"])
	_ok(sem.is_empty(), "toda página tem título e resumo: %s" % str(sem))
	var falta: Array = []
	for esp: String in CowManualPaginas.ESPACOS:
		if CowManualPaginas.do_espaco(esp) == "":
			falta.append(esp)
	_ok(falta.is_empty(), "todo espaço tem a sua página de ajuda (F1): faltam %s" % str(falta))
	var cats := {}
	for op: Dictionary in CowOps.lista().values():
		if not op["cat"] in CowOps.CATEGORIAS:
			cats[op["cat"]] = true
	_ok(cats.is_empty(), "toda caixinha está num grupo da referência: %s" % str(cats.keys()))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	var ruins: Array = []
	for id: String in todas.keys() + ["inicio", "caixinha:cmb.lancar", "caixinha:ev.mudou"]:
		rt.text = CowManualPaginas.bbcode(id, true)
		if rt.get_parsed_text().strip_edges().length() < 40 or rt.get_parsed_text().contains("[url"):
			ruins.append(id)
	rt.free()
	_ok(ruins.is_empty(), "toda página vira texto certo: %s" % str(ruins))
	var curto := CowManualPaginas.bbcode("cavernas_pontes", false)
	var longo := CowManualPaginas.bbcode("cavernas_pontes", true)
	_ok(longo.length() > curto.length() and curto.contains("parte avançada"), "o avançado aparece só marcado")
	for par: Array in [["pular", "teclas_acoes", "fis.pular"], ["vida em cima da cabeça", "combate", ""], ["chuva", "geracao", "fx.clima"], ["caverna", "cavernas_pontes", "con.coberto"], ["inventário", "inventario", "it.guardar"]]:
		var res := CowManualPaginas.buscar(par[0])
		var ids := res.map(func(x: Dictionary) -> String: return x["id"])
		_ok(ids.slice(0, 4).has(par[1]) and (par[2] == "" or ids.has(par[2])), "procurar \"%s\" acha %s %s (%s)" % [par[0], par[1], par[2], str(ids.slice(0, 6))])
	# as propriedades especiais citadas existem no motor
	var codigo := ""
	for pasta: String in ["res://motor", "res://estudio"]:
		for arq in DirAccess.get_files_at(pasta):
			if arq.ends_with(".gd"):
				codigo += FileAccess.get_file_as_string(pasta.path_join(arq))
	var nao_existem: Array = []
	var re := RegEx.create_from_string("`([a-z_]+)`")
	for linha: String in str(todas["propriedades"]["corpo"]).split("\n"):
		if linha.begins_with("- `"):
			for m in re.search_all(linha):
				if not codigo.contains("\"%s\"" % m.get_string(1)):
					nao_existem.append(m.get_string(1))
	_ok(nao_existem.is_empty(), "as propriedades especiais do Manual existem no motor: faltam %s" % str(nao_existem))


## As demonstrações do Manual: cada uma vira um projeto que abre e roda sem avisos.
func _teste_demos() -> void:
	var base := OS.get_user_data_dir().path_join("teste_demos")
	for id: String in CowManualPaginas.DEMOS:
		var pasta := CowDemos.instalar(id, base, true)
		var p := CowProjeto.abrir(pasta)
		_ok(p != null and p.nome.begins_with("Demonstração"), "a demonstração \"%s\" abre" % id)
		if p == null:
			continue
		var s := CowSim.new(p, 1)
		s.iniciar()
		s.avancar(2.0)
		_ok(s.avisos.is_empty(), "a demonstração \"%s\" roda sem avisos: %s" % [id, str(s.avisos.slice(0, 3))])
		match id:
			"caverna":
				_ok(s._volumes.size() >= 5 and s.todas("explorador").size() == 1, "caverna: ponte, caverna, ilha, escada e piso, e o explorador")
				var ex: CowEntidade = s.todas("explorador")[0]
				s.avancar(14.0)
				_ok(absf(float(ex.props["posicao"].y) - 3.0) < 0.05, "caverna: o explorador sobe a escada até a plataforma (y = %.2f)" % ex.props["posicao"].y)
			"combate":
				_ok(s.todas("boneco").size() == 4 and not p.poderes.is_empty() and p.telas.has("vida_boneco"), "combate: 4 bonecos, o poder e a vida em cima deles")
				var heroi: CowEntidade = s.todas("heroi")[0]
				var alvo: CowEntidade = s.todas("boneco")[0]
				var hp: Vector3 = heroi.props["posicao"]
				var ap: Vector3 = alvo.props["posicao"]
				s.mudar(heroi, "giro", rad_to_deg(atan2(ap.x - hp.x, ap.z - hp.z)))
				s.mudar(heroi, "posicao", ap - Vector3(ap.x - hp.x, 0, ap.z - hp.z).normalized() * 1.2)
				s.tecla("F")
				s.avancar(0.3)
				_ok(float(alvo.props.get("vida", 100.0)) < 100.0, "combate: F acerta o boneco na frente (vida %.0f)" % float(alvo.props.get("vida", 100.0)))
			"conversa":
				_ok(p.conversas.has("ana") and p.missoes.has("lenha") and s.todas("ana").size() == 1, "conversa: a Ana, a conversa e a missão")
				s.interagir(s.todas("heroi")[0], s.todas("ana")[0])
				s.avancar(0.1)
				_ok(not s.conversa.is_empty() and str(s.conversa.get("id", s.conversa.get("conversa", ""))) != "", "conversa: E na Ana começa a conversa (%s)" % str(s.conversa.keys()))
	var de_novo := CowDemos.instalar("combate", base)
	_ok(de_novo == base.path_join("demonstracoes/combate"), "abrir de novo usa a mesma (com o que mudou)")


## Exportar sem os modelos de exportação: a pasta leva o motor (sem testes, documentos e projetos), o
## programa ao lado e atalhos com caminhos relativos (a pasta pode ir para outro lugar).
func _teste_exportar_portatil() -> void:
	var dest := OS.get_user_data_dir().path_join("teste_exportar")
	DirAccess.make_dir_recursive_absolute(dest)
	var falso_exe := dest.path_join("godot_falso.x86_64")
	FileAccess.open(falso_exe, FileAccess.WRITE).store_string("programa")
	CowStudio.exportar_portatil(dest, falso_exe, ProjectSettings.globalize_path("res://"), true)
	var m := dest.path_join("motor")
	_ok(FileAccess.file_exists(m.path_join("project.godot")) and FileAccess.file_exists(m.path_join("motor/sim.gd")) and FileAccess.file_exists(m.path_join("estudio/jogo.gd")) and FileAccess.file_exists(m.path_join("shaders/mundo_dado.gdshader")), "a pasta leva o motor")
	_ok(not DirAccess.dir_exists_absolute(m.path_join("testes")) and not DirAccess.dir_exists_absolute(m.path_join("docs")) and not DirAccess.dir_exists_absolute(m.path_join("projetos")) and not DirAccess.dir_exists_absolute(m.path_join(".git")), "sem testes, documentos, projetos nem .git")
	_ok(FileAccess.file_exists(dest.path_join("jogo_godot.x86_64")), "o programa vai ao lado")
	var sh := FileAccess.get_file_as_string(dest.path_join("jogar.sh"))
	var bat := FileAccess.get_file_as_string(dest.path_join("jogar.bat"))
	_ok(sh.contains("./jogo_godot.x86_64 --path ./motor") and sh.contains("$(pwd)/jogo") and not sh.contains(dest), "jogar.sh com caminhos relativos")
	_ok(bat.contains("%~dp0motor") and bat.contains("%~dp0jogo"), "jogar.bat com caminhos relativos")


## Atualizar: comparar versões, achar a versão e o que mudou, trocar os arquivos por um zip (as pastas do
## Studio ficam iguais às do zip, .godot não é tocado, o que sumiu sai), guardar e voltar a anterior.
func _teste_atualizar() -> void:
	_ok(CowAtualizar.comparar("1.0.10", "1.0.2") == 1 and CowAtualizar.comparar("1.0", "1.0.0") == 0 and CowAtualizar.comparar("0.52.0", "1.0.0") == -1, "compara versões número por número")
	_ok(CowAtualizar.versao_do_texto("[application]\nconfig/name=\"Cow Studio\"\nconfig/version=\"1.2.3\"\n") == "1.2.3", "acha a versão no project.godot")
	var plano := "### Velha (0.9.0)\n- x\n### Nova coisa (1.0.1)\n- y\n### Versão 1.1.0 — grande\n- z\n### Sem versão\n"
	var nov := CowAtualizar.novidades(plano, "1.0.0")
	_ok(nov.size() == 2 and str(nov[0]).begins_with("Nova coisa") and str(nov[1]).begins_with("Versão 1.1.0"), "o que mudou desde a minha versão: %s" % str(nov))
	# uma pasta de Studio de mentira e um zip da "versão nova"
	var app := OS.get_user_data_dir().path_join("teste_atualizar/app")
	var copia := OS.get_user_data_dir().path_join("teste_atualizar/anterior")
	CowAtualizar._apagar(OS.get_user_data_dir().path_join("teste_atualizar"))
	for par: Array in [["project.godot", "config/version=\"1.0.0\""], ["estudio/studio.gd", "velho"], ["motor/sim.gd", "velho"], ["motor/sumiu.gd", "vai sair"], [".godot/cache.cfg", "cache"]]:
		DirAccess.make_dir_recursive_absolute(app.path_join(par[0]).get_base_dir())
		FileAccess.open(app.path_join(par[0]), FileAccess.WRITE).store_string(par[1])
	var zp := OS.get_user_data_dir().path_join("teste_atualizar/novo.zip")
	var zw := ZIPPacker.new()
	zw.open(zp)
	for par2: Array in [["cow_engine-main/project.godot", "config/version=\"1.0.1\""], ["cow_engine-main/estudio/studio.gd", "novo"], ["cow_engine-main/motor/sim.gd", "novo"], ["cow_engine-main/motor/novo.gd", "chegou"], ["cow_engine-main/manual/x.md", "# X"]]:
		zw.start_file(par2[0])
		zw.write_file((par2[1] as String).to_utf8_buffer())
		zw.close_file()
	zw.close()
	var r := CowAtualizar.aplicar_zip(FileAccess.get_file_as_bytes(zp), app, copia)
	_ok(str(r.get("erro", "?")) == "" and FileAccess.get_file_as_string(app.path_join("motor/sim.gd")) == "novo" and FileAccess.file_exists(app.path_join("motor/novo.gd")) and FileAccess.file_exists(app.path_join("manual/x.md")), "troca e põe os arquivos novos (%s)" % str(r))
	_ok(not FileAccess.file_exists(app.path_join("motor/sumiu.gd")) and FileAccess.get_file_as_string(app.path_join(".godot/cache.cfg")) == "cache", "o que sumiu da versão nova sai; .godot fica")
	_ok(CowAtualizar.versao_guardada(copia) != "" and FileAccess.get_file_as_string(copia.path_join("motor/sumiu.gd")) == "vai sair", "a versão de antes fica guardada")
	_ok(CowAtualizar.voltar(app, copia) == "" and FileAccess.get_file_as_string(app.path_join("motor/sim.gd")) == "velho" and FileAccess.file_exists(app.path_join("motor/sumiu.gd")) and not FileAccess.file_exists(app.path_join("motor/novo.gd")), "voltar põe a anterior de volta")
	var ruim := CowAtualizar.aplicar_zip("não é zip".to_utf8_buffer(), app, copia)
	_ok(str(ruim.get("erro", "")) != "" and FileAccess.get_file_as_string(app.path_join("motor/sim.gd")) == "velho", "download estragado não troca nada")


## Letras de efeito que batem no chão: param, quicam, somem e respingam; sem chão, atravessam.
func _teste_particulas_chao() -> void:
	var resultados := {}
	for bate: String in ["nao", "para", "quica", "some"]:
		var ef := {"id": "t", "nome": "t", "duracao": 0.0, "luz": 0.0, "camadas": [
			CowEfeito.camada({"nome": "Cai", "origem": [0.0, 2.0, 0.0], "quantidade": 40.0, "vida": 3.0, "vida_var": 0.0, "velocidade": [0.0, -1.0, 0.0], "espalhar": 0.0, "gravidade": 9.8, "bate": bate, "quique": 0.5, "respingo": "Pinga", "respingo_n": 2.0}),
			CowEfeito.camada({"nome": "Pinga", "quantidade": 0.0, "vida": 0.3, "velocidade": [0.0, 1.0, 0.0], "espalhar": 0.5})]}
		var fx := CowParticulas.new()
		fx.chao = func(_x: float, _z: float, _y: float) -> float: return 0.0
		fx.montar(ef)
		var menor := INF
		var subiu := false
		var antes := {}
		for i in 90:
			fx.passo(1.0 / 30.0)
			var k: Dictionary = fx._camadas[0]
			for j in (k["p"] as PackedVector3Array).size():
				menor = minf(menor, k["p"][j].y)
				if (k["v"] as PackedVector3Array)[j].y > 0.2:
					subiu = true
		resultados[bate] = {"menor": menor, "subiu": subiu, "vivas": (fx._camadas[0]["p"] as PackedVector3Array).size(), "respingos": (fx._camadas[1]["p"] as PackedVector3Array).size()}
		fx.free()
	_ok(float(resultados["nao"]["menor"]) < -1.0, "sem bater, atravessa o chão (%.2f)" % resultados["nao"]["menor"])
	_ok(float(resultados["para"]["menor"]) >= -0.001 and int(resultados["para"]["vivas"]) > 30, "\"para\": ficam no chão (%s)" % str(resultados["para"]))
	_ok(float(resultados["quica"]["menor"]) >= -0.001 and resultados["quica"]["subiu"], "\"quica\": sobem de novo depois de bater")
	_ok(int(resultados["some"]["vivas"]) < int(resultados["para"]["vivas"]) - 20 and int(resultados["some"]["respingos"]) > 0, "\"some\": somem ao bater e respingam (%s)" % str(resultados["some"]))
	var chuva := CowEfeito.novo("c", "Chuva", "Chuva")
	_ok((chuva["camadas"] as Array).size() == 2 and chuva["camadas"][0]["bate"] == "some", "a chuva pronta respinga no chão")


## Corpos: caixas com forma sólida que se empilham e desmoronam quando tiram a de baixo; barris que
## rolam e empurram uns aos outros; girar.
func _teste_corpos() -> void:
	var p := CowProjeto.new()
	var cx := Modelo.new()
	cx.vox = 0.1
	for x in 10:
		for y in 10:
			for z in 10:
				cx.cubos[Vector3i(x, y, z)] = 70
	var cam := OS.get_user_data_dir().path_join("teste_corpos/caixa.cubos")
	DirAccess.make_dir_recursive_absolute(cam.get_base_dir())
	cx.salvar(cam)
	p.pecas["caixa"] = cam
	var mc := CowProjeto.novo_modelo_vazio("caixa", "Caixa")
	mc["aparencia"] = "caixa"
	mc["propriedades"] = [{"nome": "forma_solida", "tipo": "sim_nao", "inicial": true}, {"nome": "massa", "tipo": "num", "inicial": 1.0},
		{"nome": "gravidade", "tipo": "num", "inicial": 20.0}, {"nome": "atrito", "tipo": "num", "inicial": 4.0}]
	p.modelos["caixa"] = mc
	var mb := CowProjeto.novo_modelo_vazio("barril", "Barril")
	mb["propriedades"] = [{"nome": "massa", "tipo": "num", "inicial": 1.0}, {"nome": "gravidade", "tipo": "num", "inicial": 20.0},
		{"nome": "atrito", "tipo": "num", "inicial": 1.0}, {"nome": "raio", "tipo": "num", "inicial": 0.4}, {"nome": "rola", "tipo": "sim_nao", "inicial": true}]
	p.modelos["barril"] = mb
	var s := CowSim.new(p, 1)
	s.terreno = CowTerreno.novo(48, 1.0)
	var a := s.criar("caixa", {"posicao": Vector3(0, 0, 0)})
	var b := s.criar("caixa", {"posicao": Vector3(0.1, 3, 0), "velocidade": Vector3(0, -0.01, 0)})
	var c := s.criar("caixa", {"posicao": Vector3(-0.1, 6, 0.1), "velocidade": Vector3(0, -0.01, 0)})
	s.avancar(2.0)
	_ok(absf(float(b.props["posicao"].y) - 1.0) < 0.05 and absf(float(c.props["posicao"].y) - 2.0) < 0.05, "as caixas caem e se empilham (%.2f, %.2f)" % [b.props["posicao"].y, c.props["posicao"].y])
	s.destruir(a)
	s.avancar(1.5)
	_ok(absf(float(b.props["posicao"].y)) < 0.05 and absf(float(c.props["posicao"].y) - 1.0) < 0.05, "tirando a de baixo, a pilha desce (%.2f, %.2f)" % [b.props["posicao"].y, c.props["posicao"].y])
	var b1 := s.criar("barril", {"posicao": Vector3(6, 0, 0), "velocidade": Vector3(5, 0, 0)})
	var b2 := s.criar("barril", {"posicao": Vector3(8, 0, 0)})
	s.avancar(1.0)
	_ok(b2.props["posicao"].x > 8.3, "um barril empurra o outro ao bater (x = %.2f)" % b2.props["posicao"].x)
	_ok(b1.props["posicao"].x < b2.props["posicao"].x - 0.7, "e não se atravessam")
	_ok(b1.props.get("tombo") is Vector3 and (b1.props["tombo"] as Vector3).length() > 5.0, "o barril rola (tombo %s)" % str(b1.props.get("tombo")))
	var g := CowGrafo.new()
	var ng := g.novo_no("fis.girar", {"graus por segundo": 400.0})
	var giro0 := float(b2.props.get("giro", 0.0))
	s._correr(CowQuadro.new(g, b2), ng)
	s.avancar(0.3)
	_ok(absf(float(b2.props.get("giro", 0.0)) - giro0) > 30.0, "\"Fazer girar\" gira o corpo (%.0f → %.0f)" % [giro0, float(b2.props.get("giro", 0.0))])
	s.avancar(6.0)
	_ok(absf(s._np(b2, "giro_vel", 0.0)) < 1.0, "e o atrito vai parando")
	var gd := CowGrafo.new()
	var nd := gd.novo_no("fx.distorcer", {"tipo": "redemoinho", "raio": 2.0, "segundos": 0.0})
	s._correr(CowQuadro.new(gd, b2), nd)
	_ok(s.distorcoes.size() == 1 and s.distorcoes[0]["entidade"] == b2 and s.distorcoes[0]["tipo"] == "redemoinho", "\"Distorcer a tela\" pede a distorção para a vista")
	_ok(s.avisos.is_empty(), "sem avisos: %s" % str(s.avisos))


## Tabela nas telas: as colunas pelo texto, as linhas de uma lista, de um modelo e de um banco de dados.
func _teste_tabela_e_mapa() -> void:
	var cols := CowTela.colunas_tabela({"colunas_tabela": "Nome=nome, Vida=vida:direita, Ouro"})
	_ok(cols.size() == 3 and cols[1]["campo"] == "vida" and cols[1]["alinhar"] == "direita" and cols[2]["campo"] == "ouro", "colunas pelo texto: %s" % str(cols))
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("aldeao", "Aldeão")
	m["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 80.0}]
	p.modelos["aldeao"] = m
	var b := CowBanco.novo("loja", "Loja")
	b["colunas"] = [{"nome": "nome", "tipo": "texto"}, {"nome": "preco", "tipo": "num"}]
	b["linhas"] = [{"nome": "Espada", "preco": 30.0}, {"nome": "Pão", "preco": 2.0}]
	p.bancos["loja"] = b
	var s := CowSim.new(p, 1)
	s.criar("aldeao", {"posicao": Vector3(1, 0, 1)}, "Ana")
	s.criar("aldeao", {"posicao": Vector3(2, 0, 1)}, "Bento")
	s.mudar(s.mundo, "mochila", [{"nome": "Maçã", "qtd": 3.0}, {"texto": "Corda"}])
	var l1 := CowTela.linhas_tabela({"fonte_tabela": "lista", "liga": {"quem": "mundo", "propriedade": "mochila"}}, s)
	var l2 := CowTela.linhas_tabela({"fonte_tabela": "modelo", "modelo_tabela": "Aldeão"}, s)
	var l3 := CowTela.linhas_tabela({"fonte_tabela": "banco", "banco": "Loja"}, s)
	_ok(l1.size() == 2 and l1[0]["nome"] == "Maçã" and l1[1]["nome"] == "Corda", "linhas de uma lista")
	_ok(l2.size() == 2 and float(l2[0]["vida"]) == 80.0 and (l2.map(func(x: Dictionary) -> String: return x["nome"]) as Array).has("Ana") and l2[0]["item"] is CowEntidade, "linhas de todas as entidades de um modelo")
	_ok(l3.size() == 2 and float(l3[0]["preco"]) == 30.0, "linhas de um banco de dados")
	_ok(CowTela.texto_celula(3.0) == "3" and CowTela.texto_celula(2.5) == "2.5" and CowTela.texto_celula(true) == "sim", "números e sim/não ficam legíveis")
	_ok(CowTela.TIPOS.has("mapa") and CowTela.TIPOS.has("tabela"), "Mapa e Tabela estão nos elementos das telas")


## Som com altura: o mesmo lugar no térreo soa cheio; no andar de cima (piso no meio) sai abafado; um
## som bem alto no céu (pássaro) sai mais baixo, sem piso no meio.
## A interface reorganizada (1.2): preferências salvas, atalhos, papéis das caixinhas, grupos e
## comentários guardados na regra, a organização do explorador no projeto e a pesquisa por intenção.
func _teste_interface_nova() -> void:
	# preferências e atalhos
	CowPreferencias.recarregar()
	CowPreferencias.mudar_painel("TesteX", "esq", 300.0)
	CowPreferencias.mudar_painel("TesteX", "esq_on", false)
	CowPreferencias.recarregar()
	_ok(float(CowPreferencias.painel("TesteX", "esq", 0.0)) == 300.0 and not bool(CowPreferencias.painel("TesteX", "esq_on", true)), "o tamanho e o aberto dos painéis ficam guardados")
	var ev := InputEventKey.new()
	ev.keycode = KEY_K
	ev.ctrl_pressed = true
	_ok(CowPreferencias.acao_da_tecla(ev) == "pesquisar", "Ctrl + K pesquisa")
	CowPreferencias.mudar_atalho("pesquisar", "Ctrl+P")
	ev.keycode = KEY_P
	_ok(CowPreferencias.acao_da_tecla(ev) == "pesquisar", "o atalho trocado vale")
	(CowPreferencias.dados.get("atalhos", {}) as Dictionary).erase("pesquisar")
	(CowPreferencias.dados.get("paineis", {}) as Dictionary).erase("TesteX")
	CowPreferencias.gravar()
	# os cinco papéis das caixinhas
	var p := CowProjeto.new()
	var g := CowGrafo.new()
	var papel := func(op: String) -> String: return CowNoVisual.papel_de(p.meta(g, {"op": op, "v": {}}), op)
	_ok(papel.call("ev.nascer") == "QUANDO" and papel.call("ctl.se") == "SE" and papel.call("ctl.repetir") == "REPETIR" and papel.call("dado.ler") == "DADOS" and papel.call("dado.mudar") == "FAZER", "QUANDO, SE, REPETIR, DADOS e FAZER")
	# grupos e comentários vão e voltam com a regra
	g.id = "r"
	g.nome = "R"
	var a := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var b := g.novo_no("dado.mudar", {}, Vector2(300, 0))
	g.grupos.append({"id": "g1", "nome": "Começo", "nos": [a, b], "recolhido": true, "pos": [10.0, 20.0]})
	g.notas.append({"texto": "oi", "pos": [0, -100], "tam": [200.0, 80.0]})
	var g2 := CowGrafo.de_json(JSON.parse_string(JSON.stringify(g.para_json())))
	_ok(g2.grupos.size() == 1 and bool(g2.grupos[0]["recolhido"]) and (g2.grupos[0]["nos"] as Array).size() == 2 and str(g2.notas[0]["texto"]) == "oi", "grupos e comentários ficam salvos na regra")
	# a organização do explorador vai no arquivo do projeto
	var pasta := OS.get_user_data_dir().path_join("teste_organizacao")
	DirAccess.make_dir_recursive_absolute(pasta)
	var p3 := CowProjeto.new()
	p3.nome = "Org"
	p3.organizacao = {"pastas": {"efeitos/fogo": "Magias"}, "favoritos": ["sons/passo"], "pastas_vazias": {"sons": ["Passos"]}}
	_ok(p3.salvar(pasta), "salvar o projeto com a organização")
	var p4 := CowProjeto.abrir(pasta)
	_ok(p4 != null and str(p4.organizacao.get("pastas", {}).get("efeitos/fogo", "")) == "Magias" and (p4.organizacao.get("favoritos", []) as Array).has("sons/passo"), "pastas e favoritos do explorador voltam ao abrir")
	# o explorador: pastas, favoritos, renomear e duplicar do jeito comum
	var st := CowStudio.new()
	st.projeto = p4
	var r := CowRecursos.new()
	r.studio = st
	p4.efeitos["fogo"] = {"id": "fogo", "nome": "Fogo"}
	r.mover("efeitos", "fogo", "Magias")
	r.nova_pasta("efeitos", "Clima")
	_ok(r.pasta_de("efeitos", "fogo") == "Magias" and r.pastas("efeitos") == ["Clima", "Magias"], "pastas no explorador")
	r.alternar_favorito("efeitos", "fogo")
	_ok(r.favorito("efeitos", "fogo") and r.favoritos().has(["efeitos", "fogo"]), "favoritar")
	r.renomear("efeitos", "fogo", "Fogo forte")
	_ok(r.nome_de("efeitos", "fogo") == "Fogo forte", "renomear pelo explorador")
	_ok(r.itens("jogo").size() == 3 and r.itens("efeitos").size() == 1, "as categorias listam o que o projeto tem")
	st.free()
	# a pesquisa por intenção
	var it := CowIntencoes.new()
	it.studio = CowStudio.new()
	var primeiro := func(t: String) -> String:
		var rs := it.resultados(t)
		return str(rs[0][1]) if not rs.is_empty() else ""
	_ok(primeiro.call("criar um ataque") == "Criar um ataque ou poder", "\"criar um ataque\" acha o Poder: %s" % primeiro.call("criar um ataque"))
	_ok(primeiro.call("fazer um NPC andar").begins_with("Fazer uma entidade andar") or primeiro.call("fazer um NPC andar").begins_with("Dar uma mente"), "\"fazer um NPC andar\": %s" % primeiro.call("fazer um NPC andar"))
	_ok(primeiro.call("colocar uma condição") == "Colocar uma condição (SE)", "\"colocar uma condição\": %s" % primeiro.call("colocar uma condição"))
	_ok(primeiro.call("criar uma porta") == "Construir uma porta", "\"criar uma porta\": %s" % primeiro.call("criar uma porta"))
	_ok(primeiro.call("mostrar uma barra de vida") == "Mostrar uma barra de vida", "\"mostrar uma barra de vida\": %s" % primeiro.call("mostrar uma barra de vida"))
	it.studio.free()
	it.free()


## O jeito das letras por material (1.3): a folha nova, os padrões, o que o projeto muda, a tabela da
## placa de vídeo e a caixinha que muda durante o jogo (sem mexer no projeto).
func _teste_representacao() -> void:
	_ok(Catalogo.GLIFOS.length() == 128 and Catalogo.GLIFOS.find("●") == 63 and Catalogo.GLIFOS.find("│") == 64, "128 letras, as 64 de sempre no mesmo lugar")
	var folha := Catalogo.folha_letras()
	_ok(folha != null and folha.get_layers() == 128 and folha.get_width() == 64 and folha.get_height() == 128, "a folha nova: 128 letras de 64 x 128")
	Catalogo.do_projeto = {}
	Catalogo.por_cima = {}
	_ok(float(Catalogo.representacao(30, "densidade")) == 1.0 and str(Catalogo.representacao(30, "orientacao")) == "fixa", "material novo começa no padrão")
	_ok(float(Catalogo.representacao(3, "densidade")) > 1.0 and str(Catalogo.representacao(11, "orientacao")) == "forma", "pele mais densa, folha pela forma")
	_ok(float(Catalogo.representacao(62, "cobertura")) < 0.6 and float(Catalogo.representacao(62, "destaque")) < 1.0, "o chão de grama mais calmo que antes")
	Catalogo.do_projeto = {11: {"nome": "Folha", "rampa": ".,;*&%@", "densidade": 2.5, "rampa_u": ""}}
	_ok(float(Catalogo.representacao(11, "densidade")) == 2.5, "o projeto muda o jeito do material")
	Catalogo.por_cima = {11: {"densidade": 0.5}}
	_ok(float(Catalogo.representacao(11, "densidade")) == 0.5, "as regras mudam por cima durante o jogo")
	var tab := Catalogo.tabela_representacao().get_image()
	_ok(tab.get_width() == 64 and tab.get_height() == 8 and is_equal_approx(tab.get_pixel(11, 0).g, 0.5), "a tabela da placa de vídeo leva o valor de agora")
	Catalogo.por_cima = {}
	Catalogo.do_projeto = {20: {"nome": "Brilho", "rampa": "˙∙•◦○◆●"}}
	_ok(Catalogo.rampas()[20 * 7 + 3] == Catalogo.GLIFOS.find("◦"), "letras Unicode chegam às rampas")
	Catalogo.do_projeto = {}
	# a caixinha
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("bruxa", "Bruxa")
	m["regras"] = ["maldicao"]
	p.modelos["bruxa"] = m
	var g := CowGrafo.new()
	g.id = "maldicao"
	var a := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var b := g.novo_no("fx.jeito_material", {"material": "Chão de grama", "o quê": "saturacao", "valor": 0.2}, Vector2(300, 0))
	g.ligar(a, "então", b, ">")
	p.regras["maldicao"] = g
	var s := CowSim.new(p, 1)
	s.criar("bruxa")
	s.avancar(0.1)
	_ok(s.materiais_jeito.size() == 1 and int(s.materiais_jeito[0][0]) == 62 and str(s.materiais_jeito[0][1]) == "saturacao", "\"Mudar o jeito de um material\" pede à vista: %s" % str(s.materiais_jeito))
	_teste_materiais_avancados()
	_teste_vegetacao()
	_teste_mascaras()
	_teste_agua_fenomenos()
	_teste_luz_atmosfera()
	_teste_personagens_camera()
	_teste_estilos()
	_teste_pendencias_visuais()
	_teste_cameras_interiores()
	_teste_o_que_faltava()
	_teste_criacao()
	_teste_decisao()
	_teste_lisa()
	_teste_icones()


## O que faltava da revisão (2.3.0): região sozinha, fontes, caminhos, ligações, turnos, criação de
## personagem e árvore de comportamento.
func _t(entrada: String, campo: String, valor_campo: Variant, comparar: String, valor: float) -> Dictionary:
	var t := CowDecisao.teste_novo(entrada)
	if campo != "":
		t[campo] = valor_campo
	t["comparar"] = comparar
	t["valor"] = valor
	return t


func _sim_mente(m: Dictionary, props: Array = []) -> CowSim:
	var p := CowProjeto.new()
	p.mentes[str(m["id"])] = m
	var md := CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	md["mente"] = str(m["id"])
	md["propriedades"] = props
	p.modelos["bicho"] = md
	p.modelos["comida"] = CowProjeto.novo_modelo_vazio("comida", "Comida")
	p.modelos["intruso"] = CowProjeto.novo_modelo_vazio("intruso", "Intruso")
	p.mundos["m"] = {"id": "m", "nome": "M", "entidades": []}
	p.mundo_inicial = "m"
	var s := CowSim.new(p, 5)
	s.iniciar("m")
	return s


## Árvores de comportamento, máquina de estados, plano (GOAP), memória, ordens e o save.
func _teste_decisao() -> void:
	# árvore: com fome come (por 1 s), senão vaga; a fome que volta interrompe o vagar
	var m := CowMente.nova("bt", "BT")
	m["pensar"] = 0.1
	m["decisao"] = "arvore"
	var raiz := CowDecisao.no(m, "seletor")
	var seq := CowDecisao.no(m, "sequencia")
	var cond := CowDecisao.no(m, "condicao")
	cond["teste"] = _t("propriedade", "prop", "fome", "≥", 60.0)
	var comer := CowDecisao.no(m, "acao")
	comer["estado"] = "comer"
	comer["dura"] = 1.0
	var desc := CowDecisao.no(m, "mudar")
	desc["prop"] = "fome"
	desc["valor"] = "0"
	seq["filhos"] = [cond, comer, desc]
	var vagar := CowDecisao.no(m, "acao")
	vagar["estado"] = "vagar"
	raiz["filhos"] = [seq, vagar]
	m["arvore"] = raiz
	var s := _sim_mente(m, [{"nome": "fome", "tipo": "num", "inicial": 0.0}])
	var b := s.criar("bicho", {"posicao": Vector3.ZERO})
	for i in 3:
		s.avancar(0.1)
	_ok(str(b.props.get("estado")) == "vagar", "árvore: sem fome, a condição falha e o \"Prioridades\" cai no vagar")
	s.mudar(b, "fome", 80.0)
	for i in 3:
		s.avancar(0.1)
	_ok(str(b.props.get("estado")) == "comer", "árvore: a fome volta e o galho de cima interrompe o vagar")
	for i in 14:
		s.avancar(0.1)
	_ok(float(b.props.get("fome")) == 0.0 and str(b.props.get("estado")) == "vagar", "árvore: a ação dura 1 s, depois o \"Em ordem\" segue (fome 0) e ela volta a vagar")
	var vis: Dictionary = b.ia.get("vis", {})
	_ok(vis.get(str(raiz["id"])) == CowDecisao.RODANDO and vis.get(str(cond["id"])) == CowDecisao.FALHOU, "árvore: o resultado de cada nó fica guardado para ver ao vivo")
	_ok((b.ia.get("hist", []) as Array).size() >= 3 and str(b.ia["hist"][-1][1]).contains("Prioridades"), "histórico com o motivo (o caminho na árvore): " + str(b.ia["hist"][-1][1]))
	# decoradores
	var c := CowDecisao.contexto(s, b, m, func(_t2: Dictionary) -> float: return 0.0)
	var inv := CowDecisao.no(m, "inverter")
	var falso := CowDecisao.no(m, "condicao")
	falso["teste"] = _t("propriedade", "prop", "nada", "≥", 1.0)
	inv["filhos"] = [falso]
	_ok(CowDecisao.tick(c, inv, "x") == CowDecisao.CERTO, "\"Ao contrário\" troca falhou por certo")
	var rep := CowDecisao.no(m, "repetir")
	rep["vezes"] = 3.0
	var mu := CowDecisao.no(m, "mudar")
	mu["prop"] = "contas"
	mu["valor"] = "1"
	mu["somar"] = true
	rep["filhos"] = [mu]
	var r1 := CowDecisao.tick(c, rep, "x")
	var r2 := CowDecisao.tick(c, rep, "x")
	var r3 := CowDecisao.tick(c, rep, "x")
	_ok(r1 == CowDecisao.RODANDO and r2 == CowDecisao.RODANDO and r3 == CowDecisao.CERTO and float(b.props.get("contas", 0.0)) == 3.0, "\"Repetir\" 3 vezes")
	var rec := CowDecisao.no(m, "recarga")
	rec["segundos"] = 5.0
	var ok1 := CowDecisao.no(m, "mudar")
	ok1["prop"] = "x"
	rec["filhos"] = [ok1]
	_ok(CowDecisao.tick(c, rec, "x") == CowDecisao.CERTO and CowDecisao.tick(c, rec, "x") == CowDecisao.FALHOU, "\"Recarga\": depois de dar certo, falha até passar o tempo")
	# terminar ação pela regra e andar sozinha até a comida
	var m2 := CowMente.nova("anda", "Anda")
	m2["pensar"] = 0.1
	m2["decisao"] = "arvore"
	var sq2 := CowDecisao.no(m2, "sequencia")
	var ir := CowDecisao.no(m2, "acao")
	ir["estado"] = "ir_comer"
	ir["mover"] = {"para": "modelo", "modelo": "Comida", "chegar": 1.0, "velocidade": 4.0}
	var mastigar := CowDecisao.no(m2, "acao")
	mastigar["estado"] = "mastigar"
	var fim := CowDecisao.no(m2, "acao")
	fim["estado"] = "satisfeito"
	sq2["filhos"] = [ir, mastigar, fim]
	m2["arvore"] = sq2
	var s2 := _sim_mente(m2)
	var b2 := s2.criar("bicho", {"posicao": Vector3.ZERO})
	var comida := s2.criar("comida", {"posicao": Vector3(8, 0, 0)})
	for i in 40:
		s2.avancar(0.1)
	var dist := (b2.props["posicao"] as Vector3).distance_to(comida.props["posicao"])
	_ok(str(b2.props.get("estado")) == "mastigar" and dist <= 1.3, "ação que anda sozinha: chega na comida (%.2f m) e passa para a próxima" % dist)
	for i in 5:
		s2.avancar(0.1)
	var ainda := str(b2.props.get("estado")) == "mastigar"
	CowDecisao.terminar(s2, b2, true)
	s2.avancar(0.1)
	s2.avancar(0.1)
	_ok(ainda and str(b2.props.get("estado")) == "satisfeito", "ação sem tempo espera a caixinha \"Terminar ação\"")
	# máquina de estados: patrulha → persegue quem percebe → volta; sinal; fugir de qualquer estado
	var m3 := CowMente.nova("guarda", "Guarda")
	m3["pensar"] = 0.1
	m3["decisao"] = "estados"
	m3["percepcao"]["percebe"] = ["Intruso"]
	m3["percepcao"]["ver"] = 15.0
	m3["percepcao"]["angulo"] = 360.0
	var pat := CowDecisao.estado_novo("Patrulhar")
	var per := CowDecisao.estado_novo("Perseguir")
	var inv2 := CowDecisao.estado_novo("Investigar")
	var fug := CowDecisao.estado_novo("Fugir")
	var t1 := CowDecisao.transicao_nova("Perseguir")
	t1["se"] = [_t("percebidos", "modelo", "Intruso", "≥", 1.0)]
	var t2 := CowDecisao.transicao_nova("Investigar")
	t2["se"] = [_t("sinal", "assunto", "barulho", "≤", 2.0)]
	pat["transicoes"] = [t1, t2]
	var t3 := CowDecisao.transicao_nova("Patrulhar")
	t3["se"] = [_t("percebidos", "modelo", "Intruso", "<", 1.0)]
	t3["depois"] = 0.5
	per["transicoes"] = [t3]
	var t4 := CowDecisao.transicao_nova("Patrulhar")
	t4["depois"] = 1.0
	inv2["transicoes"] = [t4]
	var tq := CowDecisao.transicao_nova("Fugir")
	tq["se"] = [_t("propriedade", "prop", "vida", "≤", 20.0)]
	tq["prioridade"] = 10.0
	m3["estados"] = {"inicial": "Patrulhar", "lista": [pat, per, inv2, fug], "qualquer": [tq]}
	var s3 := _sim_mente(m3, [{"nome": "vida", "tipo": "num", "inicial": 100.0}])
	var g := s3.criar("bicho", {"posicao": Vector3.ZERO})
	for i in 3:
		s3.avancar(0.1)
	var e1 := str(g.props.get("estado"))
	var intr := s3.criar("intruso", {"posicao": Vector3(5, 0, 0)})
	for i in 3:
		s3.avancar(0.1)
	var e2 := str(g.props.get("estado"))
	s3.destruir(intr)
	for i in 3:
		s3.avancar(0.1)
	var e3 := str(g.props.get("estado"))
	for i in 6:
		s3.avancar(0.1)
	_ok(e1 == "Patrulhar" and e2 == "Perseguir" and e3 == "Perseguir" and str(g.props.get("estado")) == "Patrulhar", "estados: patrulha, persegue quem vê, espera o tempo mínimo e volta (%s, %s, %s, %s)" % [e1, e2, e3, g.props.get("estado")])
	CowIA.sinal(s3, g, "barulho")
	s3.avancar(0.1)
	s3.avancar(0.1)
	var e4 := str(g.props.get("estado"))
	for i in 14:
		s3.avancar(0.1)
	_ok(e4 == "Investigar" and str(g.props.get("estado")) == "Patrulhar" and not (g.ia["sinais"] as Dictionary).has("barulho"), "estados: o sinal faz investigar (e é gasto); depois de 1 s volta a patrulhar")
	s3.mudar(g, "vida", 10.0)
	s3.avancar(0.1)
	s3.avancar(0.1)
	_ok(str(g.props.get("estado")) == "Fugir", "estados: a transição de qualquer estado (prioridade 10) interrompe")
	# plano: esquentar = pegar machado → cortar → acender (mais barato que cortar com a mão)
	var acoes := []
	for a: Array in [["pegar_machado", "", "tem_machado", 2.0, 0.0], ["cortar", "tem_machado", "tem_madeira", 2.0, 0.0], ["cortar_com_mao", "", "tem_madeira", 8.0, 0.0], ["acender", "tem_madeira", "fogo", 1.0, 0.0]]:
		var ac := CowDecisao.acao_plano(str(a[0]))
		ac["precisa"] = a[1]
		ac["faz"] = a[2]
		ac["custo"] = a[3]
		acoes.append(ac)
	var fatos := {"tem_machado": false, "tem_madeira": false, "fogo": false}
	var pl := CowDecisao.planejar(fatos, acoes, {"fogo": true})
	_ok(bool(pl["ok"]) and pl["passos"] == [0, 1, 3] and float(pl["custo"]) == 5.0, "plano: o caminho mais barato (pegar machado → cortar → acender, custo 5): %s" % str(pl["passos"]))
	(acoes[0] as Dictionary)["risco"] = 5.0
	var pl2 := CowDecisao.planejar(fatos, acoes, {"fogo": true}, 300, 8, 1.0)
	_ok(pl2["passos"] == [2, 3], "plano: com risco alto no machado, prefere a mão: %s" % str(pl2["passos"]))
	(acoes[0] as Dictionary)["risco"] = 0.0
	var pl3 := CowDecisao.planejar(fatos, acoes, {"fogo": true, "voar": true})
	_ok(not bool(pl3["ok"]), "plano impossível: não acha (e para no limite)")
	_ok(CowDecisao.fatos_de("tem_semente, não cansado") == {"tem_semente": true, "cansado": false}, "fatos escritos: \"não\" = falso")
	var m4 := CowMente.nova("lenhador", "Lenhador")
	m4["pensar"] = 0.1
	m4["decisao"] = "plano"
	var pf: Dictionary = m4["plano"]
	for f: Array in [["tem_machado", "machado"], ["tem_madeira", "madeira"], ["fogo", "fogo"]]:
		pf["fatos"].append({"nome": f[0], "teste": _t("propriedade", "prop", f[1], "≥", 1.0)})
	pf["acoes"] = acoes
	pf["objetivos"] = [{"nome": "Esquentar", "quer": "fogo", "peso": 1.0, "consideracoes": []}]
	var s4 := _sim_mente(m4, [{"nome": "machado", "tipo": "num", "inicial": 0.0}, {"nome": "madeira", "tipo": "num", "inicial": 0.0}, {"nome": "fogo", "tipo": "num", "inicial": 0.0}])
	var l := s4.criar("bicho", {"posicao": Vector3.ZERO})
	var feitos: Array = []
	var falhou_uma := false
	for i in 60:
		s4.avancar(0.1)
		var est := str(l.props.get("estado", ""))
		if est != "" and (feitos.is_empty() or feitos[-1] != est):
			feitos.append(est)
		# as "regras" de mentira: cada ação faz o que diz e termina (cortar falha na primeira vez)
		var ac2: Dictionary = l.ia.get("acao", {})
		if not ac2.is_empty() and str(ac2.get("fim", "")) == "":
			match est:
				"pegar_machado":
					s4.mudar(l, "machado", 1.0)
					CowDecisao.terminar(s4, l, true)
				"cortar":
					if not falhou_uma:
						falhou_uma = true
						CowDecisao.terminar(s4, l, false)
					else:
						s4.mudar(l, "madeira", 1.0)
						CowDecisao.terminar(s4, l, true)
				"acender":
					s4.mudar(l, "fogo", 1.0)
					CowDecisao.terminar(s4, l, true)
	var hs := " | ".join((l.ia.get("hist", []) as Array).map(func(x: Array) -> String: return str(x[1])))
	_ok(float(l.props.get("fogo", 0.0)) == 1.0 and feitos.has("pegar_machado") and hs.count("plano para") >= 2 and hs.contains("falhou"), "plano no jogo: faz as ações, planeja de novo quando uma falha e cumpre o objetivo (%s)" % ", ".join(feitos))
	# memória: limite, importância, esquecer; crença ao contar
	var m5 := CowMente.nova("mem", "Mem")
	m5["memoria"] = {"limite": 2.0, "esquece_por_hora": 0.0}
	var s5 := _sim_mente(m5)
	var a5 := s5.criar("bicho", {"posicao": Vector3.ZERO})
	var b5 := s5.criar("bicho", {"posicao": Vector3(2, 0, 0)})
	s5.avancar(0.1)
	CowIA.lembrar(s5, a5, "lobo", Vector3(9, 0, 9), 0.0, 5.0)
	CowIA.lembrar(s5, a5, "flor", 1.0, 0.0, 0.5)
	CowIA.lembrar(s5, a5, "rio", 2.0, 0.0, 2.0)
	_ok((a5.ia["mem"] as Dictionary).has("lobo") and (a5.ia["mem"] as Dictionary).has("rio") and not (a5.ia["mem"] as Dictionary).has("flor"), "memória cheia: esquece a menos importante")
	CowIA.contar(s5, a5, "lobo", 5.0)
	var lb := CowIA.lembranca(s5, b5, "lobo")
	_ok(not lb.is_empty() and _perto(float(lb["cert"]), 0.7) and int(lb["fonte"]) == a5.id, "quem ouve acredita menos (certeza 0,7) e sabe quem contou")
	# ordens e reputação
	CowIA.entrar_grupo(s5, a5, "vila")
	CowIA.entrar_grupo(s5, b5, "vila")
	CowIA.dar_ordem(s5, "vila", "colher", Vector3(3, 0, 3))
	_ok(str(CowIA.ordem_de(s5, b5).get("ordem")) == "colher" and (b5.ia["sinais"] as Dictionary).has("ordem"), "ordem do grupo chega em todos (com o sinal \"ordem\")")
	var forasteiro := s5.criar("comida", {"posicao": Vector3(1, 0, 0)})
	CowIA.mudar_relacao(a5, forasteiro, "amizade", 40.0)
	CowIA.mudar_relacao(b5, forasteiro, "amizade", -20.0)
	_ok(_perto(CowIA.reputacao(s5, forasteiro, "vila", "amizade"), 10.0), "reputação: a média do grupo")
	_ok(CowIA.lider(s5, "vila") == a5, "líder: o primeiro, sem escolha")
	# save: a máquina de estados e o plano continuam
	var foto := CowSalvar.foto(s3)
	var s6 := _sim_mente(m3, [{"nome": "vida", "tipo": "num", "inicial": 100.0}])
	CowSalvar.aplicar(s6, JSON.parse_string(JSON.stringify(foto)))
	var g6: CowEntidade = null
	for e6: CowEntidade in s6.entidades.values():
		if e6.modelo == "bicho":
			g6 = e6
	_ok(g6 != null and str((g6.ia.get("fsm", {}) as Dictionary).get("atual", "")) == "Fugir", "save: a máquina de estados volta no mesmo estado")
	# laboratório: prévia sem jogo
	var pv := CowDecisao.previa(m, {}, func(t5: Dictionary) -> float: return 70.0 if str(t5.get("prop", "")) == "fome" else 0.0)
	_ok(str(pv["acao"]) == "comer", "laboratório: com fome 70 a árvore escolhe comer")
	var pv2 := CowDecisao.previa(m4, {}, func(_t6: Dictionary) -> float: return 0.0)
	_ok((pv2["gp"].get("passos", []) as Array).size() == 3, "laboratório: mostra o plano")
	# a demonstração das mentes: cada uma faz o seu (60 s de jogo)
	var pdi := CowDemos.instalar("ia", OS.get_temp_dir().path_join("cow_teste_demo_ia"), true)
	var pji := CowProjeto.abrir(pdi) if pdi != "" else null
	_ok(pji != null and pji.mentes.size() == 7, "demonstração das mentes: 7 mentes (coelho, lobo, comerciante, fazendeiro, guarda, guerreiro, goblin)")
	if pji:
		var si := CowSim.new(pji, 3)
		si.iniciar(pji.mundo_inicial)
		var vistos := {}
		for i in 600:
			si.avancar(0.1)
			if i % 5 == 0:
				for e: CowEntidade in si._mentes.values():
					vistos[e.modelo + ":" + str(e.props.get("estado", ""))] = true
		var din := 0.0
		for ef: CowEntidade in si._mentes.values():
			if ef.modelo == "fazendeiro":
				din = float(ef.props.get("dinheiro", 0.0))
		_ok(vistos.has("coelho:comer") and vistos.has("coelho:fugir") and vistos.has("lobo:cacar") and vistos.has("comerciante:Vender") and din >= 10.0
			and vistos.has("goblin:roubar") and vistos.has("guarda:ir_marco_a") and si.avisos.is_empty(),
			"demonstração das mentes: coelho come e foge, lobo caça, comerciante vende, fazendeiro ganha %s, goblin rouba, guarda patrulha; avisos %s" % [str(din), str(si.avisos)])


## Ícones de inventário: o jeito guardado na peça, o desenho à mão, o enquadramento e a peça dos itens.
func _teste_icones() -> void:
	var aj := CowIcones.ajustes({})
	_ok(aj["modo"] == "auto" and not bool(aj["letras"]), "ícone: sem nada, a foto é automática e em formas")
	_ok(CowIcones.ajustes({"modo": "qualquer"})["modo"] == "auto" and is_equal_approx(float(CowIcones.ajustes({"perto": 99})["perto"]), 4.0), "ícone: modo errado vira automático; aproximar tem limite")
	# o desenho à mão: lápis, balde, borracha, desfazer, e volta igual do arquivo
	var d := CowDesenhoIcone.new()
	d.limpar(false)
	d.cor = Color(1, 0, 0)
	d._usar("lapis", Vector2i(3, 4))
	_ok(d.imagem.get_pixel(3, 4).is_equal_approx(Color(1, 0, 0, 1)) and not d.vazio(), "desenho do ícone: o lápis pinta um pontinho")
	d.cor = Color(0, 0, 1)
	d._guardar()
	d._usar("balde", Vector2i(0, 0))
	_ok(d.imagem.get_pixel(31, 31).is_equal_approx(Color(0, 0, 1, 1)) and d.imagem.get_pixel(3, 4).is_equal_approx(Color(1, 0, 0, 1)), "desenho do ícone: o balde enche o vazio e não passa por cima do vermelho")
	_ok(d.desfazer() and d.imagem.get_pixel(31, 31).a < 0.01, "desenho do ícone: desfazer volta o balde")
	var txt := CowIcones.desenho_para_texto(d.imagem)
	var volta := CowIcones.desenho_de({"desenho": txt})
	_ok(volta != null and volta.get_size() == Vector2i(32, 32) and volta.get_pixel(3, 4).is_equal_approx(Color(1, 0, 0, 1)), "desenho do ícone: guarda em texto e volta igual")
	d.free()
	# a peça guarda o jeito do ícone
	var m := Modelo.new()
	m.cubos[Vector3i(0, 0, 0)] = Modelo.valor(0, 1)
	m.icone = {"modo": "manual", "giro": 60.0, "inclinacao": 10.0, "perto": 1.5, "rolar": -30.0, "desenho": txt}
	var arq := OS.get_temp_dir().path_join("cow_teste_icone.cow.json")
	m.salvar(arq)
	var m2 := Modelo.abrir(arq)
	_ok(m2 != null and str(m2.icone.get("modo", "")) == "manual" and is_equal_approx(float(m2.icone.get("rolar", 0.0)), -30.0) and CowIcones.desenho_de(m2.icone) != null, "a peça guarda o ícone (modo, ângulo, deitar e desenho)")
	var m3 := Modelo.new()
	m3.salvar(arq)
	_ok(not FileAccess.get_file_as_string(arq).contains("icone"), "peça sem ícone escolhido não grava o campo")
	# enquadrar: uma caixa de 1 × 2 × 1 vista de frente cabe com uma margem
	var enq := CowIcones.enquadrar(AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 2, 1)), 0.0, 0.0)
	_ok(absf(float(enq[1]) - 2.0 * 1.14) < 0.01 and (enq[0] as Vector3).distance_to(Vector3(0, 1, 0)) < 0.01, "ícone: a foto enquadra a peça (%.2f m)" % float(enq[1]))
	_ok(CowIcones.rolar_auto(AABB(Vector3(-0.05, 0, -0.02), Vector3(0.1, 0.9, 0.04))) != 0.0 and CowIcones.rolar_auto(AABB(Vector3(-0.5, 0, -0.5), Vector3(1, 1, 1))) == 0.0, "ícone: a espada comprida deita na diagonal; a pedra não")
	# o desenho vira a foto sem placa de vídeo (não precisa fotografar)
	var ic := CowIcones.new()
	var recebeu: Array = [null]
	ic.foto_de(m.cubos, m.vox, 0, {"modo": "desenho", "desenho": txt}, func(t: Texture2D) -> void: recebeu[0] = t)
	ic._process(0.0)
	_ok(recebeu[0] is Texture2D and (recebeu[0] as Texture2D).get_width() == CowIcones.LADO, "ícone desenhado: sai do tamanho da casinha")
	ic.free()
	# a peça de cada item da mochila: o campo "peca", o "modelo" (pela aparência dele) e a entidade
	var s := CowSim.new(CowExemplos.projeto())
	var mod := ""
	for k: String in s.projeto.modelos:
		if CowConstrucao.peca_de(s.projeto, k) != "" and not CowConstrucao.peca_de(s.projeto, k).begins_with("@"):
			mod = k
			break
	var e := s.criar(mod, {"posicao": Vector3.ZERO}) if mod != "" else null
	if e:
		var dono := s.criar(mod, {"posicao": Vector3(2, 0, 0)}, "dono_mochila")
		dono.props["mochila"] = [{"nome": "Espada", "peca": "espada"}, {"nome": "Coisa", "modelo": mod}, e]
		var el := CowTela.elemento("grade", "g")
		el["liga"] = {"quem": "nome", "nome": "dono_mochila", "propriedade": "mochila"}
		var its := CowTela.itens(el, s)
		_ok(its.size() == 3 and str(its[0]["peca"]) == "espada" and str(its[1]["peca"]) == CowConstrucao.peca_de(s.projeto, mod) and str(its[2]["peca"]) == s.aparencia_de(e), "a casinha sabe a peça de cada item (campo, modelo e entidade)")
	else:
		_ok(false, "exemplo sem modelo com peça para testar os ícones")


## Superfície lisa das peças: a casca passa entre os cubinhos, mantém o tamanho, guarda no arquivo.
func _teste_lisa() -> void:
	var bola := {}
	for x in range(-6, 7):
		for y in range(0, 13):
			for z in range(-6, 7):
				if Vector3(x, y - 6, z).length() <= 6.2:
					bola[Vector3i(x, y, z)] = Modelo.valor(3, 15)
	var cub := CowMalhas.de_cubos(bola, 0.1)
	var lis := CowMalhas.de_cubos(bola, 0.1, 0.75, null, 1)
	var bem := CowMalhas.de_cubos(bola, 0.1, 0.75, null, 2)
	var ac := cub.get_aabb()
	var al := lis.get_aabb()
	_ok(lis.get_surface_count() == 1 and bem.get_surface_count() == 1, "superfície lisa: faz a malha (lisa e bem lisa)")
	_ok(absf(al.size.y - ac.size.y) < 0.2 and absf(al.size.x - ac.size.x) < 0.2, "a peça lisa fica do mesmo tamanho (%.2f × %.2f m)" % [al.size.y, ac.size.y])
	# a normal de cima aponta para cima (a casca está virada para fora)
	var arr := lis.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var topo := 0
	for i in vs.size():
		if vs[i].y > vs[topo].y:
			topo = i
	_ok(ns[topo].y > 0.8, "a casca está virada para fora (normal do topo %.2f)" % ns[topo].y)
	# partes finas não somem (uma bandeira de 1 cubinho)
	var fina := {}
	for x in 6:
		for y in 4:
			fina[Vector3i(x, y, 0)] = Modelo.valor(2, 15)
	_ok(not (CowMalhas.de_cubos(fina, 0.1, 0.75, null, 2).get_faces() as PackedVector3Array).is_empty(), "parte fina (1 cubinho) continua aparecendo bem lisa")
	var m := Modelo.new()
	m.cubos = bola
	m.lisa = 2
	var arq := OS.get_temp_dir().path_join("cow_teste_lisa.cow.json")
	m.salvar(arq)
	var m2 := Modelo.abrir(arq)
	_ok(m2 != null and m2.lisa == 2, "a peça guarda a superfície no arquivo")


## Criação de personagem: seletor (cada jeito de mudar), atributos com pontos, campo de texto, a tela
## pronta e a demonstração.
func _teste_criacao() -> void:
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("heroi", "Herói")
	m["aparencia"] = "corpo_a"
	m["propriedades"] = [{"nome": "pontos_livres", "tipo": "num", "inicial": 2.0}, {"nome": "forca", "tipo": "num", "inicial": 1.0}, {"nome": "classe", "tipo": "texto", "inicial": ""}]
	p.modelos["heroi"] = m
	p.mundos["m"] = {"id": "m", "nome": "M", "entidades": []}
	p.mundo_inicial = "m"
	var s := CowSim.new(p, 1)
	s.iniciar("m")
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	s.camera["seguir"] = h
	var el := CowTela.elemento("seletor", "classe")
	_ok(CowCriacao.opcoes(el).size() == 3 and CowCriacao.opcoes({"opcoes": "Anão = anao\n\nElfo"}) == [["Anão", "anao"], ["Elfo", "Elfo"]], "seletor: opções \"Nome = valor\", uma por linha")
	CowCriacao.escolher(s, CowTela.quem(el, s), el, 1)
	_ok(s.ler(h, "classe") == "Mago" and CowCriacao.atual(h, el) == 1, "seletor muda a propriedade e lembra a escolha")
	CowCriacao.escolher(s, h, el, -1)
	_ok(s.ler(h, "classe") == "Ladino", "seletor dá a volta (antes do primeiro vem o último)")
	var ap := {"id": "corpo", "aplica": "aparencia", "opcoes": "A = corpo_a\nB = corpo_b"}
	CowCriacao.escolher(s, h, ap, 1)
	_ok(str(h.props.get("aparencia")) == "corpo_b", "seletor troca o corpo (aparência)")
	var cor := {"id": "cabelo", "aplica": "cor", "alvo": "16", "opcoes": "Vinho = 16\nAmarelo = 7"}
	CowCriacao.escolher(s, h, cor, 1)
	_ok(h.props.get("troca_tinta") == {"16": 7}, "seletor de cor troca a tinta (só nesta entidade)")
	CowCriacao.escolher(s, h, cor, 0)
	_ok((h.props.get("troca_tinta") as Dictionary).is_empty(), "voltar à cor de antes tira a troca")
	var eq := {"id": "chapeu", "aplica": "equipar", "alvo": "cabeça", "opcoes": "Nada = nada\nChapéu = chapeu"}
	CowCriacao.escolher(s, h, eq, 1)
	var tem_chapeu: bool = h.props.get("equipar") == {"cabeça": "chapeu"}
	CowCriacao.escolher(s, h, eq, 0)
	_ok(tem_chapeu and (h.props.get("equipar") as Dictionary).is_empty(), "seletor de equipamento põe e tira (\"Nada\")")
	var pd := {"id": "poder", "aplica": "poder", "alvo": "poderes", "opcoes": "Fogo\nGelo"}
	CowCriacao.escolher(s, h, pd, 0)
	CowCriacao.escolher(s, h, pd, 1)
	_ok(s.ler(h, "poderes") == ["Gelo"], "seletor de poder troca o poder na lista (não acumula)")
	CowCriacao.escolher(s, h, {"id": "ev", "aplica": "evento", "alvo": "escolheu_raca", "opcoes": "Elfo = 3"}, 0)
	s.avancar(0.05)
	_ok(not s.avisos.size() > 0, "seletor que avisa evento não dá erro")
	var ct := {"id": "f", "alvo": "forca", "minimo": 1.0, "maximo": 3.0, "pontos": "pontos_livres"}
	for i in 4:
		CowCriacao.contar(s, h, ct, 1)
	_ok(s.ler(h, "forca") == 3.0 and s.ler(h, "pontos_livres") == 0.0, "atributo: + gasta pontos e para no máximo (força 3, pontos 0)")
	CowCriacao.contar(s, h, ct, -1)
	CowCriacao.contar(s, h, ct, -1)
	CowCriacao.contar(s, h, ct, -1)
	_ok(s.ler(h, "forca") == 1.0 and s.ler(h, "pontos_livres") == 2.0, "atributo: − devolve pontos e para no mínimo")
	var ct2 := {"id": "g", "alvo": "sorte", "minimo": 0.0, "maximo": 5.0, "pontos": "nao_tem"}
	CowCriacao.contar(s, h, ct2, 1)
	_ok(s.ler(h, "sorte") == 1.0 and s.ler(h, "nao_tem") == null, "sem a propriedade dos pontos: sem limite (e não cria ela)")
	var cp := {"id": "nome", "alvo": "nome", "maximo": 4.0}
	h.nome = ""
	for ch in "Borin":
		var k := InputEventKey.new()
		k.unicode = ch.unicode_at(0)
		CowCriacao.escrever(s, h, cp, k)
	var bk := InputEventKey.new()
	bk.keycode = KEY_BACKSPACE
	CowCriacao.escrever(s, h, cp, bk)
	_ok(h.nome == "Bor", "campo de texto: escreve até o máximo (4) e o Backspace apaga: \"%s\"" % h.nome)
	var t := CowCriacao.tela_pronta("c", [["A", "corpo_a"]], [["Cabelo", 16, [16, 7]]], [["Nada", "nada"]], "cabeça", "Herói")
	var tipos := (t["elementos"] as Array).map(func(e: Dictionary) -> String: return str(e["tipo"]))
	_ok(tipos.has("camera") and tipos.has("campo") and tipos.count("seletor") == 6 and tipos.count("contador") == 4 and tipos.has("botao"), "tela pronta: retrato, nome, 6 seletores, 4 atributos e botão")
	_ok(CowCamera.PRONTAS.any(func(x: Array) -> bool: return str(x[0]) == "Retrato"), "câmera pronta \"Retrato\"")
	# a demonstração
	var pd2 := CowDemos.instalar("criacao", OS.get_temp_dir().path_join("cow_teste_demo_criacao"), true)
	var pj := CowProjeto.abrir(pd2) if pd2 != "" else null
	_ok(pj != null and pj.pecas.has("anao") and pj.pecas.has("gigante") and pj.pecas.has("coroa") and pj.telas.has("criacao"), "demonstração: corpos, chapéus e a tela")
	if pj:
		var alt := func(pc: String) -> int:
			var mm := Modelo.abrir(str(pj.pecas[pc]))
			var top := 0
			for c: Vector3i in mm.cubos:
				top = maxi(top, c.y)
			return top
		_ok(alt.call("anao") < alt.call("guerreiro") and alt.call("gigante") > alt.call("guerreiro"), "anão mais baixo e gigante mais alto que o humano (%d, %d, %d)" % [alt.call("anao"), alt.call("guerreiro"), alt.call("gigante")])
		_ok(["guerreiro", "anao", "gigante"].all(func(pc: String) -> bool: return pj.esqueletos.has(pc) and not CowEsqueleto.encaixe(pj.esqueletos[pc], "cabeça").is_empty()), "os três corpos têm o encaixe \"cabeça\"")
		var sd := CowSim.new(pj, 2)
		sd.iniciar(pj.mundo_inicial)
		sd.avancar(0.2)
		var hd: Variant = sd.camera.get("seguir")
		var parado: bool = hd is CowEntidade and sd.pausados.has((hd as CowEntidade).id)
		sd.emitir("comecar_aventura")
		sd.avancar(0.2)
		_ok(parado and not sd.pausados.has((hd as CowEntidade).id) and not sd.telas_abertas.has("criacao") and sd.avisos.is_empty(), "demonstração: o herói espera parado e \"Começar\" solta ele e fecha a tela; avisos %s" % str(sd.avisos))


func _teste_o_que_faltava() -> void:
	# testar só uma região: o que está fora sai sem "Ao ser destruído"; quem a câmera segue vai para dentro
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("coisa", "Coisa")
	m["regras"] = ["morre"]
	p.modelos["coisa"] = m
	var g := CowGrafo.new()
	g.id = "morre"
	var ev := g.novo_no("ev.morrer", {})
	var so := g.novo_no("dado.somar", {"propriedade": "mortes", "quanto": 1.0})
	var mu := g.novo_no("ent.mundo", {})
	g.ligar(ev, "então", so, ">")
	g.ligar(mu, "mundo", so, "entidade")
	p.regras["morre"] = g
	var reg := CowRegiao.nova("r", "Vila", "retangulo", [[0, 0], [10, 10]])
	p.mundos["m"] = {"id": "m", "nome": "M", "regioes": [reg], "entidades": [
		{"modelo": "coisa", "props": {"posicao": Vector3(2, 0, 2)}}, {"modelo": "coisa", "props": {"posicao": Vector3(5, 0, 8)}},
		{"modelo": "coisa", "props": {"posicao": Vector3(30, 0, 2)}}, {"modelo": "coisa", "props": {"posicao": Vector3(-20, 0, -5)}}]}
	p.mundo_inicial = "m"
	var s := CowSim.new(p, 1)
	s.iniciar("m")
	var heroi := s.criar("coisa", {"posicao": Vector3(50, 0, 50)})
	s.camera["seguir"] = heroi
	var n := s.so_regiao(reg)
	_ok(n == 3 and s.mundo.props.get("mortes", 0.0) == 0.0, "testar só a região: ficaram %d (2 dentro + quem a câmera segue), sem \"Ao ser destruído\"" % n)
	_ok((heroi.props["posicao"] as Vector3).distance_to(Vector3(5, 0, 5)) < 0.01, "quem a câmera segue começa no meio da região")
	# testar uma parte: área, coisa, grupo, condições
	var mk := func() -> CowSim:
		var s2 := CowSim.new(p, 1)
		s2.iniciar("m")
		var h2 := s2.criar("coisa", {"posicao": Vector3(50, 0, 50)})
		h2.nome = "Herói"
		s2.camera["seguir"] = h2
		return s2
	var sa: CowSim = mk.call()
	_ok(sa.so_parte({"tipo": "area", "rect": [0, 0, 4, 4]}) == 2, "testar só a área: a coisa dentro e o herói")
	var sb: CowSim = mk.call()
	_ok(sb.so_parte({"tipo": "coisa", "def": 2, "margem": 0.0}) == 2 and sb.entidades.values().any(func(e: CowEntidade) -> bool: return (e.props["posicao"] as Vector3).x == 30.0), "testar só uma coisa (a 3ª do mundo)")
	var sc: CowSim = mk.call()
	_ok(sc.so_parte({"tipo": "area", "rect": [0, 0, 4, 4], "manter": "Coisa"}) == 5, "\"ficam mesmo de fora\": o que as regras precisam")
	var sd: CowSim = mk.call()
	var n_d := sd.so_parte({"tipo": "area", "rect": [0, 0, 4, 4], "nascer": Vector3(1, 0, 3), "props": "vida=42\ntem_chave=sim", "itens": "Espada, Poção x3", "eventos": "onda"})
	var hd: CowEntidade = sd.camera["seguir"]
	var inv: Array = hd.props.get("inventario", [])
	_ok(n_d == 2 and (hd.props["posicao"] as Vector3) == Vector3(1, 0, 3) and float(hd.props.get("vida", 0.0)) == 42.0 and hd.props.get("tem_chave") == true, "condições: onde nasce e propriedades")
	_ok(inv.size() == 2 and CowItens.quantos(sd, inv, "Poção") == 3.0, "condições: itens no inventário (%s)" % str(inv))

	# caminhos: formas, comprimento, andar, repetir, vai e volta, relativo, alvo
	var reta := CowCaminho.novo("r", "Reta", "pontos")
	reta["pontos"] = [[0, 0, 0], [10, 0, 0]]
	_ok(absf(CowCaminho.comprimento(reta) - 10.0) < 0.05 and CowCaminho.ponto(reta, 5.0).distance_to(Vector3(5, 0, 0)) < 0.05, "caminho reto: 10 m, o meio em 5")
	var orb := CowCaminho.novo("o", "Órbita", "orbita")
	orb["centro"] = [0, 2, 0]
	orb["raio"] = 5.0
	_ok(absf(CowCaminho.comprimento(orb) - TAU * 5.0) < 0.6, "órbita de raio 5: %.2f m" % CowCaminho.comprimento(orb))
	var esp := CowCaminho.novo("e", "Espiral", "espiral")
	esp["raio"] = 3.0
	esp["voltas"] = 2.0
	esp["subida"] = 4.0
	var fim_e := CowCaminho.ponto(esp, CowCaminho.comprimento(esp))
	_ok(absf(fim_e.y - (1.0 + 8.0)) < 0.1, "espiral sobe 4 m por volta (fim em %.2f)" % fim_e.y)
	var arc := CowCaminho.novo("a", "Arco", "arco")
	arc["raio"] = 4.0
	arc["arco"] = 180.0
	_ok(absf(CowCaminho.comprimento(arc) - PI * 4.0) < 0.4, "arco de meia volta")
	var curva := CowCaminho.novo("c", "Curva", "pontos")
	curva["pontos"] = [[0, 0, 0], [5, 0, 5], [10, 0, 0], [15, 0, 5]]
	_ok(CowCaminho.comprimento(curva) > 20.0 and CowCaminho.ponto(curva, 0.0).distance_to(Vector3.ZERO) < 0.05, "curva suave pelos pontos")
	var pc := CowProjeto.new()
	pc.modelos["bola"] = CowProjeto.novo_modelo_vazio("bola", "Bola")
	pc.mundos["m"] = {"id": "m", "nome": "M", "caminhos": [reta, orb], "entidades": []}
	pc.mundo_inicial = "m"
	var sc2 := CowSim.new(pc, 1)
	sc2.iniciar("m")
	var bola := sc2.criar("bola", {"posicao": Vector3.ZERO})
	sc2.seguir_caminho(bola, reta, {"vel": 2.0})
	for i in 25:
		sc2.avancar(0.1)
	_ok(absf((bola.props["posicao"] as Vector3).x - 5.0) < 0.15 and absf(float(bola.props.get("giro", 0.0)) - 90.0) < 1.0, "anda no caminho a 2 m/s e vira para a frente (%s)" % str(bola.props["posicao"]))
	for i in 40:
		sc2.avancar(0.1)
	_ok(not sc2._em_caminho.has(bola.id) and absf((bola.props["posicao"] as Vector3).x - 10.0) < 0.05, "chega ao fim e para (uma vez)")
	var b2 := sc2.criar("bola", {"posicao": Vector3.ZERO})
	sc2.seguir_caminho(b2, reta, {"duracao": 2.0, "repetir": "vai e volta"})
	for i in 30:
		sc2.avancar(0.1)
	_ok(absf((b2.props["posicao"] as Vector3).x - 5.0) < 0.3 and float(sc2._em_caminho[b2.id]["sentido"]) < 0.0, "duração 2 s e vai e volta: voltando no meio (%s)" % str(b2.props["posicao"]))
	var b3 := sc2.criar("bola", {"posicao": Vector3(20, 0, 20), "giro": 0.0})
	sc2.seguir_caminho(b3, reta, {"vel": 5.0, "relativo": true})
	sc2.avancar(1.0)
	_ok((b3.props["posicao"] as Vector3).distance_to(Vector3(20, 0, 25)) < 0.2, "a partir de onde está: a reta sai para a frente dele (%s)" % str(b3.props["posicao"]))
	var b4 := sc2.criar("bola", {"posicao": Vector3(0, 0, 0)})
	var alvo4 := sc2.criar("bola", {"posicao": Vector3(4, 0, 6)})
	sc2.seguir_caminho(b4, reta, {"duracao": 1.0, "levar_ao_alvo": true, "alvo": alvo4})
	for i in 12:
		sc2.avancar(0.1)
	_ok(Vector2((b4.props["posicao"] as Vector3).x, (b4.props["posicao"] as Vector3).z).distance_to(Vector2(4, 6)) < 0.3, "levar o fim até o alvo: chega nele (%s)" % str(b4.props["posicao"]))
	# fontes
	# ligações físicas
	var pl := CowProjeto.new()
	pl.modelos["c"] = CowProjeto.novo_modelo_vazio("c", "Coisa")
	pl.mundos["m"] = {"id": "m", "nome": "M", "entidades": [{"modelo": "c", "props": {"posicao": Vector3(1, 0, 0)}}, {"modelo": "c", "props": {"posicao": Vector3(5, 0, 5)}}],
		"ligacoes": [{"tipo": "dobradica", "a": 0, "b": -1, "ancora": [0, 0, 0], "eixo": [0, 1, 0], "velocidade": 90.0, "forca": 1000.0, "min": 0.0, "max": 90.0}]}
	pl.mundo_inicial = "m"
	var sl := CowSim.new(pl, 1)
	sl.iniciar("m")
	var porta: CowEntidade = sl.todas("c")[0] if (sl.todas("c")[0].props["posicao"] as Vector3).x < 2.0 else sl.todas("c")[1]
	for i in 20:
		sl.avancar(0.1)
	var pp: Vector3 = porta.props["posicao"]
	_ok(sl.ligacoes.size() == 1 and absf(pp.length() - 1.0) < 0.05 and absf(float(sl.ligacoes[0]["angulo"]) - 90.0) < 0.5 and absf(float(porta.props.get("giro", 0.0)) - 90.0) < 0.5, "porta na dobradiça (do mundo): o motor abre até 90° e para no limite (%s)" % str(pp))
	var elev := sl.criar("c", {"posicao": Vector3(10, 0, 0)})
	var lp := sl.ligar("pistao", elev, null, Vector3(10, 0, 0), {"eixo": Vector3.UP, "min": 0.0, "max": 6.0, "velocidade": 2.0, "alvo": 1.0})
	for i in 20:
		sl.avancar(0.1)
	_ok(absf((elev.props["posicao"] as Vector3).y - 4.0) < 0.1, "elevador (pistão) sobe a 2 m/s (%.2f)" % (elev.props["posicao"] as Vector3).y)
	lp["alvo"] = 0.0
	for i in 40:
		sl.avancar(0.1)
	_ok(absf((elev.props["posicao"] as Vector3).y) < 0.05, "e desce de volta")
	var pend := sl.criar("c", {"posicao": Vector3(23, 4, 0), "gravidade": 9.8})
	sl.ligar("esferica", pend, null, Vector3(20, 4, 0))
	for i in 15:
		sl.avancar(0.1)
	var pq: Vector3 = pend.props["posicao"]
	_ok(absf(pq.distance_to(Vector3(20, 4, 0)) - 3.0) < 0.05 and pq.y < 3.0, "pêndulo: cai em arco e fica a 3 m (%s)" % str(pq))
	var base := sl.criar("c", {"posicao": Vector3(30, 0, 0)})
	var solda := sl.criar("c", {"posicao": Vector3(31, 1, 0)})
	sl.ligar("rigida", solda, base, Vector3(30, 0, 0))
	sl.mudar(base, "posicao", Vector3(30, 0, 5))
	sl.mudar(base, "giro", 90.0)
	sl.avancar(0.05)
	_ok((solda.props["posicao"] as Vector3).distance_to(Vector3(30, 1, 4)) < 0.05 and absf(float(solda.props.get("giro", 0.0)) - 90.0) < 0.5, "solda: anda e gira junto (%s)" % str(solda.props["posicao"]))
	var mola := sl.criar("c", {"posicao": Vector3(40, 0, 3)})
	sl.ligar("mola", mola, null, Vector3(40, 0, 0), {"comprimento": 1.0, "rigidez": 30.0, "amortecimento": 4.0})
	for i in 60:
		sl.avancar(0.1)
	_ok(absf((mola.props["posicao"] as Vector3).distance_to(Vector3(40, 0, 0)) - 1.0) < 0.15, "mola volta ao comprimento")
	var fraca := sl.criar("c", {"posicao": Vector3(50, 3, 0), "gravidade": 9.8})
	var forte := sl.criar("c", {"posicao": Vector3(55, 3, 0), "gravidade": 9.8})
	var lfo := sl.ligar("corda", forte, null, Vector3(55, 4, 0), {"comprimento": 1.0, "resistencia": 30.0})
	var lf := sl.ligar("corda", fraca, null, Vector3(50, 4, 0), {"comprimento": 1.0, "resistencia": 5.0})
	for i in 20:
		sl.avancar(0.1)
	_ok(bool(lf.get("rompida", false)) and not sl.ligacoes.has(lf) and (fraca.props["posicao"] as Vector3).y < 2.0, "corda fraca (5) rompe com o peso (1 kg, uns 9,8) e a coisa cai")
	_ok(not bool(lfo.get("rompida", false)) and absf((forte.props["posicao"] as Vector3).distance_to(Vector3(55, 4, 0)) - 1.0) < 0.1, "corda forte (30) segura (esforço %.1f)" % float(lfo.get("esforco", 0.0)))
	# turnos e controle de execução
	var pt := CowProjeto.new()
	var mt := CowProjeto.novo_modelo_vazio("lut", "Lutador")
	mt["regras"] = ["vez"]
	pt.modelos["lut"] = mt
	var gv := CowGrafo.new()
	gv.id = "vez"
	var evv := gv.novo_no("ev.vez", {})
	var sv := gv.novo_no("dado.somar", {"propriedade": "vezes", "quanto": 1.0})
	gv.ligar(evv, "então", sv, ">")
	var ca := gv.novo_no("ev.cada", {"segundos": 0.1})
	var sa2 := gv.novo_no("dado.somar", {"propriedade": "tiques", "quanto": 1.0})
	gv.ligar(ca, "então", sa2, ">")
	pt.regras["vez"] = gv
	pt.mundos["m"] = {"id": "m", "nome": "M", "entidades": []}
	pt.mundo_inicial = "m"
	var st := CowSim.new(pt, 1)
	st.iniciar("m")
	var a1 := st.criar("lut", {"posicao": Vector3.ZERO, "iniciativa": 5.0, "grupo": "heróis"})
	var a2 := st.criar("lut", {"posicao": Vector3.ZERO, "iniciativa": 9.0, "grupo": "monstros"})
	var a3 := st.criar("lut", {"posicao": Vector3.ZERO, "iniciativa": 7.0, "grupo": "heróis"})
	var f := CowTurnos.nova("Combate", [a1, a2, a3], {"fases": ["mover", "agir"], "pontos": 3.0, "pausar_quem_espera": true, "fim_um_grupo": true})
	CowTurnos.ordenar(st, f, "iniciativa")
	st.turnos_comecar(f)
	st.avancar(0.05)
	_ok(CowTurnos.ativos(st, f) == [a2] and float(a2.props.get("vezes", 0.0)) == 1.0 and float(a2.props.get("pontos_acao", 0.0)) == 3.0, "ordem por iniciativa: o de 9 joga primeiro, com 3 pontos de ação")
	st.avancar(0.5)
	_ok(float(a1.props.get("tiques", 0.0)) == 0.0 and float(a2.props.get("tiques", 0.0)) >= 4.0, "pausa seletiva: quem espera não roda \"A cada\"")
	st.turnos_proxima_fase(f)
	_ok(st._nome_fase(f) == "agir" and CowTurnos.ativos(st, f) == [a2], "fases: mover → agir, a vez continua")
	st.turnos_proxima_fase(f)
	_ok(CowTurnos.ativos(st, f) == [a3] and st._nome_fase(f) == "mover", "depois da última fase, a vez passa (para o de 7)")
	st.turnos_passar(f)
	st.turnos_passar(f)
	_ok(int(f["rodada"]) == 2 and CowTurnos.ativos(st, f) == [a2], "todos jogaram: rodada 2")
	st.destruir(a2)
	st.turnos_passar(f)
	_ok(not bool(f["ativa"]), "sobrou um grupo: a fila acaba sozinha")
	var f2 := CowTurnos.nova("Cartas", [a1, a3], {"modo": "todos"})
	st.turnos_comecar(f2)
	st.turnos_pronto(f2, a1)
	_ok(int(f2["rodada"]) == 1, "todos juntos: espera todos dizerem pronto")
	st.turnos_pronto(f2, a3)
	_ok(int(f2["rodada"]) == 2, "todos prontos: próxima rodada")
	f2["planos"] = [[1.0, a1, "defender", null], [5.0, a3, "atacar", 3.0]]
	var ordem := []
	var gm := CowGrafo.new()
	gm.id = "plano"
	var ep := gm.novo_no("ev.acao_plano", {})
	var gp := gm.novo_no("dado.somar", {"propriedade": "planos_feitos", "quanto": 1.0})
	gm.ligar(ep, "então", gp, ">")
	st.turnos_resolver(f2)
	_ok((f2["planos"] as Array).is_empty(), "as ações planejadas foram resolvidas")
	# a demonstração de combate por turnos joga sozinha até o fim (os botões viram eventos)
	var pdt := CowDemos.instalar("turnos", OS.get_temp_dir().path_join("cow_teste_demo_turnos"), true)
	var pjt := CowProjeto.abrir(pdt) if pdt != "" else null
	if pjt:
		var sdt := CowSim.new(pjt, 3)
		sdt.iniciar(pjt.mundo_inicial)
		var rodadas := 0
		for i in 400:
			sdt.avancar(0.2)
			if sdt.telas_abertas.has("acoes_heroi"):
				sdt.emitir("atacar")
			if sdt.filas.has("Combate") and not bool(sdt.filas["Combate"]["ativa"]):
				break
		var fdt: Dictionary = sdt.filas.get("Combate", {})
		rodadas = int(fdt.get("rodada", 0))
		_ok(not fdt.is_empty() and not bool(fdt["ativa"]) and sdt.telas_abertas.has("fim_combate") and sdt.avisos.is_empty(), "demonstração de turnos: o combate acaba (rodada %d) e mostra o fim; avisos %s" % [rodadas, str(sdt.avisos)])
	var pf := CowProjeto.new()
	pf.nome = "Fontes"
	var pasta_f := OS.get_temp_dir().path_join("cow_teste_fontes_u")
	pf.salvar(pasta_f)
	var serif := "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
	if FileAccess.file_exists(serif):
		_ok(CowFontes.trazer(pf, serif) == "DejaVuSerif-Bold.ttf" and CowFontes.lista(pf) == ["DejaVuSerif-Bold.ttf"], "trazer fonte para o projeto")
		_ok(CowFontes.trazer(pf, "/etc/hostname") == "", "arquivo que não é fonte: não traz")
		pf.estilos_letra["t"] = CowFontes.novo_estilo("Títulos")
		pf.estilos_letra["t"].merge({"arquivo": "DejaVuSerif-Bold", "contorno": 2.0, "espaco": 3.0}, true)
		pf.fontes_uso["titulos"] = "t"
		var est := CowFontes.do_uso(pf, "titulos", ThemeDB.fallback_font)
		_ok(est.get("fonte") is FontVariation and ((est["fonte"] as FontVariation).base_font is FontFile) and (est["fonte"] as FontVariation).spacing_glyph == 3 and float(est["contorno"]) == 2.0, "estilo com a fonte do projeto, espaço e contorno")
		_ok(CowFontes.do_uso(pf, "hud", ThemeDB.fallback_font).is_empty(), "uso sem estilo: a fonte do Studio")
		pf.fontes_uso["interface"] = "t"
		_ok(not CowFontes.do_uso(pf, "hud", ThemeDB.fallback_font).is_empty(), "uso sem estilo cai no de interfaces")
		_ok(CowFontes.uso_de({"tipo": "respostas"}, {}) == "dialogos" and CowFontes.uso_de({"tipo": "grade"}, {}) == "inventarios" and CowFontes.uso_de({"tipo": "texto"}, {"uso": "hud"}) == "hud" and CowFontes.uso_de({"tipo": "texto"}, {"no_mundo": {"ligado": true}}) == "mundo", "que uso vale para cada elemento")
		pf.salvar()
		var pasta_f2 := OS.get_temp_dir().path_join("cow_teste_fontes_u2")
		pf.salvar(pasta_f2)
		var pf2 := CowProjeto.abrir(pasta_f2)
		_ok(pf2 != null and FileAccess.file_exists(pasta_f2.path_join("fontes/DejaVuSerif-Bold.ttf")) and str(pf2.fontes_uso.get("titulos")) == "t" and float(pf2.estilos_letra["t"]["contorno"]) == 2.0, "salvar em outra pasta leva as fontes e os estilos")
		_ok(CowFontes.aviso_licenca(pf2).contains("DejaVuSerif-Bold.ttf"), "aviso de licença das fontes para o exportado")


## A câmera universal (CowCamera), as caixinhas de câmera, mostrar e esconder, as regiões com altura,
## "Enquanto estiver na região", "Quantos na região" e a demonstração das câmeras.
func _teste_cameras_interiores() -> void:
	# as prontas e as do projeto
	var pj := CowProjeto.new()
	_ok(CowCamera.PRONTAS.size() >= 9, "câmeras prontas: %d" % CowCamera.PRONTAS.size())
	_ok(bool(CowCamera.achar(pj, "primeira pessoa").get("primeira_pessoa", false)) and str(CowCamera.achar(pj, "Terceira pessoa")["projecao"]) == "perspectiva", "acha as prontas pelo nome, sem acento e minúscula")
	_ok(CowCamera.achar(pj, "não existe").is_empty(), "nome que não existe: vazio")
	pj.cameras["c1"] = CowCamera.nova("Ombro", "Terceira pessoa")
	pj.cameras["c1"]["deslocamento_x"] = 0.8
	_ok(float(CowCamera.achar(pj, "ombro")["deslocamento_x"]) == 0.8, "acha a do projeto pelo nome")
	_ok(CowCamera.campo("Campo de visão") == "fov" and CowCamera.campo("inclinação") == "inclinacao" and CowCamera.campo("zoom") == "zoom" and CowCamera.campo("xyz") == "", "o nome escrito vira o campo")
	_ok(CowCamera.valor_do_campo("projecao", "Perspectiva") == "perspectiva" and CowCamera.valor_do_campo("mouse_girar", "sim") == true and CowCamera.valor_do_campo("inclinacao", "50") == 50.0, "o valor escrito vira o do campo")
	_ok(absf(CowCamera.curva(0.5, "suave") - 0.5) < 0.01 and CowCamera.curva(0.0, "elastica") == 0.0 and absf(CowCamera.curva(1.0, "freando") - 1.0) < 0.001, "curvas de transição")
	# salvar e abrir guarda as câmeras e a do começo
	pj.camera_inicial = "c1"
	pj.nome = "Teste câmeras"
	var pasta := OS.get_temp_dir().path_join("cow_teste_cameras")
	pj.salvar(pasta)
	var pj2 := CowProjeto.abrir(pasta)
	_ok(pj2 != null and pj2.camera_inicial == "c1" and float(pj2.cameras.get("c1", {}).get("deslocamento_x", 0.0)) == 0.8, "câmeras e a do começo ficam guardadas")
	# transição: no meio do caminho, e voltar
	var s := CowSim.new(pj, 1)
	s.camera["cfg"] = CowCamera.completa({})
	CowCamera.usar(s, CowCamera.achar(pj, "Vista superior"), 2.0, "linear")
	s.tempo += 1.0
	var meio := CowCamera.agora(s)
	_ok(absf(float(meio["inclinacao"]) - (35.264 + 89.0) * 0.5) < 0.5, "na metade da transição, a inclinação está no meio: %.1f" % float(meio["inclinacao"]))
	s.tempo += 1.5
	_ok(absf(float(CowCamera.agora(s)["inclinacao"]) - 89.0) < 0.01 and not s.camera.has("transicao"), "depois, chegou")
	CowCamera.usar(s, CowCamera.achar(pj, "Lateral"), 0.0, "suave", 0.0, "", false)
	_ok((s.camera["pilha"] as Array).size() == 1 and absf(float(CowCamera.alvo(s)["inclinacao"]) - 6.0) < 0.01, "sem guardar a anterior: troca no lugar")
	CowCamera.usar(s, CowCamera.achar(pj, "Primeira pessoa"), 0.0, "suave", 5.0)
	CowCamera.usar(s, CowCamera.achar(pj, "Estratégica"), 0.0, "suave", 1.0)
	_ok(bool(CowCamera.alvo(s).get("primeira_pessoa", false)), "vale a de maior prioridade")
	CowCamera.voltar(s, 0.0)
	_ok(absf(float(CowCamera.alvo(s)["zoom"]) - 50.0) < 0.01, "voltar tira a de maior prioridade")
	CowCamera.voltar_tudo(s, 0.0)
	_ok((s.camera["pilha"] as Array).is_empty() and absf(float(CowCamera.alvo(s)["inclinacao"]) - 35.264) < 0.01, "voltar a todas: a do começo")
	CowCamera.mudar(s, "fov", 70.0, 0.0)
	_ok(float(CowCamera.alvo(s)["fov"]) == 70.0, "mudar um campo")
	# as caixinhas
	var md := CowProjeto.novo_modelo_vazio("dir", "Diretor")
	md["regras"] = ["cam"]
	pj.modelos["dir"] = md
	var g := CowGrafo.new()
	g.id = "cam"
	var a := g.novo_no("ev.nascer", {})
	var u := g.novo_no("jog.usar_camera", {"câmera": "Ombro", "segundos": 0.0})
	var mu := g.novo_no("jog.mudar_camera", {"o quê": "Altura do olhar", "valor": 2.2, "segundos": 0.0})
	var li := g.novo_no("jog.limites_camera", {"de": Vector3(-5, 0, -5), "até": Vector3(5, 0, 8)})
	var ol := g.novo_no("jog.olhar_para", {"ponto": Vector3(3, 0, 3), "por quanto tempo": 2.0})
	var vi := g.novo_no("fx.visao", {"como": "transparente", "força": 0.6, "segundos": 1.0})
	var le := g.novo_no("jog.ler_camera", {"o quê": "altura"})
	var gu := g.novo_no("dado.mudar", {"propriedade": "lida"})
	g.ligar(a, "então", u, ">")
	g.ligar(u, "então", mu, ">")
	g.ligar(mu, "então", li, ">")
	g.ligar(li, "então", ol, ">")
	g.ligar(ol, "então", vi, ">")
	g.ligar(vi, "então", gu, ">")
	g.ligar(le, "valor", gu, "valor")
	pj.regras["cam"] = g
	var s2 := CowSim.new(pj, 1)
	s2.camera["cfg"] = CowCamera.completa({})
	var d := s2.criar("dir", {"posicao": Vector3.ZERO})
	s2.avancar(0.1)
	var cfg := CowCamera.alvo(s2)
	_ok(str(cfg.get("nome", "")) == "Ombro" and float(cfg["deslocamento_x"]) == 0.8, "\"Usar câmera\" com a do projeto")
	_ok(float(cfg["altura"]) == 2.2 and float(d.props.get("lida", 0.0)) == 2.2, "\"Mudar a câmera\" e \"Câmera: valor\": %s" % str(d.props.get("lida")))
	_ok((cfg["limites"] as Array) == [-5.0, -5.0, 5.0, 8.0], "\"Limites da câmera\": %s" % str(cfg["limites"]))
	_ok(s2.camera.get("foco") is Dictionary and (s2.camera["foco"]["ponto"] as Vector3) == Vector3(3, 0, 3), "\"Câmera olhar para\"")
	var vis: Dictionary = d.props.get("visao", {})
	_ok(str(vis.get("modo", "")) == "transparente" and float(vis.get("forca", 0.0)) == 0.6, "\"Mostrar ou esconder\" guarda o jeito")
	_ok(absf(CowCamera.transparencia(vis, float(vis["t0"]) + 0.5) - 0.3) < 0.01 and absf(CowCamera.transparencia(vis, float(vis["t0"]) + 2.0) - 0.6) < 0.001, "e some aos poucos")
	_ok(CowCamera.transparencia({"modo": "escondido"}, 0.0) == 1.0 and CowCamera.transparencia({"modo": "contorno"}, 0.0) == 0.0, "escondido e contorno")
	# regiões com altura, "Enquanto estiver", "Quantos" e "Centro"
	var r3 := CowRegiao.nova("s", "Sótão", "retangulo", [[0, 0], [4, 4]])
	r3["baixo"] = 3.0
	r3["alto"] = 6.0
	_ok(CowRegiao.em([r3], Vector2(2, 2), 4.0).size() == 1 and CowRegiao.em([r3], Vector2(2, 2), 0.5).is_empty() and CowRegiao.em([r3], Vector2(2, 2)).size() == 1, "região com altura: só na faixa (sem altura, vale o mapa)")
	_ok(CowRegiao.centro(r3) == Vector2(2, 2), "centro da região")
	var p4 := CowProjeto.new()
	var m4 := CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	m4["regras"] = ["pantano"]
	p4.modelos["bicho"] = m4
	var pant := CowRegiao.nova("p", "Pântano", "circulo", [[0, 0], [5, 0]])
	p4.mundos["m"] = {"id": "m", "nome": "M", "entidades": [{"modelo": "bicho", "props": {"posicao": Vector3(1, 0, 1)}}, {"modelo": "bicho", "props": {"posicao": Vector3(2, 0, -1)}}, {"modelo": "bicho", "props": {"posicao": Vector3(20, 0, 0)}}], "regioes": [pant, r3]}
	p4.mundo_inicial = "m"
	var g4 := CowGrafo.new()
	g4.id = "pantano"
	var na := g4.novo_no("ev.na_regiao", {"região": "Pântano"})
	var so := g4.novo_no("dado.somar", {"propriedade": "veneno", "quanto": 1.0})
	g4.ligar(na, "então", so, ">")
	p4.regras["pantano"] = g4
	var s4 := CowSim.new(p4)
	s4.iniciar("m")
	s4.avancar(1.05)
	var bs: Array = s4.todas("bicho")
	var dentro_n := 0
	for bx: CowEntidade in bs:
		if float(bx.props.get("veneno", 0.0)) >= 4.0:
			dentro_n += 1
	_ok(dentro_n == 2 and float((bs.filter(func(x: CowEntidade) -> bool: return (x.props["posicao"] as Vector3).x > 10.0)[0] as CowEntidade).props.get("veneno", 0.0)) == 0.0, "\"Enquanto estiver na região\" acontece de novo para quem está dentro (%d)" % dentro_n)
	_ok(s4.na_regiao("pântano").size() == 2 and s4.na_regiao("Pântano", "Bicho").size() == 2 and s4.na_regiao("Pântano", "Outro").is_empty(), "\"Quantos na região\" (e só de um modelo)")
	var alto_b: CowEntidade = bs[0]
	s4.mudar(alto_b, "posicao", Vector3(2, 4.0, 2))
	_ok(s4.regioes_de(alto_b).has("sotao"), "subiu para o sótão (região com altura): %s" % str(s4.regioes_de(alto_b)))
	s4.mudar(alto_b, "posicao", Vector3(2, 0.0, 2))
	_ok(not s4.regioes_de(alto_b).has("sotao"), "desceu: saiu do sótão")
	# a demonstração das câmeras (um projeto à parte)
	var tmp := OS.get_temp_dir().path_join("cow_teste_demo_cam")
	var pd := CowDemos.instalar("cameras", tmp, true)
	var pp := CowProjeto.abrir(pd) if pd != "" else null
	_ok(pp != null and pp.cameras.size() >= 4 and pp.regras.has("cameras") and pp.telas.has("cameras_hud"), "a demonstração das câmeras tem câmeras, regras e a tela")
	if pp:
		var tem_cam := false
		for el: Dictionary in pp.telas["cameras_hud"]["elementos"]:
			tem_cam = tem_cam or str(el.get("tipo")) == "camera"
		var regs: Array = pp.mundos[pp.mundo_inicial].get("regioes", [])
		_ok(tem_cam and regs.size() >= 4 and regs.any(func(r: Dictionary) -> bool: return float(r.get("alto", 0.0)) > 0.0), "com a visão de câmera na tela e regiões (uma com altura)")
		var sd := CowSim.new(pp, 1)
		sd.iniciar(pp.mundo_inicial)
		sd.tecla("2")
		sd.avancar(0.2)
		_ok(sd.avisos.is_empty() and str(CowCamera.alvo(sd).get("projecao", "")) == "perspectiva", "a demonstração roda e a tecla 2 põe a terceira pessoa: %s" % str(sd.avisos))


## O que faltava do documento de evolução visual: jeitos, influência da luz, chão em grupos, árvores com
## frutos e flores, cogumelo e junco, chãos novos, efeitos novos, câmera e grade pelas caixinhas.
func _teste_pendencias_visuais() -> void:
	var nomes := Catalogo.JEITOS_PRONTOS.map(func(j: Array) -> String: return str(j[0]))
	var faltam := []
	for n: String in ["Grama natural", "Folhagem densa", "Folhagem estilizada", "Tronco de árvore", "Pedra", "Rocha úmida", "Metal polido", "Madeira", "Couro", "Tecido macio", "Água cristalina", "Água escura", "Lava", "Energia mágica", "Névoa", "Cristal"]:
		if not nomes.has(n):
			faltam.append(n)
	_ok(faltam.is_empty(), "os materiais demonstrativos do documento (faltam: %s)" % str(faltam))
	for j: Array in Catalogo.JEITOS_PRONTOS:
		var r := str((j[2] as Dictionary).get("rampa", ""))
		for ch in r:
			if Catalogo.GLIFOS.find(ch) < 0:
				faltam.append("%s: %s" % [j[0], ch])
	_ok(faltam.is_empty(), "as letras dos jeitos existem na folha (%s)" % str(faltam))
	Catalogo.do_projeto = {11: {"influencia": 0.0}, 62: {"grupos": 0.6}}
	var tab := Catalogo.tabela_representacao().get_image()
	_ok(tab.get_pixel(11, 7).b == 0.0 and is_equal_approx(tab.get_pixel(62, 7).a, 0.6) and tab.get_pixel(5, 7).b == 1.0, "influência da luz e chão em grupos vão para a tabela")
	Catalogo.do_projeto = {}
	for f: String in ["cogumelo", "junco"]:
		_ok(CowArvore.gerar({"forma": f, "semente": 4}).size() > 50, "forma \"%s\" no gerador" % f)
	var com := CowArvore.gerar({"forma": "redonda", "semente": 4, "frutos": 1.0, "flores": 1.0})
	var vals := {}
	for q: Vector3i in com:
		vals[com[q]] = true
	_ok(vals.has(Modelo.valor(3, 15)) and vals.has(Modelo.valor(11, 13)), "árvore com frutos e flores na copa")
	var tipos := CowTerreno.TIPOS.map(func(t: Dictionary) -> String: return str(t["nome"]))
	_ok(tipos.size() >= 11 and tipos[4] == "Água" and tipos.has("Lama") and tipos.has("Cinzas") and tipos.has("Chão mágico"), "chãos novos no fim (os mundos antigos não mudam)")
	for nome: String in ["Raio", "Portal", "Campo de força", "Sangue", "Areia soprada", "Tornado"]:
		var e := CowEfeito.novo("x", nome, nome)
		var ok_l := true
		for c: Dictionary in e["camadas"]:
			ok_l = ok_l and str(c["forma"]) in CowEfeito.FORMAS
			for ch in str(c["letras"]):
				ok_l = ok_l and Catalogo.GLIFOS.find(ch) >= 0
		_ok(not (e["camadas"] as Array).is_empty() and ok_l and CowEfeito.peso(e) <= 1500.0, "efeito pronto \"%s\"" % nome)
	# câmera e grade pelas caixinhas
	var pj := CowProjeto.new()
	var md := CowProjeto.novo_modelo_vazio("dir", "Diretor")
	md["regras"] = ["cena"]
	pj.modelos["dir"] = md
	var g := CowGrafo.new()
	g.id = "cena"
	var a := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var b := g.novo_no("jog.camera_angulo", {"inclinação": 70.0, "perspectiva": true, "campo de visão": 60.0, "segundos": 1.0}, Vector2(300, 0))
	var c2 := g.novo_no("fx.grade_letras", {"letras por metro": 6.0, "mesmo tamanho na tela": true, "tamanho na tela": 14.0}, Vector2(600, 0))
	g.ligar(a, "então", b, ">")
	g.ligar(b, "então", c2, ">")
	pj.regras["cena"] = g
	var s := CowSim.new(pj, 1)
	s.criar("dir")
	s.avancar(0.1)
	var ang := CowCamera.alvo(s)
	_ok(float(ang.get("inclinacao", 0.0)) == 70.0 and ang.get("projecao") == "perspectiva" and float(ang.get("fov", 0.0)) == 60.0, "\"Ângulo da câmera\": %s" % str(ang))
	_ok(float(s.letras_regra.get("densidade", 0.0)) == 6.0 and s.letras_regra.get("grade_tela") == true, "\"Grade das letras\": %s" % str(s.letras_regra))
	_ok(CowProjeto.LETRAS_PADRAO["resolucao_dinamica"] == true and CowProjeto.LETRAS_PADRAO.has("camera_fov"), "resolução dinâmica e câmera do jogo nas opções")


## Etapa 9: estilos prontos da cena e classes visuais.
func _teste_estilos() -> void:
	var p := CowProjeto.new()
	p.materiais[30] = {"nome": "Meu", "rampa": "abcdefg"}
	var frase := CowEstilos.aplicar(p, "Unicode artístico")
	_ok(frase.contains("Unicode") and str(p.materiais[10]["rampa"]) == CowEstilos.RAMPAS_UNICODE[10] and str(p.materiais[30]["rampa"]) == "abcdefg", "o estilo Unicode troca as letras dos prontos e não mexe nos seus")
	CowEstilos.aplicar(p, "ASCII clássico")
	_ok(not p.materiais.has(10) and p.materiais.has(30) and float(p.letras["vinheta"]) == 0.0, "o ASCII clássico volta as letras de fábrica")
	CowEstilos.aplicar(p, "Híbrido natural")
	_ok(float(p.materiais[11]["intensidade"]) == 0.55, "o Híbrido põe a superfície por baixo das letras")
	CowEstilos.aplicar(p, "Minimalista")
	_ok(float(p.materiais[62]["cobertura"]) < 0.3 and not (p.materiais.get(11, {}) as Dictionary).has("intensidade"), "o Minimalista tira letras do chão")
	CowEstilos.aplicar(p, "Sombrio")
	_ok(float(p.letras["exposicao"]) < 1.0 and str(p.letras["sombra_cor"]) == "#3a4a7a" and not p.materiais.has(62), "o Sombrio escurece e esfria; o chão volta")
	_ok(CowEstilos.aplicar(p, "Não existe") == "", "estilo que não existe não muda nada")
	CowEstilos.aplicar(p, "ASCII cinematográfico")
	_ok(str(p.letras["sombra_cor"]) == str(CowProjeto.LETRAS_PADRAO["sombra_cor"]) and float(p.letras["vinheta"]) == 1.8, "cada estilo começa do padrão (a sombra do Sombrio não fica)")
	var meu := CowEstilos.estilo_de(p)
	_ok(meu.has("vinheta") and meu.has("brilho") and not meu.has("densidade"), "guardar um estilo leva só as opções de luz e cor")
	CowEstilos.aplicar(p, "ASCII tridimensional")
	_ok(CowEstilos.aplicar(p, "Meu", [["Meu", "", meu, ""]]) != "" and float(p.letras["vinheta"]) == 1.8, "um estilo seu também se aplica")
	_ok(CowEstilos.ESTILOS.size() >= 13, "os estilos do documento e as atmosferas (%d)" % CowEstilos.ESTILOS.size())
	_ok(CowEstilos.classe_de("Personagem") == "personagem" and CowEstilos.classe_de("cenário") == "cenario" and CowEstilos.classe_de(3) == "", "classes visuais pelo nome")
	_ok(float(CowEstilos.CLASSES["personagem"][1]) > 1.0 and float(CowEstilos.CLASSES["fundo"][1]) < 1.0, "personagem à frente, fundo atrás")
	Catalogo.do_projeto = {}


## Etapa 8: grade fixa na tela, troca de grade mais suave, opções de destaque.
func _teste_personagens_camera() -> void:
	var cfg := CowProjeto.LETRAS_PADRAO.duplicate()
	var n1 := CowVistaMundo.niveis(60.0, cfg)
	var n2 := CowVistaMundo.niveis(240.0, cfg)
	_ok(not is_equal_approx(float(n1["a"]) * 4.0, float(n2["a"])) or int(n1["nivel"]) != int(n2["nivel"]), "presa ao mundo, a letra muda com o zoom")
	cfg["grade_tela"] = true
	cfg["tamanho_tela"] = 12.0
	_ok(float(CowVistaMundo.niveis(60.0, cfg)["a"]) == 12.0 and float(CowVistaMundo.niveis(400.0, cfg)["a"]) == 12.0, "com a grade na tela, a letra fica do mesmo tamanho em qualquer zoom")
	cfg["grade_tela"] = false
	var larga := 0
	for i in 200:
		var ppm := 20.0 + i * 2.0
		if float(CowVistaMundo.niveis(ppm, cfg)["w"]) > 0.0:
			larga += 1
	_ok(larga > 40, "a troca de grade se mistura numa faixa larga (%d de 200 zooms)" % larga)
	_ok(CowProjeto.LETRAS_PADRAO.has("destaque_jogador") and CowProjeto.LETRAS_PADRAO["grade_tela"] == false, "opções de câmera e destaque no projeto")


## Etapa 7: a cor da cena (bioma, clima, caixinhas) e as opções de luz do projeto.
func _teste_luz_atmosfera() -> void:
	var a := CowBioma.ar_normal({})
	_ok(a["exposicao"] == 1.0 and a["temperatura"] == 0.0 and a["vinheta"] == 0.15 and a["nevoa_baixa"] == 0.0, "a cor da cena começa neutra")
	var m := CowBioma.ar_misturar(CowBioma.ar_normal({"temperatura": -1.0, "saturacao": 0.0}), CowBioma.ar_normal({"temperatura": 1.0, "saturacao": 1.0}), 0.5)
	_ok(absf(float(m["temperatura"])) < 0.001 and is_equal_approx(float(m["saturacao"]), 0.5), "a cor da cena muda aos poucos")
	var tem: Dictionary = CowClima.exemplos()[3]
	var j := CowClima.juntar({"temperatura": 0.5}, tem)
	_ok(float(j["saturacao"]) < 1.0 and float(j["temperatura"]) < 0.0 and float(j["vinheta"]) > 0.15, "a tempestade esfria, desbota e fecha os cantos")
	_ok(CowProjeto.LETRAS_PADRAO.has("preenchimento") and CowProjeto.LETRAS_PADRAO.has("cor_hora") and CowProjeto.LETRAS_PADRAO.has("sombra_cor"), "opções de luz e cor no projeto")
	var pj := CowProjeto.new()
	var md := CowProjeto.novo_modelo_vazio("memoria", "Memória")
	md["regras"] = ["lembranca"]
	pj.modelos["memoria"] = md
	var g := CowGrafo.new()
	g.id = "lembranca"
	var n1 := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var n2 := g.novo_no("fx.cor_cena", {"saturação": 0.2, "temperatura": 0.6, "vinheta": 0.5, "segundos": 1.0}, Vector2(300, 0))
	g.ligar(n1, "então", n2, ">")
	pj.regras["lembranca"] = g
	var s := CowSim.new(pj, 1)
	s.criar("memoria")
	for i in 30:
		s.avancar(0.1)
	_ok(absf(float(s.ar.get("saturacao", 1.0)) - 0.2) < 0.03 and absf(float(s.ar.get("temperatura", 0.0)) - 0.6) < 0.03, "a caixinha \"Cor da cena\": %s" % str(s.ar.get("saturacao")))
	s.cor_regra = {}
	s.ar_volta = 0.5
	for i in 20:
		s.avancar(0.1)
	_ok(absf(float(s.ar.get("saturacao", 0.0)) - 1.0) < 0.03, "e volta à do lugar")


## Etapa 6: o fundo da água, chuva molhando, efeitos prontos novos (cachoeira, neve...).
func _teste_agua_fenomenos() -> void:
	var t := CowTerreno.novo(30, 1.0)
	t.pintar(Vector3(0, 0, 0), 8.0, CowTerreno.AGUA)
	var f := t.fundos()
	var meio := t.casa_de(0, 0)
	var beira := t.casa_de(7.2, 0)
	var seco := t.casa_de(12, 0)
	_ok(f[meio.y * t.n + meio.x] > 0.9 and f[beira.y * t.n + beira.x] < 0.3 and f[seco.y * t.n + seco.x] == 0.0, "o fundo: meio %.2f, beira %.2f" % [f[meio.y * t.n + meio.x], f[beira.y * t.n + beira.x]])
	var mm := t.malha_pedaco(0, 0, t.n, t.n, false)
	var cores: PackedColorArray = mm.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var maior := 0.0
	for c: Color in cores:
		maior = maxf(maior, c.g)
	_ok(cores.size() == mm.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() and maior > 0.8 and cores[0].r == 1.0, "o chão leva o fundo da água nos vértices")
	var pj := CowProjeto.new()
	pj.liquidos["mar"] = CowLiquido.exemplos()[3]
	_ok(is_equal_approx(CowLiquido.parametros(pj)["fundo"][int(pj.liquidos["mar"]["tinta"])], 0.9), "o líquido diz quanto escurece no fundo")
	_ok(float(CowClima.juntar({}, CowClima.exemplos()[0])["chuva"]) > 0.5 and is_equal_approx(float(CowBioma.ar_misturar(CowBioma.ar_normal({}), CowBioma.ar_normal({"chuva": 1.0}), 0.5)["chuva"]), 0.5), "a chuva molha aos poucos")
	for nome: String in ["Cachoeira", "Neve", "Névoa rasteira", "Folhas ao vento", "Vagalumes", "Poeira"]:
		var e := CowEfeito.novo("x", nome, nome)
		var letras_ok := true
		for c: Dictionary in e["camadas"]:
			for ch in str(c["letras"]):
				if Catalogo.GLIFOS.find(ch) < 0:
					letras_ok = false
		_ok(not (e["camadas"] as Array).is_empty() and CowEfeito.peso(e) <= 1200.0 and letras_ok, "efeito pronto \"%s\" (%d partículas no máximo)" % [nome, int(CowEfeito.peso(e))])


## Etapa 5: pintar o chão por regras (altura, inclinação, água, manchas, sobre qual chão).
func _teste_mascaras() -> void:
	var t := CowTerreno.novo(40, 1.0)
	# um morro alto num canto (neve e encosta) e água no meio
	for j in t.n + 1:
		for i in t.n + 1:
			var p := t.ponto_de(i, j)
			t.alturas[j * (t.n + 1) + i] = maxf(0.0, 22.0 - Vector2(p.x - 14.0, p.y - 14.0).length() * 1.6)
	t.pintar(Vector3(-8, 0, -8), 3.2, CowTerreno.AGUA)
	var d := CowMascaras.distancias_agua(t)
	var k0 := t.casa_de(-8, -8)
	var k5 := t.casa_de(-2, -8)
	_ok(d[k0.y * t.n + k0.x] == 0.0 and absf(d[k5.y * t.n + k5.x] - 3.0) < 1.6, "distância até a água por casa: %.1f" % d[k5.y * t.n + k5.x])
	var natural: Array = CowMascaras.prontas()[0][2]
	var n := CowMascaras.aplicar(t, natural)
	_ok(n > 50, "as regras mudaram %d casas" % n)
	_ok(t.tipo_em(-8, -8) == CowTerreno.AGUA, "a água não é repintada")
	_ok(t.tipo_em(-8, -4.3) == 2, "areia na beira da água (%d)" % t.tipo_em(-8, -4.3))
	_ok(t.tipo_em(14, 14) == 6, "neve no alto do morro (%d)" % t.tipo_em(14, 14))
	var encosta := 0
	for a in range(0, 360, 30):
		var q := Vector2(14, 14) + Vector2(cos(deg_to_rad(a)), sin(deg_to_rad(a))) * 9.0
		if t.dentro(q.x, q.y) and t.tipo_em(q.x, q.y) == 3:
			encosta += 1
	_ok(encosta >= 3, "pedra na encosta (%d pontos de 12)" % encosta)
	var t2 := CowTerreno.novo(60, 1.0)
	var r := CowMascaras.regra(1)
	r["manchas"] = 0.3
	CowMascaras.aplicar(t2, [r])
	var terra := 0
	for k in t2.chao.size():
		if t2.chao[k] == 1:
			terra += 1
	var fr := float(terra) / float(t2.chao.size())
	_ok(fr > 0.08 and fr < 0.5, "manchas pintam só uma parte: %.0f%%" % (fr * 100.0))
	r["sobre"] = [3]
	_ok(CowMascaras.aplicar(CowTerreno.novo(20, 1.0), [r]) == 0, "\"só sobre\" pedra não pinta grama")
	r["sobre"] = []
	r["ativa"] = false
	_ok(CowMascaras.aplicar(CowTerreno.novo(20, 1.0), [r]) == 0, "regra desligada não pinta")
	# a caixinha, na geração
	var pj := CowProjeto.new()
	pj.mundos["m"] = {"id": "m", "nome": "M", "entidades": [], "terreno": CowTerreno.novo(20, 1.0).para_json(), "chao_regras": [CowMascaras.regra(2)]}
	var s := CowGerador.novo_sim(pj, "m", 1)
	var g := CowGrafo.new()
	var n1 := g.novo_no("ev.gerar", {}, Vector2.ZERO)
	var n2 := g.novo_no("ter.pintar_regras", {}, Vector2(300, 0))
	g.ligar(n1, "então", n2, ">")
	var ok_no := g.nos.has(n2) and CowOps.lista().has("ter.pintar_regras")
	CowMascaras.aplicar(s.terreno, pj.mundos["m"]["chao_regras"])
	_ok(ok_no and s.terreno.tipo_em(0, 0) == 2 and s.mundo_id == "m", "a caixinha \"Pintar o chão pelas regras\" e o mundo da geração")


## Etapa 4: gerador de árvores, pincel em grupos e perto da água, vento (lugar, clima, caixinha), flores.
func _teste_vegetacao() -> void:
	for f: String in CowArvore.FORMAS:
		var c := CowArvore.gerar({"forma": f, "semente": 5})
		var valores := {}
		var dentro := true
		for q: Vector3i in c:
			valores[c[q]] = true
			if q.y < 0 or q.y >= Modelo.ALTURA or absi(q.x) >= Modelo.LIMITE or absi(q.z) >= Modelo.LIMITE:
				dentro = false
		var tem_tronco := valores.has(Modelo.valor(5, 19))
		var tem_copa := valores.has(Modelo.valor(11, 22)) or valores.has(Modelo.valor(11, 23))
		_ok(c.size() > 300 and dentro and (tem_tronco or f == "arbusto") and (tem_copa or f == "seca"), "árvore \"%s\": %d cubinhos, tronco %s, copa %s" % [f, c.size(), tem_tronco, tem_copa])
	_ok(CowArvore.gerar({"semente": 1}).size() == CowArvore.gerar({"semente": 1}).size() and CowArvore.gerar({"semente": 1}) != CowArvore.gerar({"semente": 2}), "a mesma semente dá a mesma árvore; outra semente, outra")
	var m := Modelo.new()
	var n := CowArvore.por_no_modelo(m, Vector3i(0, 0, 0), {"forma": "pinheiro"})
	_ok(n > 0 and m.cubos.size() == n, "a árvore vai para a peça (%d cubinhos)" % n)
	# pincel: perto da água e em grupos
	var t := CowTerreno.novo(40, 1.0)
	t.pintar(Vector3(0, 0, 0), 1.2, CowTerreno.AGUA)
	_ok(CowPincel.distancia_agua(t, Vector2(0, 0), 10.0) == 0.0 and absf(CowPincel.distancia_agua(t, Vector2(6, 0), 12.0) - 5.0) <= 1.01, "distância até a água: %.1f" % CowPincel.distancia_agua(t, Vector2(6, 0), 12.0))
	var p := CowPincel.novo("junco", "Junco")
	p["semente"] = 4
	p["agua_max"] = 3.0
	_ok(CowPincel.pode(p, t, Vector2(3, 0)) and not CowPincel.pode(p, t, Vector2(10, 0)), "\"perto da água\" só deixa perto")
	p["agua_max"] = 0.0
	p["agua_min"] = 6.0
	_ok(not CowPincel.pode(p, t, Vector2(3, 0)) and CowPincel.pode(p, t, Vector2(12, 0)), "\"longe da água\" só deixa longe")
	p["agua_min"] = 0.0
	var aceitos := [0, 0]
	for i in 400:
		var pt := Vector2(-18 + (i % 20) * 1.8, -18 + (i / 20) * 1.8)
		if CowPincel.pode(p, t, pt):
			aceitos[0] += 1
	p["agrupar"] = 0.6
	for i in 400:
		var pt2 := Vector2(-18 + (i % 20) * 1.8, -18 + (i / 20) * 1.8)
		if CowPincel.pode(p, t, pt2):
			aceitos[1] += 1
	_ok(aceitos[1] > 20 and aceitos[1] < aceitos[0] * 0.8, "em grupos deixa clareiras: %d de %d" % [aceitos[1], aceitos[0]])
	# vento
	var a := CowBioma.ar_normal({})
	_ok(is_equal_approx(float(a["vento"]), 0.3), "vento calmo por padrão")
	var mix := CowBioma.ar_misturar(CowBioma.ar_normal({"vento": 0.0, "vento_dir": 0.0}), CowBioma.ar_normal({"vento": 1.0, "vento_dir": 90.0}), 0.5)
	_ok(is_equal_approx(float(mix["vento"]), 0.5) and absf(float(mix["vento_dir"]) - 45.0) < 0.5, "o vento muda aos poucos (força e direção)")
	_ok(float(CowClima.juntar({"vento": 0.2}, {"id": "t", "vento": 1.2})["vento"]) == 1.2 and float(CowClima.juntar({"vento": 0.9}, {"id": "t", "vento": 0.4})["vento"]) == 0.9, "o clima só aumenta o vento do lugar")
	var pj := CowProjeto.new()
	var md := CowProjeto.novo_modelo_vazio("ceu", "Céu")
	md["regras"] = ["ventania"]
	pj.modelos["ceu"] = md
	var g := CowGrafo.new()
	g.id = "ventania"
	var n1 := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var n2 := g.novo_no("fx.vento", {"força": 1.2, "direção": 90.0, "segundos": 1.0}, Vector2(300, 0))
	g.ligar(n1, "então", n2, ">")
	pj.regras["ventania"] = g
	var s := CowSim.new(pj, 1)
	s.criar("ceu")
	for i in 30:
		s.avancar(0.1)
	_ok(absf(float(s.ar.get("vento", 0.0)) - 1.2) < 0.05 and absf(float(s.ar.get("vento_dir", 0.0)) - 90.0) < 1.0, "a caixinha \"Vento\" muda o vento: %s" % str(s.ar.get("vento")))
	Catalogo.do_projeto = {62: {"flores": 0.5}}
	_ok(is_equal_approx(Catalogo.tabela_representacao().get_image().get_pixel(62, 4).b, 0.5), "flores no chão de grama vão para a tabela")
	Catalogo.do_projeto = {}


## Etapa 3: segunda cor, movimento, mudanças aos poucos, jeitos prontos e a caixinha de voltar.
func _teste_materiais_avancados() -> void:
	Catalogo.do_projeto = {}
	Catalogo.por_cima = {}
	Catalogo.transicoes = []
	var mats := {}
	_ok(Catalogo.aplicar_jeito(mats, 30, Catalogo.JEITOS_PRONTOS.filter(func(j: Array) -> bool: return j[0] == "Lava")[0][2]) >= 8, "um jeito pronto aplica vários campos")
	_ok(str(mats[30].get("rampa", "")) == ".~≈≋%#@" and float(mats[30]["fluxo"]) == 0.3 and float(mats[30]["emissao"]) == 2.0, "o jeito Lava leva letras, correnteza e brilho: %s" % str(mats.get(30)))
	Catalogo.do_projeto = mats
	var tab := Catalogo.tabela_representacao().get_image()
	var c5 := tab.get_pixel(30, 5)
	_ok(is_equal_approx(c5.a, 0.5) and c5.r > 0.9 and is_equal_approx(tab.get_pixel(30, 7).r, 0.3) and is_equal_approx(tab.get_pixel(30, 6).r, 2.0), "a segunda cor, onde ela aparece e a correnteza vão para a tabela")
	_ok(Catalogo.aplicar_jeito(mats, 62, {"cor2": "#a08040", "cor2_quanto": 0.4, "rampa": "xxxxxxx"}) == 2 and not mats[62].has("rampa"), "nos chãos o jeito não troca as letras")
	var j := Catalogo.jeito_de(30)
	_ok(j.has("fluxo") and j.has("rampa") and not j.has("nome"), "o jeito de um material (para guardar) sem o nome")
	# aos poucos
	Catalogo.mudar_aos_poucos(30, "saturacao", 0.0, 10.0, 100.0)
	Catalogo.avancar_transicoes(105.0)
	var meio := float(Catalogo.representacao(30, "saturacao"))
	Catalogo.avancar_transicoes(111.0)
	_ok(meio > 0.3 and meio < 0.7 and float(Catalogo.representacao(30, "saturacao")) == 0.0 and Catalogo.transicoes.is_empty(), "muda aos poucos: na metade %.2f, no fim 0" % meio)
	Catalogo.voltar_aos_poucos(30, 4.0, 200.0)
	Catalogo.avancar_transicoes(205.0)
	_ok(float(Catalogo.representacao(30, "saturacao")) == 1.0 and not (Catalogo.por_cima.get(30, {}) as Dictionary).has("saturacao"), "volta aos poucos ao do projeto")
	Catalogo.mudar_aos_poucos(30, "fluxo", 1.5, 0.0, 0.0)
	_ok(float(Catalogo.representacao(30, "fluxo")) == 1.5, "com 0 segundos muda na hora")
	Catalogo.voltar_aos_poucos(30, 0.0, 0.0)
	_ok(float(Catalogo.representacao(30, "fluxo")) == 0.3, "voltar na hora")
	_ok("ondulacao" in Catalogo.campos_numericos() and not ("cor2" in Catalogo.campos_numericos()), "só números mudam aos poucos")
	Catalogo.do_projeto = {}
	Catalogo.por_cima = {}
	# a caixinha de voltar
	var p := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("sol", "Sol")
	m["regras"] = ["verao"]
	p.modelos["sol"] = m
	var g := CowGrafo.new()
	g.id = "verao"
	var a := g.novo_no("ev.nascer", {}, Vector2.ZERO)
	var b := g.novo_no("fx.voltar_material", {"material": "Folha", "segundos": 3.0}, Vector2(300, 0))
	g.ligar(a, "então", b, ">")
	p.regras["verao"] = g
	var s := CowSim.new(p, 1)
	s.criar("sol")
	s.avancar(0.1)
	_ok(s.materiais_jeito.size() == 1 and int(s.materiais_jeito[0][0]) == 11 and str(s.materiais_jeito[0][1]) == "" and float(s.materiais_jeito[0][3]) == 3.0, "\"Voltar o jeito do material\": %s" % str(s.materiais_jeito))


func _teste_som_altura() -> void:
	var p := CowProjeto.new()
	CowConstrucao.preparar(p)
	var s := CowSim.new(p, 1)
	s.terreno = CowTerreno.novo(48, 1.0)
	s.criar("piso", {"posicao": Vector3(10, 3, 10), "giro": 0.0, "largura": 6.0, "fundo": 6.0, "espessura": 0.15})
	var mesmo := CowSomJogo.pela_altura(s, Vector3(10, 0, 10), Vector3(11, 0, 10))
	var cima := CowSomJogo.pela_altura(s, Vector3(10, 0, 10), Vector3(11, 3, 10))
	var baixo := CowSomJogo.pela_altura(s, Vector3(11, 3, 10), Vector3(10, 0, 10))
	var ceu := CowSomJogo.pela_altura(s, Vector3(30, 0, 30), Vector3(31, 24, 30))
	_ok(float(mesmo["fator"]) > 0.99 and int(mesmo["pisos"]) == 0, "mesmo andar: som cheio")
	_ok(int(cima["pisos"]) == 1 and str(cima["lado"]) == "cima" and float(cima["fator"]) < 0.5, "andar de cima: um piso no meio, abafado (%.2f)" % float(cima["fator"]))
	_ok(int(baixo["pisos"]) == 1 and str(baixo["lado"]) == "baixo", "do andar de cima, o som do térreo vem de baixo e abafado")
	_ok(int(ceu["pisos"]) == 0 and float(ceu["fator"]) < 0.3 and str(ceu["lado"]) == "cima", "pássaro lá no alto: mais baixo, sem piso (%.2f)" % float(ceu["fator"]))
	_ok(bool(CowProjeto.new().som_opcoes.get("altura", false)), "a altura vem ligada nos projetos novos")


func _teste_geracao_e_regioes() -> void:
	var p := CowProjeto.new()
	p.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	p.mundos["m"] = {"id": "m", "nome": "M", "entidades": [], "terreno": CowTerreno.novo(32, 1.0).para_json()}
	# gerador: morros pelo ruído, pedra no alto, árvores ao acaso no baixo
	var g := CowGrafo.new()
	g.id = "gerar"
	var ev := g.novo_no("ev.gerar")
	var cada := g.novo_no("ter.cada_casa", {"passo": 1.0})
	var ru := g.novo_no("ter.ruido", {"escala": 12.0, "semente": 3.0})
	var mu := g.novo_no("mat.multiplicar", {"b": 6.0})
	var alt := g.novo_no("ter.mudar_altura", {"raio": 0.6})
	var se := g.novo_no("ctl.se")
	var cmp := g.novo_no("log.comparar", {"comparação": ">", "b": 3.5})
	var pinta := g.novo_no("ter.pintar", {"chão": "Pedra"})
	var sorte := g.novo_no("ctl.chance", {"chance": 0.1})
	var cria := g.novo_no("ent.criar", {"modelo": "arvore"})
	g.ligar(ev, "então", cada, ">")
	g.ligar(cada, "ponto", ru, "ponto")
	g.ligar(ev, "semente", ru, "semente")
	g.ligar(ru, "valor", mu, "a")
	g.ligar(mu, "resultado", alt, "altura")
	g.ligar(cada, "ponto", alt, "ponto")
	g.ligar(cada, "cada casa", alt, ">")
	g.ligar(alt, "então", se, ">")
	g.ligar(mu, "resultado", cmp, "a")
	g.ligar(cmp, "sim", se, "condição")
	g.ligar(cada, "ponto", pinta, "ponto")
	g.ligar(se, "sim", pinta, ">")
	g.ligar(se, "não", sorte, ">")
	g.ligar(sorte, "sim", cria, ">")
	g.ligar(cada, "ponto", cria, "posição")
	p.regras["gerar"] = g
	p.modelos[CowProjeto.MUNDO]["regras"] = ["gerar"]
	_ok(p.checar(g).is_empty(), "regra de geração sem problemas: %s" % str(p.checar(g)))
	var r := CowGerador.gerar(p, "m", 7)
	var t := CowTerreno.de_json(r["terreno"])
	var mx := 0.0
	var pedras := 0
	for h in t.alturas:
		mx = maxf(mx, h)
	for c in t.chao:
		if c == 3:
			pedras += 1
	_ok(mx > 3.5 and pedras > 0, "gerou morros (até %.1f m) e pedra no alto (%d casas)" % [mx, pedras])
	_ok((r["entidades"] as Array).size() > 10 and r["avisos"].is_empty(), "gerou árvores: %d (avisos: %s)" % [(r["entidades"] as Array).size(), str(r["avisos"])])
	var r2 := CowGerador.gerar(p, "m", 7)
	_ok(r2["terreno"]["alturas"] == r["terreno"]["alturas"], "a mesma semente gera o mesmo chão")
	# regenerar só uma área, sem mexer numa protegida
	p.mundos["m"]["terreno"] = r["terreno"]
	var area := Rect2(-8, -8, 8, 8)
	var prot := [Rect2(-8, -8, 3, 3)]
	var r3 := CowGerador.gerar(p, "m", 99, area, prot)
	var t3 := CowTerreno.de_json(r3["terreno"])
	_ok(is_equal_approx(t3.altura_em(6, 6), t.altura_em(6, 6)) and is_equal_approx(t3.altura_em(-7, -7), t.altura_em(-7, -7)), "fora da área e na área protegida o chão fica igual")
	_ok(not is_equal_approx(t3.altura_em(-2, -2), t.altura_em(-2, -2)) or not is_equal_approx(t3.altura_em(-3, -4), t.altura_em(-3, -4)), "dentro da área o chão mudou")
	_ok((r3["entidades"] as Array).all(func(e: Dictionary) -> bool: return area.has_point(Vector2(e["props"]["posicao"].x, e["props"]["posicao"].z))), "coisas novas só dentro da área")
	# regiões: entrar e sair
	var p2 := CowProjeto.new()
	var m := CowProjeto.novo_modelo_vazio("viajante", "Viajante")
	m["regras"] = ["viagem"]
	p2.modelos["viajante"] = m
	var reg := CowRegiao.nova("f", "Floresta Temporal", "retangulo", [[0, 0], [10, 10]])
	reg["props"] = {"tempo": 0.5}
	p2.mundos["m"] = {"id": "m", "nome": "M", "entidades": [{"modelo": "viajante", "props": {"posicao": Vector3(-5, 0, 5)}}], "regioes": [reg]}
	p2.mundo_inicial = "m"
	var v := CowGrafo.new()
	v.id = "viagem"
	var cada2 := v.novo_no("ev.cada", {"segundos": 0.5})
	var mv := v.novo_no("esp.mover", {"direção": Vector3(1, 0, 0), "distância": 1.0})
	v.ligar(cada2, "então", mv, ">")
	var en := v.novo_no("ev.entrar_regiao", {"região": "floresta temporal"})
	var le := v.novo_no("reg.valor", {"região": "Floresta Temporal", "propriedade": "tempo"})
	var gu := v.novo_no("dado.mudar", {"propriedade": "tempo_aqui"})
	v.ligar(en, "então", gu, ">")
	v.ligar(le, "valor", gu, "valor")
	var sa := v.novo_no("ev.sair_regiao", {"região": "Floresta Temporal"})
	var conta := v.novo_no("dado.somar", {"propriedade": "saiu", "quanto": 1.0})
	v.ligar(sa, "então", conta, ">")
	p2.regras["viagem"] = v
	var s := CowSim.new(p2)
	s.iniciar("m")
	var via: CowEntidade = s.todas("viajante")[0]
	s.avancar(4.0)
	_ok(via.props.get("tempo_aqui") == 0.5, "ao entrar na região leu o valor dela: %s" % str(via.props.get("tempo_aqui")))
	s.avancar(6.0)
	_ok(via.props.get("saiu") == 1.0, "ao sair da região contou: %s" % str(via.props.get("saiu")))


func _teste_combate() -> void:
	var p := CowProjeto.new()
	CowConstrucao.preparar(p)
	for k in ["mago", "alvo", "flecha"]:
		p.modelos[k] = CowProjeto.novo_modelo_vazio(k, k.capitalize())
	p.modelos["alvo"]["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 100.0}, {"nome": "velocidade_andar", "tipo": "num", "inicial": 4.0}]
	p.modelos["alvo"]["regras"] = ["levar"]
	p.modelos["flecha"]["regras"] = ["flecha"]
	var g := CowGrafo.new()
	g.id = "levar"
	var at := g.novo_no("ev.ser_acertado")
	var dano := g.novo_no("dado.somar", {"propriedade": "vida", "quanto": -10.0})
	g.ligar(at, "então", dano, ">")
	p.regras["levar"] = g
	var f := CowGrafo.new()
	f.id = "flecha"
	var ac := f.novo_no("ev.acertar")
	var reg := f.novo_no("com.registrar", {"texto": "acertei"})
	f.ligar(ac, "então", reg, ">")
	var ba := f.novo_no("ev.bater")
	var reg2 := f.novo_no("com.registrar", {"texto": "bati"})
	f.ligar(ba, "então", reg2, ">")
	p.regras["flecha"] = f
	var s := CowSim.new(p)
	var mago := s.criar("mago", {"posicao": Vector3(0, 0, 0), "giro": 0.0})
	var alvo := s.criar("alvo", {"posicao": Vector3(0, 0, 8)})
	var q := CowQuadro.new(CowGrafo.new(), mago)
	var lanca := q.grafo.novo_no("cmb.lancar", {"modelo": "flecha", "velocidade": 16.0, "altura": 1.0})
	q.grafo.ligar(q.grafo.novo_no("ent.eu"), "entidade", lanca, "de")
	s.correr_porta(q, "", "")  # nada: só para montar
	s._correr(q, lanca)
	s.avancar(1.5)
	_ok(alvo.props["vida"] == 90.0, "a flecha voou e acertou: vida %s" % alvo.props["vida"])
	_ok(s.registro.any(func(l: String) -> bool: return l.contains("acertei")) and s.todas("flecha").is_empty(), "Ao acertar rodou e a flecha sumiu")
	# na parede, bate
	s.criar("parede", {"posicao": Vector3(4, 0, 0), "giro": 90.0, "comprimento": 6.0})
	mago.props["giro"] = 90.0
	s._correr(q, lanca)
	s.avancar(1.0)
	_ok(s.registro.any(func(l: String) -> bool: return l.contains("bati")), "na parede, Ao bater")
	# área em cone: na frente sim, atrás não
	var a1 := s.criar("alvo", {"posicao": Vector3(2, 0, 0)})
	var a2 := s.criar("alvo", {"posicao": Vector3(-2, 0, 0)})
	var qa := CowQuadro.new(CowGrafo.new(), mago)
	var area := qa.grafo.novo_no("cmb.area", {"forma": "cone", "alcance": 3.0, "ângulo": 90.0, "modelo": "alvo"})
	qa.grafo.ligar(qa.grafo.novo_no("ent.eu"), "entidade", area, "centro")
	var dentro: Array = s.valor(qa, area, "entidades") if false else s._calcular(qa, area, s.meta(qa.grafo, area))["entidades"]
	_ok(dentro.has(a1) and not dentro.has(a2), "área em cone pega só quem está na frente")
	# empurrão: desliza, para, e não atravessa a parede
	var emp := s.criar("alvo", {"posicao": Vector3(2.5, 0, 2)})
	var qe := CowQuadro.new(CowGrafo.new(), emp)
	var ne := qe.grafo.novo_no("cmb.empurrar", {"direção": Vector3(1, 0, 0), "força": 10.0})
	s._correr(qe, ne)
	s.avancar(2.0)
	var px: float = emp.props["posicao"].x
	_ok(px > 3.0 and px < 4.0 and not s._moveis.has(emp.id), "o empurrão para na parede e acaba: x = %.2f" % px)
	# por um tempo
	var qm := CowQuadro.new(CowGrafo.new(), a1)
	var nm := qm.grafo.novo_no("cmb.mudar_por", {"propriedade": "velocidade_andar", "quanto": -2.0, "segundos": 1.0})
	s._correr(qm, nm)
	_ok(a1.props["velocidade_andar"] == 2.0, "lentidão aplicada")
	s.avancar(1.1)
	_ok(a1.props["velocidade_andar"] == 4.0, "e tirada depois do tempo")
	# recarga
	var qr := CowQuadro.new(CowGrafo.new(), mago)
	var pr := qr.grafo.novo_no("cmb.pronto", {"habilidade": "raio", "recarga": 2.0})
	var conta := qr.grafo.novo_no("dado.somar", {"propriedade": "usos", "quanto": 1.0})
	qr.grafo.ligar(pr, "pode", conta, ">")
	s._correr(qr, pr)
	s._correr(qr, pr)
	s.avancar(2.1)
	s._correr(qr, pr)
	_ok(mago.props.get("usos") == 2.0, "recarga: usou, esperou, usou de novo: %s" % mago.props.get("usos"))
	# interromper: o golpe que ia sair não sai
	var qi := CowQuadro.new(CowGrafo.new(), mago)
	var es := qi.grafo.novo_no("ctl.esperar", {"segundos": 1.0})
	var gol := qi.grafo.novo_no("dado.somar", {"propriedade": "golpes", "quanto": 1.0})
	qi.grafo.ligar(es, "depois", gol, ">")
	s._correr(qi, es)
	s.avancar(0.5)
	s.interromper(mago)
	s.avancar(1.0)
	_ok(not mago.props.has("golpes"), "interromper cancela o golpe que estava esperando")


func _teste_telas_e_conversas() -> void:
	var el := CowTela.elemento("barra", "vida")
	el["ancora"] = "baixo_dir"
	el["pos"] = [20.0, 30.0]
	var pos := CowTela.posicao(el, Vector2(1920, 1080))
	_ok(pos.is_equal_approx(Vector2(1920 - 260 - 20, 1080 - 26 - 30)), "âncora no canto de baixo à direita: %s" % pos)
	_ok(CowTela.pos_de(el, pos, Vector2(1920, 1080)) == [20.0, 30.0], "arrastar volta para a mesma posição")
	var p := CowProjeto.new()
	var heroi := CowProjeto.novo_modelo_vazio("heroi", "Herói")
	heroi["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 80.0}, {"nome": "vida_max", "tipo": "num", "inicial": 160.0}, {"nome": "reputacao", "tipo": "num", "inicial": 0.0}]
	p.modelos["heroi"] = heroi
	p.modelos["npc"] = CowProjeto.novo_modelo_vazio("npc", "Aldeã")
	var s := CowSim.new(p)
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	s.camera["seguir"] = h
	el["liga"] = {"quem": "jogador", "nome": "", "propriedade": "vida", "maximo": "vida_max"}
	_ok(is_equal_approx(CowTela.fracao(el, s), 0.5), "a barra mostra vida / vida_max: %.2f" % CowTela.fracao(el, s))
	_ok(CowTela.preencher("Vida: {vida}/{vida_max}", h, s) == "Vida: 80/160", "texto com valores: " + CowTela.preencher("Vida: {vida}/{vida_max}", h, s))
	el["quando"] = {"modo": "mudou", "propriedade": "vida", "segundos": 2.0}
	var mem := {}
	_ok(not CowTela.visivel(el, s, mem), "barra que só aparece quando muda: escondida no começo")
	s.mudar(h, "vida", 70.0)
	_ok(CowTela.visivel(el, s, mem), "apareceu quando a vida mudou")
	s.avancar(2.5)
	_ok(not CowTela.visivel(el, s, mem), "e sumiu depois de 2 s")
	# conversa
	var c := CowConversa.nova("ana", "Conversa com Ana")
	var f1: Dictionary = c["falas"]["f1"]
	f1["texto"] = "Olá, {nome}!"
	var r1 := CowConversa.resposta("Quero ajudar", "f2")
	r1["muda"] = {"de": "jogador", "propriedade": "reputacao", "soma": 1.0}
	r1["evento"] = "aceitou"
	var r3 := CowConversa.resposta("Me conta o segredo", "")
	r3["se"] = {"de": "jogador", "propriedade": "reputacao", "comparacao": ">", "valor": 5.0}
	f1["respostas"] = [r1, CowConversa.resposta("Tchau"), r3]
	c["falas"]["f2"] = CowConversa.fala("f2", "npc", "Obrigada!|Valeu!")
	p.conversas["ana"] = c
	var g := CowGrafo.new()
	g.id = "aceitou"
	var ev := g.novo_no("ev.receber", {"evento": "aceitou"})
	var rg := g.novo_no("com.registrar", {"texto": "missão aceita"})
	g.ligar(ev, "então", rg, ">")
	p.regras["aceitou"] = g
	p.modelos[CowProjeto.MUNDO]["regras"] = ["aceitou"]
	var s2 := CowSim.new(p)
	var h2 := s2.criar("heroi", {"posicao": Vector3.ZERO})
	var ana := s2.criar("npc", {"posicao": Vector3(1, 0, 0)}, "Ana")
	CowConversa.comecar(s2, c, ana, h2)
	var ag := CowConversa.agora(s2)
	_ok(ag["texto"] == "Olá, Ana!" and ag["quem"] == "Ana" and (ag["respostas"] as Array).size() == 2, "a conversa começa: %s" % str(ag))
	CowConversa.escolher(s2, 0)
	s2.avancar(0.1)
	_ok(h2.props["reputacao"] == 1.0 and s2.registro.any(func(l: String) -> bool: return l.contains("missão aceita")), "a resposta muda a reputação e avisa o evento")
	var ag2 := CowConversa.agora(s2)
	_ok(ag2["texto"] in ["Obrigada!", "Valeu!"], "foi para a fala seguinte (com texto ao acaso): %s" % ag2["texto"])
	CowConversa.escolher(s2, 0)
	_ok(s2.conversa.is_empty(), "sem respostas, continua e termina")
	h2.props["reputacao"] = 9.0
	CowConversa.comecar(s2, c, ana, h2)
	_ok((CowConversa.agora(s2)["respostas"] as Array).size() == 3, "com reputação alta aparece a resposta escondida")
	p.telas["hud"] = CowTela.nova("hud", "HUD")
	var pasta := OS.get_temp_dir().path_join("cow_teste_telas")
	p.salvar(pasta)
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2 != null and p2.telas.has("hud") and p2.conversas.has("ana"), "telas e conversas salvas e reabertas")


func _teste_caminho() -> void:
	var p := CowProjeto.new()
	CowConstrucao.preparar(p)
	var m := CowProjeto.novo_modelo_vazio("npc", "NPC")
	m["regras"] = ["vai"]
	p.modelos["npc"] = m
	var g := CowGrafo.new()
	g.id = "vai"
	var cada := g.novo_no("ev.cada", {"segundos": 0.05})
	var ca := g.novo_no("esp.caminhar", {"destino": Vector3(0, 0, -4), "passo": 0.2})
	g.ligar(cada, "então", ca, ">")
	p.regras["vai"] = g
	var s := CowSim.new(p)
	# uma parede comprida no meio, com um buraco de porta numa ponta
	s.criar("parede", {"posicao": Vector3(0, 0, 0), "giro": 0.0, "comprimento": 12.0, "aberturas": [{"tipo": "porta", "centro": 5.0, "largura": 1.2, "altura": 2.1, "base": 0.0}]})
	var npc := s.criar("npc", {"posicao": Vector3(0, 0, 4)})
	var pts := s.caminho(npc, Vector3(0, 0, 4), Vector3(0, 0, -4))
	_ok(not pts.is_empty() and pts.any(func(q: Vector3) -> bool: return q.x > 3.5), "o caminho passa pela porta: %s" % str(pts))
	s.avancar(12.0)
	_ok((npc.props["posicao"] as Vector3).distance_to(Vector3(0, 0, -4)) < 0.3, "o NPC contornou a parede e chegou: %s" % npc.props["posicao"])
	s.criar("parede", {"posicao": Vector3(0, 0, -8), "giro": 0.0, "comprimento": 40.0})
	_ok(s.caminho(npc, Vector3(0, 0, -4), Vector3(0, 0, -12)).is_empty(), "parede fechada perto: sem caminho (a busca olha até 10 m em volta)")


## Todos os scripts das telas compilam (um erro num deles impede o Studio de abrir).
func _perto(a: Variant, b: Variant, tol := 0.01) -> bool:
	if a is Vector3 and b is Vector3:
		return (a as Vector3).distance_to(b) <= tol
	return absf(float(a) - float(b)) <= tol


## Animação: curvas, faixas, camadas, transição, marcas e fim viram eventos, velocidade,
## movimentos automáticos, mexer parte pela lógica e faixas de propriedade.
func _teste_animacao() -> void:
	# curvas: começam em 0 e terminam em 1
	for c: String in CowAnimacao.CURVAS:
		_ok(_perto(CowAnimacao.curva(c, 0.0), 0.0) and _perto(CowAnimacao.curva(c, 1.0), 1.0), "curva %s vai de 0 a 1" % c)
	_ok(CowAnimacao.curva("elástico", 0.3) > 1.0 or CowAnimacao.curva("elástico", 0.2) > 1.0, "elástico passa do ponto e volta")
	_ok(_perto(CowAnimacao.curva("salto", 0.99), 0.0), "salto segura até a próxima chave")
	var a := CowAnimacao.nova("andar", "Andar")
	a["duracao"] = 1.0
	var f := CowAnimacao.faixa(a, "parte", "perna_d", "giro", true)
	CowAnimacao.por_chave(f, 0.0, Vector3(30, 0, 0), "linear")
	CowAnimacao.por_chave(f, 0.5, Vector3(-30, 0, 0), "linear")
	_ok(_perto(CowAnimacao.amostrar(a, 0.25)["partes"]["perna_d"]["giro"], Vector3.ZERO), "no meio do caminho entre as chaves")
	# repetindo, depois da última chave ela volta para a primeira (laço sem emenda)
	_ok(_perto(CowAnimacao.amostrar(a, 0.75)["partes"]["perna_d"]["giro"], Vector3.ZERO), "o laço volta para a primeira chave")
	a["repetir"] = false
	_ok(_perto(CowAnimacao.amostrar(a, 0.75)["partes"]["perna_d"]["giro"], Vector3(-30, 0, 0)), "sem repetir, fica na última chave")
	a["repetir"] = true
	# onda
	var fo := CowAnimacao.faixa(a, "parte", "cauda", "giro", true)
	fo["tipo"] = "onda"
	fo["onda"] = {"base": [0, 0, 0], "amplitude": [0, 20, 0], "ciclos": 1.0, "fase": 0.0}
	_ok(_perto(CowAnimacao.amostrar(a, 0.25)["partes"]["cauda"]["giro"], Vector3(0, 20, 0)), "onda no pico em 1/4")
	# por_chave no mesmo instante troca
	CowAnimacao.por_chave(f, 0.5, Vector3(-40, 0, 0))
	_ok((f["chaves"] as Array).size() == 2, "chave no mesmo instante é trocada, não duplicada")
	# discreto: material muda de uma vez
	var fm := CowAnimacao.faixa(a, "parte", "olho", "material", true)
	CowAnimacao.por_chave(fm, 0.0, 0)
	CowAnimacao.por_chave(fm, 0.4, 5)
	_ok(int(CowAnimacao.amostrar(a, 0.3)["partes"]["olho"]["material"]) == 0 and int(CowAnimacao.amostrar(a, 0.45)["partes"]["olho"]["material"]) == 5, "material troca de uma vez")
	# camadas: um aceno por cima da caminhada só mexe o braço
	var anims := {"andar": a}
	var acenar := CowAnimacao.nova("acenar", "Acenar")
	acenar["camada"] = 1
	acenar["transicao"] = 0.0
	CowAnimacao.por_chave(CowAnimacao.faixa(acenar, "parte", "braco_d", "giro", true), 0.0, Vector3(0, 0, 90))
	anims["acenar"] = acenar
	var est := {}
	CowAnimacao.tocar(est, a, 0.0, -1.0, null, 0.0)
	CowAnimacao.tocar(est, acenar, 0.0)
	var po := CowAnimacao.pose(anims, est, 0.25)
	_ok(po["partes"].has("perna_d") and _perto(po["partes"]["braco_d"]["giro"], Vector3(0, 0, 90)), "duas camadas juntas: perna andando e braço acenando")
	# transição: na mesma camada, a nova entra aos poucos
	var parado := CowAnimacao.nova("parado", "Parado")
	parado["transicao"] = 0.4
	CowAnimacao.por_chave(CowAnimacao.faixa(parado, "parte", "perna_d", "giro", true), 0.0, Vector3(0, 0, 0))
	anims["parado"] = parado
	var est2 := {}
	CowAnimacao.tocar(est2, a, 0.0, -1.0, null, 0.0)
	CowAnimacao.tocar(est2, parado, 0.0)
	var meio: Vector3 = CowAnimacao.pose(anims, est2, 0.2)["partes"]["perna_d"]["giro"]
	var antes_: Vector3 = CowAnimacao.amostrar(a, 0.2)["partes"]["perna_d"]["giro"]
	_ok(meio.x > 0.1 and meio.x < antes_.x - 0.1, "transição: no meio, entre a anterior e a nova (%.1f)" % meio.x)
	CowAnimacao.limpar(est2, 0.5)
	_ok((est2["tocando"] as Array).size() == 1, "depois da transição a anterior sai da lista")
	# modo somar
	var resp := CowAnimacao.nova("respirar", "Respirar")
	resp["camada"] = 2
	resp["modo"] = "somar"
	resp["transicao"] = 0.0
	CowAnimacao.por_chave(CowAnimacao.faixa(resp, "parte", "perna_d", "giro", true), 0.0, Vector3(5, 0, 0))
	anims["respirar"] = resp
	CowAnimacao.tocar(est2, resp, 0.5)
	_ok(_perto(CowAnimacao.pose(anims, est2, 1.0)["partes"]["perna_d"]["giro"], Vector3(5, 0, 0)), "modo somar soma por cima")

	# --- no sim: marcas e fim viram eventos; velocidade; mexer parte ---------------------
	var p := CowProjeto.new()
	p.modelos["bicho"] = CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	p.modelos["bicho"]["propriedades"] = [{"nome": "passos", "tipo": "num", "inicial": 0.0}, {"nome": "fins", "tipo": "num", "inicial": 0.0}, {"nome": "brilho", "tipo": "num", "inicial": 0.0}]
	p.modelos["bicho"]["regras"] = ["pisar"]
	var g := CowGrafo.new()
	g.id = "pisar"
	var em := g.novo_no("ev.marca", {"marca": "Pisa"})
	g.ligar(em, "então", g.novo_no("dado.somar", {"propriedade": "passos", "quanto": 1.0}), ">")
	var ef := g.novo_no("ev.fim_animacao")
	g.ligar(ef, "então", g.novo_no("dado.somar", {"propriedade": "fins", "quanto": 1.0}), ">")
	p.regras["pisar"] = g
	var cam := CowAnimacao.nova("caminhar", "Caminhar")
	cam["duracao"] = 1.0
	cam["marcas"] = [{"t": 0.25, "nome": "pisa"}, {"t": 0.75, "nome": "pisa"}]
	p.animacoes["caminhar"] = cam
	var golpe := CowAnimacao.nova("golpe", "Golpe")
	golpe["repetir"] = false
	golpe["duracao"] = 0.5
	golpe["marcas"] = [{"t": 0.2, "nome": "pisa"}]
	p.animacoes["golpe"] = golpe
	var pisca := CowAnimacao.nova("pisca", "Pisca")
	pisca["camada"] = 3
	var fb := CowAnimacao.faixa(pisca, "prop", "brilho", "valor", true)
	CowAnimacao.por_chave(fb, 0.0, 0.0, "linear")
	CowAnimacao.por_chave(fb, 0.5, 10.0, "linear")
	p.animacoes["pisca"] = pisca
	var s := CowSim.new(p)
	var b := s.criar("bicho", {"posicao": Vector3.ZERO})
	s.avancar(0.0)
	_ok(s.tocar_animacao(b, "Caminhar"), "tocar pelo nome")
	s.avancar(2.1)
	_ok(int(b.props["passos"]) == 4, "duas voltas, duas marcas cada: %s passos" % b.props["passos"])
	# velocidade em dobro: 2 voltas em 1 s
	s.velocidade_animacao(b, "caminhar", 2.0)
	var antes := int(b.props["passos"])
	s.avancar(1.0)
	_ok(int(b.props["passos"]) - antes == 4, "em dobro, quatro marcas em 1 s (%d)" % (int(b.props["passos"]) - antes))
	# trocar por um golpe: as marcas da caminhada param, a do golpe acontece, e o fim vira evento
	s.tocar_animacao(b, "golpe")
	antes = int(b.props["passos"])
	s.avancar(1.0)
	_ok(int(b.props["passos"]) - antes == 1 and int(b.props["fins"]) == 1, "golpe: uma marca e Ao terminar (%d, %s)" % [int(b.props["passos"]) - antes, b.props["fins"]])
	_ok(CowAnimacao.tocando(b.anim, "golpe").is_empty(), "o golpe terminou e não conta mais como tocando")
	# faixa de propriedade muda a entidade de verdade
	s.tocar_animacao(b, "pisca")
	s.avancar(0.25)
	_ok(float(b.props["brilho"]) > 3.0 and float(b.props["brilho"]) < 7.0, "faixa de propriedade: brilho %.1f" % float(b.props["brilho"]))
	# parar
	s.parar_animacao(b, "")
	s.avancar(0.5)
	_ok((b.anim.get("tocando", []) as Array).is_empty(), "parar todas")
	# caixinhas: Tocar, Tocando?, Mexer parte
	var q := CowQuadro.new(CowGrafo.new(), b)
	var nt := q.grafo.novo_no("anim.tocar", {"animação": "caminhar", "velocidade": 0.0, "repetir": "não"})
	s._correr(q, nt)
	var tc := q.grafo.novo_no("anim.tocando", {"animação": "Caminhar"})
	_ok(s._calcular(q, tc, s.meta(q.grafo, tc))["sim"] == true, "Tocando animação? = sim")
	var nmx := q.grafo.novo_no("anim.mexer", {"parte": "Cabeça", "o que": "giro", "y": 40.0, "segundos": 0.0})
	s._correr(q, nmx)
	_ok(_perto(CowAnimacao.pose(p.animacoes, b.anim, s.tempo)["partes"]["cabeca"]["giro"], Vector3(0, 40, 0)), "Mexer parte gira a cabeça por cima")
	s.avancar(1.5)
	_ok(not s._calcular(q, tc, s.meta(q.grafo, tc))["sim"], "com repetir = não, para sozinha")
	_sem_avisos(s, "animação no sim")
	s.tocar_animacao(b, "nao_existe")
	_ok(not s.avisos.is_empty(), "animação que não existe avisa")

	# --- movimentos automáticos: andando / parado -------------------------------------------
	var p2 := CowProjeto.new()
	p2.modelos["gente"] = CowProjeto.novo_modelo_vazio("gente", "Gente")
	p2.modelos["gente"]["movimentos"] = [{"animacao": "Andar", "quando": "andando"}, {"animacao": "Parado", "quando": "parado"}]
	var an2 := CowAnimacao.nova("andar", "Andar")
	var pa2 := CowAnimacao.nova("parado", "Parado")
	p2.animacoes["andar"] = an2
	p2.animacoes["parado"] = pa2
	var s2 := CowSim.new(p2)
	var gte := s2.criar("gente", {"posicao": Vector3.ZERO})
	s2.avancar(0.1)
	_ok(not CowAnimacao.tocando(gte.anim, "parado").is_empty(), "parada: toca Parado sozinha")
	for i in 20:
		s2.mudar(gte, "posicao", Vector3(0.1 * (i + 1), 0, 0))
		s2.avancar(0.05)
	_ok(not CowAnimacao.tocando(gte.anim, "andar").is_empty(), "andando: troca para Andar sozinha")
	for i in 20:
		s2.avancar(0.05)
	_ok(not CowAnimacao.tocando(gte.anim, "parado").is_empty(), "parou: volta para Parado")
	# um golpe da lógica na mesma camada não é atropelado pelo automático
	var gp := CowAnimacao.nova("golpe", "Golpe")
	gp["repetir"] = false
	gp["duracao"] = 0.6
	p2.animacoes["golpe"] = gp
	s2.tocar_animacao(gte, "golpe")
	s2.avancar(0.3)
	_ok(not CowAnimacao.tocando(gte.anim, "golpe").is_empty(), "o golpe continua mesmo com o automático")
	s2.avancar(0.6)
	_ok(not CowAnimacao.tocando(gte.anim, "parado").is_empty(), "depois do golpe, volta para Parado")
	# salvar e abrir o projeto guarda animações e movimentos
	var pasta := OS.get_user_data_dir().path_join("teste_animacao")
	_ok(p2.salvar(pasta), "salvar projeto com animações")
	var p3 := CowProjeto.abrir(pasta)
	_ok(p3.animacoes.has("andar") and (p3.modelos["gente"]["movimentos"] as Array).size() == 2, "animações e movimentos voltam ao abrir")

	# movimento de interface: a habilidade pronta pulsa (recarga = 0), senão fica parada
	p2.modelos["gente"]["propriedades"] = [{"nome": "recarga", "tipo": "num", "inicial": 2.0}]
	var s3 := CowSim.new(p2)
	var jog := s3.criar("gente", {"posicao": Vector3.ZERO}, "heroi")
	var el := CowTela.elemento("texto", "habilidade")
	el["liga"] = {"quem": "nome", "nome": "heroi", "propriedade": "", "maximo": "100"}
	el["mov"] = {"tipo": "pulsar", "forca": 1.0, "vel": 1.0, "quando": {"modo": "compara", "propriedade": "recarga", "comparacao": "=", "valor": 0.0}}
	var mem := {}
	var parado_ := true
	for i in 10:
		parado_ = parado_ and float(CowTela.movimento(el, s3, mem, i * 0.13)["esc"]) == 1.0
	_ok(parado_, "com recarga, o botão não pulsa")
	s3.mudar(jog, "recarga", 0.0)
	var mexeu_ := false
	for i in 10:
		mexeu_ = mexeu_ or float(CowTela.movimento(el, s3, mem, i * 0.13)["esc"]) > 1.01
	_ok(mexeu_, "habilidade pronta: pulsa")


## Esqueleto: partes, pai, ponto de giro, pintar cubinhos, espelhar, e as malhas separadas por parte.
func _teste_esqueleto() -> void:
	var cubos := {}
	for y in 10:
		cubos[Vector3i(0, y, 0)] = Modelo.valor(1, 0)
	for x in range(1, 5):
		cubos[Vector3i(x, 8, 0)] = Modelo.valor(1, 0)
		cubos[Vector3i(-x, 8, 0)] = Modelo.valor(2, 0)
	var esq := CowEsqueleto.novo(cubos)
	_ok(CowEsqueleto.nomes(esq) == ["corpo"], "esqueleto novo só tem o corpo")
	var bd := CowEsqueleto.adicionar(esq, "braço", "corpo", Vector3(1, 8.5, 0.5))
	_ok(bd == "braço", "parte nova")
	_ok(CowEsqueleto.adicionar(esq, "braço") == "braço 2", "nome repetido ganha número")
	CowEsqueleto.apagar(esq, "braço 2")
	var mao := CowEsqueleto.adicionar(esq, "mão", "braço", Vector3(3, 8.5, 0.5))
	_ok(not CowEsqueleto.mudar_pai(esq, "braço", "mão"), "não deixa uma parte ser filha da própria filha")
	_ok(CowEsqueleto.ordem(esq) == ["corpo", "braço", "mão"], "ordem: pai antes do filho")
	var m := {}
	for x in range(1, 3):
		m[Vector3i(x, 8, 0)] = "braço"
	for x in range(3, 5):
		m[Vector3i(x, 8, 0)] = mao
	CowEsqueleto.gravar_mapa(esq, m)
	_ok(CowEsqueleto.mapa(esq).size() == 4, "pintar 4 cubinhos")
	# ligados: o braço do outro lado (material 2), a partir de uma ponta
	_ok(CowEsqueleto.ligados(cubos, CowEsqueleto.mapa(esq), Vector3i(-4, 8, 0)).size() == 4, "encher os ligados da mesma cor")
	_ok(CowEsqueleto.bola(cubos, Vector3i(0, 5, 0), 1.0).size() == 3, "pincel em bola")
	var outro := CowEsqueleto.espelhar(esq, cubos, "braço", "braço esquerdo")
	var mp := CowEsqueleto.mapa(esq)
	_ok(outro != "" and mp.get(Vector3i(-2, 8, 0), "") == outro and mp.get(Vector3i(-1, 8, 0), "") == outro, "espelhar copia a parte para o outro lado")
	_ok(_perto(CowEsqueleto.pivo(esq, outro), Vector3(0, 8.5, 0.5)), "o ponto de giro espelhado: %s" % CowEsqueleto.pivo(esq, outro))
	_ok(CowEsqueleto.renomear(esq, "braço", "braço direito") and CowEsqueleto.parte(esq, "mão")["pai"] == "braço direito", "renomear leva os filhos junto")
	# malhas por parte: cada uma em volta do ponto de giro dela
	var sep := CowMalhas.separar(cubos, 0.1, esq)
	var nomes_sep: Array = sep["partes"].map(func(x: Dictionary) -> String: return x["nome"])
	_ok(nomes_sep.size() == 4 and nomes_sep[0] == "corpo", "uma malha por parte: %s" % str(nomes_sep))
	var total := 0
	for x: Dictionary in sep["partes"]:
		total += (x["casas"] as Dictionary).size()
	_ok(total == cubos.size(), "nenhum cubinho some ou repete ao separar")
	var bm: Dictionary = sep["partes"].filter(func(x: Dictionary) -> bool: return x["nome"] == "braço direito")[0]
	var aabb: AABB = (bm["malha"] as ArrayMesh).get_aabb()
	_ok(aabb.position.x >= -0.01 and aabb.position.x < 0.05, "a malha do braço começa no ponto de giro (ombro): %.3f" % aabb.position.x)
	# no projeto: salvar e abrir
	var p := CowProjeto.new()
	p.esqueletos["boneco"] = esq
	var pasta := OS.get_user_data_dir().path_join("teste_esqueleto")
	_ok(p.salvar(pasta), "salvar com esqueleto")
	var p2 := CowProjeto.abrir(pasta)
	_ok(CowEsqueleto.mapa(p2.esqueletos["boneco"]).size() == CowEsqueleto.mapa(esq).size(), "o esqueleto volta igual")


func _cruzamentos(a: PackedFloat32Array, de := 0, ate := -1) -> int:
	var n := 0
	if ate < 0:
		ate = a.size()
	for i in range(maxi(de, 1), ate):
		if (a[i - 1] < 0.0) != (a[i] < 0.0):
			n += 1
	return n


func _energia(a: PackedFloat32Array, de: int, ate: int) -> float:
	var e := 0.0
	for i in range(de, mini(ate, a.size())):
		e += a[i] * a[i]
	return e / maxf(float(ate - de), 1.0)


## Som: síntese (frequência, tom e velocidade separados, envelope, filtro, eco, limite), todos os
## prontos, música (duração, notas, pista ligada a propriedade) e as caixinhas e marcas no sim.
func _teste_som() -> void:
	var T := CowSom.TAXA
	var s := CowSom.novo("t", "Teste")
	var c: Dictionary = s["camadas"][0]
	c["envelope"] = {"ataque": 0.0, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.0}
	var a := CowSom.amostras(s)
	_ok(a.size() == T, "1 s de som = %d amostras (%d)" % [T, a.size()])
	_ok(absi(_cruzamentos(a) - 880) <= 6, "seno de 440 Hz cruza o zero ~880 vezes: %d" % _cruzamentos(a))
	s["tom"] = 12.0
	var a2 := CowSom.amostras(s)
	_ok(absi(_cruzamentos(a2) - 1760) <= 10 and a2.size() == T, "tom +12: uma oitava acima, mesma duração (%d)" % _cruzamentos(a2))
	s["tom"] = 0.0
	s["velocidade"] = 2.0
	var a3 := CowSom.amostras(s)
	_ok(absi(a3.size() - T / 2) <= 2 and absi(_cruzamentos(a3) - 440) <= 6, "velocidade 2: metade do tempo, mesma altura (%d amostras, %d)" % [a3.size(), _cruzamentos(a3)])
	s["velocidade"] = 1.0
	c["freq_fim"] = 880.0
	var a4 := CowSom.amostras(s)
	_ok(_cruzamentos(a4, T * 3 / 4, T) > _cruzamentos(a4, 0, T / 4) * 1.5, "a frequência sobe até o fim")
	c["freq_fim"] = 440.0
	c["envelope"] = {"ataque": 0.5, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.2}
	var a5 := CowSom.amostras(s)
	_ok(_energia(a5, 0, T / 10) < _energia(a5, T / 2, T / 2 + T / 10) * 0.2 and _energia(a5, T - T / 50, T) < _energia(a5, T / 2, T / 2 + T / 10) * 0.2, "envelope: nasce devagar e some no fim")
	# filtro passa-baixa abafa o ruído
	var r := CowSom.novo("r", "Ruído")
	r["camadas"] = [CowSom.camada("ruído", 0.0)]
	var cr: Dictionary = r["camadas"][0]
	cr["envelope"] = {"ataque": 0.0, "decaimento": 0.0, "sustentacao": 1.0, "soltura": 0.0}
	var livre := _cruzamentos(CowSom.amostras(r))
	cr["filtro"] = {"tipo": "passa-baixa", "corte": 300.0, "corte_fim": 300.0, "ressonancia": 0.3}
	var abafado := _cruzamentos(CowSom.amostras(r))
	_ok(abafado < livre / 3, "passa-baixa abafa o ruído (%d -> %d cruzamentos)" % [livre, abafado])
	# eco: um estalo curto volta depois do atraso
	var e := CowSom.novo("e", "Estalo")
	var ce: Dictionary = e["camadas"][0]
	ce["duracao"] = 0.05
	ce["envelope"] = {"ataque": 0.0, "decaimento": 0.02, "sustentacao": 0.0, "soltura": 0.02}
	e["duracao"] = 0.1
	e["eco"] = {"atraso": 0.3, "retorno": 0.5, "mistura": 0.8}
	var ae := CowSom.amostras(e)
	_ok(ae.size() > int(0.6 * T) and _energia(ae, int(0.3 * T), int(0.35 * T)) > 0.001 and _energia(ae, int(0.18 * T), int(0.28 * T)) < 0.0001, "eco: o estalo volta 0,3 s depois")
	# volume nunca estoura; repetir vira laço
	var alto := CowSom.novo("a", "Alto")
	alto["camadas"] = [CowSom.camada("quadrada", 200.0), CowSom.camada("quadrada", 201.0), CowSom.camada("serra", 150.0)]
	alto["volume"] = 1.0
	var aa := CowSom.amostras(alto)
	var pico := 0.0
	for x in aa:
		pico = maxf(pico, absf(x))
	_ok(pico <= 0.981, "o volume nunca passa do limite (%.3f)" % pico)
	alto["repetir"] = true
	_ok(CowSom.stream(alto).loop_mode == AudioStreamWAV.LOOP_FORWARD, "som que repete vira laço")
	# todos os prontos fazem som
	var mudos := []
	for pr: String in CowSom.PRONTOS:
		var sp := CowSom.novo("p", pr, pr)
		if _energia(CowSom.amostras(sp), 0, T) < 1e-5:
			mudos.append(pr)
	_ok(mudos.is_empty(), "todos os prontos fazem som (mudos: %s)" % str(mudos))
	_ok(CowSom.nota(440.0) == "Lá 4" and CowSom.nota(261.63) == "Dó 4", "nome das notas: %s, %s" % [CowSom.nota(440.0), CowSom.nota(261.63)])

	# --- música ------------------------------------------------------------------------------
	var p := CowProjeto.new()
	var bip := CowSom.novo("bip", "Bip")
	bip["duracao"] = 0.1
	(bip["camadas"][0] as Dictionary)["duracao"] = 0.1
	p.sons["bip"] = bip
	var m := CowMusica.nova("tema", "Tema")
	m["tempo"] = 120.0
	m["compassos"] = 1
	_ok(is_equal_approx(CowMusica.duracao(m), 2.0), "1 compasso de 4 batidas a 120 = 2 s (%.2f)" % CowMusica.duracao(m))
	var pi := CowMusica.pista("Melodia", "Bip")
	CowMusica.alternar_nota(pi, 0, 0)
	CowMusica.alternar_nota(pi, 8, 12)
	_ok(not CowMusica.alternar_nota(pi, 8, 12) and (pi["notas"] as Array).size() == 1, "clicar de novo tira a nota")
	CowMusica.alternar_nota(pi, 8, 12)
	(m["pistas"] as Array).append(pi)
	var am := CowMusica.amostras_pista(p.sons, m, pi)
	_ok(am.size() == 2 * T, "a pista tem o tamanho da música")
	_ok(_energia(am, 0, T / 20) > 1e-4 and _energia(am, T / 2, T - T / 20) < 1e-7 and _energia(am, T, T + T / 20) > 1e-4, "as notas tocam nos passos marcados e o resto fica em silêncio")
	_ok(_cruzamentos(am, T, T + T / 20) > _cruzamentos(am, 0, T / 20) * 1.7, "a nota +12 é uma oitava acima")
	_ok(CowMusica.streams(p.sons, m).size() == 1, "uma faixa de som por pista")
	# trilha dinâmica: o volume sobe com a propriedade
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.modelos["heroi"]["propriedades"] = [{"nome": "perigo", "tipo": "num", "inicial": 10.0}]
	var sim := CowSim.new(p)
	var h := sim.criar("heroi", {"posicao": Vector3.ZERO})
	sim.camera["seguir"] = h
	pi["liga"] = {"quem": "jogador", "propriedade": "perigo", "de": 20.0, "ate": 80.0}
	_ok(CowMusica.volume_ligado(pi, sim) == 0.0, "perigo baixo: a pista fica calada")
	sim.mudar(h, "perigo", 50.0)
	_ok(is_equal_approx(CowMusica.volume_ligado(pi, sim), 0.5), "perigo no meio: meio volume")
	sim.mudar(h, "perigo", 95.0)
	_ok(CowMusica.volume_ligado(pi, sim) == 1.0, "perigo alto: volume cheio")
	p.musicas["tema"] = m

	# --- no sim: caixinhas e marcas --------------------------------------------------------
	var q := CowQuadro.new(CowGrafo.new(), h)
	var nt := q.grafo.novo_no("som.tocar", {"som": "Bip", "volume": 0.5})
	sim._correr(q, nt)
	_ok(sim.sons.size() == 1 and sim.sons[0]["entidade"] == h and is_equal_approx(float(sim.sons[0]["volume"]), 0.5), "Tocar som pede o som no lugar da entidade")
	var nm := q.grafo.novo_no("som.musica", {"música": "Tema", "segundos": 2.0})
	sim._correr(q, nm)
	_ok(sim.musica.get("id") == "tema", "Tocar música troca a música")
	var npr := q.grafo.novo_no("som.prender", {"som": "Bip"})
	sim._correr(q, npr)
	_ok(h.props.get("som") == "Bip", "Prender som")
	var an := CowAnimacao.nova("pisar", "Pisar")
	an["marcas"] = [{"t": 0.1, "nome": "pé", "som": "Bip"}]
	p.animacoes["pisar"] = an
	sim.sons.clear()
	sim.tocar_animacao(h, "pisar")
	sim.avancar(0.3)
	_ok(sim.sons.size() == 1 and sim.sons[0]["som"] == "Bip", "a marca da animação toca o som dela")
	var nx := q.grafo.novo_no("som.tocar", {"som": "nao existe"})
	sim._correr(q, nx)
	_ok(not sim.avisos.is_empty(), "som que não existe avisa")
	var pasta := OS.get_user_data_dir().path_join("teste_som")
	_ok(p.salvar(pasta), "salvar com sons e músicas")
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2.sons.has("bip") and (p2.musicas["tema"]["pistas"] as Array).size() == 1, "sons e músicas voltam ao abrir")
	# o som salvo e reaberto (números viram decimais no JSON) soa igual
	_ok(CowSom.amostras(p2.sons["bip"]).size() == CowSom.amostras(bip).size(), "o som reaberto tem o mesmo tamanho")


## Mundos grandes: chão em pedaços (só o que mudou é refeito), peças com menos detalhe de longe,
## o sim avisando quem mudou, regras mais devagar longe do jogador e geração que dá para cancelar.
func _teste_escala() -> void:
	# pedaços do chão: juntos têm os mesmos triângulos que a malha inteira
	var t := CowTerreno.novo(64, 1.0)
	t.esculpir("subir", Vector3(3, 0, -5), 6.0, 2.0, "redondo", 0.5, 0.0, 1)
	var inteiro := (t.malha().surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var soma := 0
	for cj in 2:
		for ci in 2:
			soma += (t.malha_pedaco(ci * 32, cj * 32, ci * 32 + 32, cj * 32 + 32).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_ok(soma == inteiro, "os pedaços do chão somam a malha inteira (%d e %d vértices)" % [soma, inteiro])
	var h00 := t.hash_pedaco(0, 0, 32, 32)
	var h11 := t.hash_pedaco(32, 32, 64, 64)
	t.alturas[60 * 65 + 60] += 1.0
	_ok(t.hash_pedaco(0, 0, 32, 32) == h00 and t.hash_pedaco(32, 32, 64, 64) != h11, "mexer num canto só muda o pedaço dele")
	t.alturas[32 * 65 + 32] += 1.0
	_ok(t.hash_pedaco(0, 0, 32, 32) != h00, "mexer na borda muda os dois lados (as normais olham o vizinho)")
	# peça com menos detalhe
	var p := CowProjeto.abrir(ProjectSettings.globalize_path("res://projetos/exemplo"))
	var base: ArrayMesh = CowMalhas.da_peca(p, "carvalho")[0]
	var lod1: ArrayMesh = CowMalhas.da_peca_lod(p, "carvalho", 1)[0]
	var nb := (base.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var nl := (lod1.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_ok(nl < nb / 2 and nl > 0, "de longe a árvore tem bem menos faces (%d -> %d vértices)" % [nb, nl])
	var ab := base.get_aabb()
	var al := lod1.get_aabb()
	_ok(absf(ab.size.y - al.size.y) < 0.3 and absf(ab.size.x - al.size.x) < 0.4, "e o mesmo tamanho (%.2f x %.2f)" % [ab.size.y, al.size.y])
	# o sim avisa quem mudou (para desenhar só isso)
	var pr := CowProjeto.new()
	pr.modelos["bicho"] = CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	pr.modelos["bicho"]["propriedades"] = [{"nome": "fome", "tipo": "num", "inicial": 0.0}]
	pr.modelos["bicho"]["regras"] = ["fome"]
	var g := CowGrafo.new()
	g.id = "fome"
	var cada := g.novo_no("ev.cada", {"segundos": 1.0})
	var soma_ := g.novo_no("dado.somar", {"propriedade": "fome", "quanto": 1.0})
	g.ligar(cada, "então", soma_, ">")
	var guarda := g.novo_no("dado.mudar", {"propriedade": "passou_ult"})
	g.ligar(soma_, "então", guarda, ">")
	g.ligar(cada, "passou", guarda, "valor")
	pr.regras["fome"] = g
	pr.modelos["jogador"] = CowProjeto.novo_modelo_vazio("jogador", "Jogador")
	var s := CowSim.new(pr)
	var jog := s.criar("jogador", {"posicao": Vector3.ZERO})
	var perto := s.criar("bicho", {"posicao": Vector3(10, 0, 0)})
	var longe := s.criar("bicho", {"posicao": Vector3(200, 0, 0)})
	_ok(s.mudados.has(perto.id) and s.mudados.has(longe.id), "criar avisa quem mudou")
	s.mudados = {}
	s.mudar(perto, "fome", 3.0)
	_ok(s.mudados.size() == 1 and s.mudados.has(perto.id), "mudar uma propriedade avisa só ela")
	s.mudar(perto, "fome", 0.0)
	# longe do jogador: mais devagar
	s.camera["seguir"] = jog
	pr.modelos["bicho"]["longe"] = {"modo": "devagar", "metros": 60.0, "vezes": 4}
	s._longe_cache.clear()
	s._tem_longe = true
	s.avancar(8.05)
	_ok(int(perto.props["fome"]) == 8, "perto roda normal: fome %s" % perto.props["fome"])
	_ok(int(longe.props["fome"]) == 2 and is_equal_approx(float(longe.props.get("passou_ult", 0.0)), 4.0), "longe roda 4 vezes mais devagar e \"passou\" diz 4 s (fome %s, passou %s)" % [longe.props["fome"], longe.props.get("passou_ult")])
	pr.modelos["bicho"]["longe"] = {"modo": "parado", "metros": 60.0}
	s._longe_cache.clear()
	var f0 := int(longe.props["fome"])
	s.avancar(5.0)
	_ok(int(longe.props["fome"]) == f0, "longe e parado: não roda")
	s.mudar(longe, "posicao", Vector3(20, 0, 0))
	s.avancar(1.05)
	_ok(int(longe.props["fome"]) == f0 + 1 and float(longe.props.get("passou_ult", 0.0)) > 5.0, "voltou para perto: roda, e \"passou\" conta o tempo parado (%s)" % longe.props.get("passou_ult"))
	# gerar noutra linha e cancelar
	var pg := CowProjeto.new()
	pg.mundos["m"] = {"id": "m", "nome": "M", "entidades": [], "terreno": CowTerreno.novo(200, 1.0).para_json()}
	var gg := CowGrafo.new()
	gg.id = "gerar"
	var ev := gg.novo_no("ev.gerar")
	var cc := gg.novo_no("ter.cada_casa", {"passo": 1.0})
	var mu := gg.novo_no("ter.mudar_altura", {"altura": 1.0})
	gg.ligar(ev, "então", cc, ">")
	gg.ligar(cc, "cada casa", mu, ">")
	gg.ligar(cc, "ponto", mu, "ponto")
	pg.regras["gerar"] = gg
	pg.modelos[CowProjeto.MUNDO]["regras"] = ["gerar"]
	var sg := CowGerador.novo_sim(pg, "m", 1)
	var th := Thread.new()
	th.start(func() -> Dictionary: return CowGerador.gerar(pg, "m", 1, Rect2(), [], sg))
	var espera := Time.get_ticks_msec()
	while sg.progresso < 0.05 and Time.get_ticks_msec() - espera < 20000:
		OS.delay_msec(5)
	var andou := sg.progresso
	sg.cancelar = true
	var r: Dictionary = th.wait_to_finish()
	_ok(andou > 0.0 and andou < 1.0, "a geração conta o andamento (%.2f)" % andou)
	_ok(bool(r.get("cancelado", false)) and r["entidades"].is_empty(), "cancelar para a geração sem mudar nada")


## Encaixes e equipar; telas em cima das entidades; arrastar itens entre grades.
func _teste_equipar_e_telas_no_mundo() -> void:
	var cubos := {}
	for y in 10:
		cubos[Vector3i(0, y, 0)] = Modelo.valor(1, 0)
	for x in range(1, 5):
		cubos[Vector3i(x, 8, 0)] = Modelo.valor(1, 0)
	var esq := CowEsqueleto.novo(cubos)
	var br := CowEsqueleto.adicionar(esq, "braço", "corpo", Vector3(1, 8.5, 0.5))
	var m := {}
	for x in range(1, 5):
		m[Vector3i(x, 8, 0)] = br
	CowEsqueleto.gravar_mapa(esq, m)
	var en := CowEsqueleto.adicionar_encaixe(esq, "mão", br, Vector3(5, 8.5, 0.5))
	_ok(en == "mão" and CowEsqueleto.adicionar_encaixe(esq, "mão", br, Vector3.ZERO) == "mão 2", "encaixes com nomes sem repetir")
	CowEsqueleto.apagar_encaixe(esq, "mão 2")
	var sep := CowMalhas.separar(cubos, 0.1, esq)
	var e0: Dictionary = sep["encaixes"][0]
	_ok(e0["chave_parte"] == "braco" and _perto(e0["pos"], Vector3(0.4, 0, 0)), "o encaixe fica preso no braço, 0,4 m do ombro: %s" % e0["pos"])
	CowEsqueleto.renomear(esq, br, "braço direito")
	_ok(CowEsqueleto.encaixe(esq, "mão")["parte"] == "braço direito", "renomear a parte leva o encaixe junto")
	CowEsqueleto.apagar(esq, "braço direito")
	_ok(CowEsqueleto.encaixe(esq, "mão")["parte"] == "corpo", "apagar a parte passa o encaixe para o pai")
	# caixinhas Equipar / Desequipar / Equipado em
	var p := CowProjeto.new()
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.modelos["heroi"]["propriedades"] = [{"nome": "mochila", "tipo": "lista", "inicial": []}, {"nome": "vida", "tipo": "num", "inicial": 30.0}]
	p.modelos["bau"] = CowProjeto.novo_modelo_vazio("bau", "Baú")
	p.modelos["bau"]["propriedades"] = [{"nome": "itens", "tipo": "lista", "inicial": []}]
	var s := CowSim.new(p)
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	var q := CowQuadro.new(CowGrafo.new(), h)
	s._correr(q, q.grafo.novo_no("fx.equipar", {"encaixe": "mão", "peça": "espada"}))
	s._correr(q, q.grafo.novo_no("fx.equipar", {"encaixe": "cabeça", "peça": "elmo"}))
	var eq := q.grafo.novo_no("fx.equipado", {"encaixe": "mão"})
	_ok(s._calcular(q, eq, s.meta(q.grafo, eq))["peça"] == "espada" and (h.props["equipar"] as Dictionary).size() == 2, "Equipar prende peças nos encaixes")
	s._correr(q, q.grafo.novo_no("fx.desequipar", {"encaixe": "mão"}))
	_ok(not (h.props["equipar"] as Dictionary).has("mão") and (h.props["equipar"] as Dictionary).has("cabeça"), "Desequipar tira só aquele encaixe")
	# tela no mundo: "De quem" = "ela" lê a entidade onde a tela está
	var t := CowTela.nova("vida_inimigo", "Vida do inimigo")
	_ok(CowTela.caixa_mundo(t) == Vector2.ZERO, "tela comum não tem caixa no mundo")
	t["no_mundo"]["ligado"] = true
	_ok(CowTela.caixa_mundo(t) == Vector2(200, 60), "tela no mundo tem caixa")
	var b := CowTela.elemento("barra", "vida")
	b["liga"] = {"quem": "ela", "nome": "", "propriedade": "vida", "maximo": "100"}
	var h2 := s.criar("heroi", {"posicao": Vector3(4, 0, 0)})
	s.mudar(h2, "vida", 80.0)
	CowTela.contexto = h2
	var f2 := CowTela.fracao(b, s)
	CowTela.contexto = h
	var f1 := CowTela.fracao(b, s)
	CowTela.contexto = null
	_ok(is_equal_approx(f2, 0.8) and is_equal_approx(f1, 0.3), "cada entidade mostra a própria vida (%.2f e %.2f)" % [f2, f1])
	# arrastar entre grades: do herói para o baú, trocando quando a casa está ocupada
	var bau := s.criar("bau", {"posicao": Vector3(2, 0, 0)})
	s.mudar(h, "mochila", [{"nome": "Espada"}, {"nome": "Poção"}])
	s.mudar(bau, "itens", [{"nome": "Ouro"}])
	var tj := CowTelasJogo.new()
	tj.sim = s
	var g1 := CowTela.elemento("grade", "mochila")
	var g2 := CowTela.elemento("grade", "bau")
	var tela_a := {"nome": "Mochila"}
	var tela_b := {"nome": "Baú"}
	tj._mover_item([Rect2(), g1, tela_a, 1, h, "mochila", 2], [Rect2(), g2, tela_b, 5, bau, "itens", 1])
	_ok((h.props["mochila"] as Array).size() == 1 and (bau.props["itens"] as Array).size() == 2 and bau.props["itens"][1]["nome"] == "Poção", "arrastar para uma casa vazia do baú passa o item")
	tj._mover_item([Rect2(), g1, tela_a, 0, h, "mochila", 1], [Rect2(), g2, tela_b, 0, bau, "itens", 2])
	_ok(h.props["mochila"][0]["nome"] == "Ouro" and bau.props["itens"][0]["nome"] == "Espada", "soltar numa casa ocupada troca os itens")
	tj._mover_item([Rect2(), g2, tela_b, 0, bau, "itens", 2], [Rect2(), g2, tela_b, 1, bau, "itens", 2])
	_ok(bau.props["itens"][0]["nome"] == "Poção" and bau.props["itens"][1]["nome"] == "Espada", "na mesma grade, troca de lugar")
	tj.free()


## Biblioteca: levar um modelo com tudo de que depende, trazer para outro projeto, e os conflitos.
func _teste_biblioteca() -> void:
	var origem := CowProjeto.abrir(ProjectSettings.globalize_path("res://projetos/exemplo"))
	var pac := CowBiblioteca.pacote(origem, [["modelo", "arvore"], ["modelo", "vila"]], "Árvores e vilas")
	var rec: Dictionary = pac["recursos"]
	_ok(rec["modelo"].has("arvore") and rec["regra"].has("ser_cortada") and rec["peca"].has("carvalho") and rec["peca"].has("toco"), "a árvore leva a regra, a peça dela e a peça do toco (a regra troca a aparência)")
	_ok(rec["caixinha"].has("crise_climatica") and rec["regra"].has("vida_da_vila"), "a vila leva a regra e a caixinha que ela usa")
	var pasta := OS.get_user_data_dir().path_join("teste_biblioteca")
	CowStudio._apagar_pasta(pasta)
	var caminho := CowBiblioteca.salvar(pac, pasta.path_join("pacotes"))
	_ok(caminho != "" and CowBiblioteca.pacotes(pasta.path_join("pacotes")).size() == 1, "o pacote vai para a pasta da biblioteca")
	# trazer para um projeto novo
	var destino := CowProjeto.new()
	_ok(destino.salvar(pasta.path_join("projeto_novo")), "projeto novo")
	var rel := CowBiblioteca.importar(destino, CowBiblioteca.ler(caminho))
	_ok(destino.modelos.has("arvore") and destino.regras.has("ser_cortada") and destino.caixinhas.has("crise_climatica") and destino.pecas.has("carvalho") and FileAccess.file_exists(destino.pecas["carvalho"]), "trouxe o modelo, a regra, a caixinha e a peça (%d novos)" % rel["novos"].size())
	# funciona de verdade no outro projeto
	var s := CowSim.new(destino)
	var a := s.criar("arvore", {"posicao": Vector3.ZERO})
	s.interagir(s.mundo, a)
	s.avancar(0.1)
	_ok(int(a.props["vida"]) == 2, "a regra trazida roda no outro projeto (vida %s)" % a.props["vida"])
	# trazer de novo: tudo igual
	var rel2 := CowBiblioteca.importar(destino, CowBiblioteca.ler(caminho))
	_ok(rel2["novos"].is_empty() and rel2["mantidos"].is_empty() and not rel2["iguais"].is_empty(), "trazer de novo não muda nada (tudo igual)")
	# mudou aqui: sem "trocar", o daqui fica; com, vem o da biblioteca
	destino.modelos["arvore"]["descricao"] = "mudada aqui"
	_ok(CowBiblioteca.conflitos(destino, CowBiblioteca.ler(caminho)).size() == 1, "o conflito aparece")
	CowBiblioteca.importar(destino, CowBiblioteca.ler(caminho))
	_ok(destino.modelos["arvore"]["descricao"] == "mudada aqui", "sem trocar: o que você mudou fica")
	CowBiblioteca.importar(destino, CowBiblioteca.ler(caminho), true)
	_ok(destino.modelos["arvore"]["descricao"] == "", "trocando: vem o da biblioteca")
	# outros tipos levam o que usam
	var pa := CowProjeto.new()
	pa.sons["bip"] = CowSom.novo("bip", "Bip")
	var mu := CowMusica.nova("tema", "Tema")
	(mu["pistas"] as Array).append(CowMusica.pista("P", "Bip"))
	pa.musicas["tema"] = mu
	var an := CowAnimacao.nova("passo", "Passo")
	an["marcas"] = [{"t": 0.1, "nome": "pé", "som": "Bip"}]
	pa.animacoes["passo"] = an
	var pk2 := CowBiblioteca.pacote(pa, [["musica", "tema"], ["animacao", "passo"]])
	_ok(pk2["recursos"]["som"].has("bip") and pk2["recursos"]["musica"].has("tema") and pk2["recursos"]["animacao"].has("passo"), "música e animação levam o som que usam")


## Cenas: câmera, andar, falar, legenda, evento, transição, conversa que pausa, fim e pular.
func _teste_cenas() -> void:
	var p := CowProjeto.new()
	p.modelos["pessoa"] = CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	p.modelos[CowProjeto.MUNDO]["propriedades"] = [{"nome": "chegou", "tipo": "num", "inicial": 0.0}, {"nome": "fim", "tipo": "texto", "inicial": ""}]
	p.modelos[CowProjeto.MUNDO]["regras"] = ["ouvir"]
	var g := CowGrafo.new()
	g.id = "ouvir"
	var ev := g.novo_no("ev.receber", {"evento": "chegou"})
	g.ligar(ev, "então", g.novo_no("dado.somar", {"propriedade": "chegou", "quanto": 1.0}), ">")
	var fc := g.novo_no("ev.fim_cena")
	var mf := g.novo_no("dado.mudar", {"propriedade": "fim"})
	g.ligar(fc, "então", mf, ">")
	g.ligar(fc, "cena", mf, "valor")
	p.regras["ouvir"] = g
	var cv := CowConversa.nova("oi", "Oi")
	p.conversas["oi"] = cv
	var c := CowCena.nova("chegada", "Chegada")
	c["duracao"] = 3.0
	var cam := CowCena.acao("camera", 0.0)
	cam["seguir"] = "Ana"
	cam["zoom"] = 8.0
	cam["dur"] = 1.0
	var an := CowCena.acao("andar", 0.5)
	an["quem"] = "Ana"
	an["destino"] = [5.0, 0.0, 0.0]
	an["velocidade"] = 5.0
	var fa := CowCena.acao("falar", 1.0)
	fa["quem"] = "Ana"
	fa["texto"] = "Cheguei!"
	var le := CowCena.acao("legenda", 1.0)
	le["texto"] = "No dia seguinte..."
	var evt := CowCena.acao("evento", 1.6)
	evt["evento"] = "chegou"
	var tr := CowCena.acao("transicao", 1.8)
	var co := CowCena.acao("conversa", 2.0)
	co["conversa"] = "Oi"
	co["quem"] = "Ana"
	c["acoes"] = [cam, an, fa, le, evt, tr, co]
	CowCena.ordenar(c)
	p.cenas["chegada"] = c
	var s := CowSim.new(p)
	var heroi := s.criar("pessoa", {"posicao": Vector3(0, 0, 5)}, "Herói")
	var ana := s.criar("pessoa", {"posicao": Vector3.ZERO}, "Ana")
	s.camera["seguir"] = heroi
	s.avancar(0.0)
	_ok(s.tocar_cena("Chegada") and s.em_cena(), "tocar a cena pelo nome")
	s.avancar(1.05)
	var pa: Vector3 = ana.props["posicao"]
	_ok(pa.x > 2.0 and pa.x < 3.2, "Ana anda até o destino (x = %.2f no meio do caminho)" % pa.x)
	var cm := s.camera_da_cena()
	_ok(not cm.is_empty() and is_equal_approx(float(cm["zoom"]), 8.0) and (cm["alvo"] as Vector3).distance_to(pa) < 0.01, "a câmera chega no zoom e segue a Ana")
	_ok(not s.legenda.is_empty() and s.baloes.size() == 1, "legenda e balão aparecem")
	s.avancar(0.8)
	_ok(is_equal_approx(float(s.mundo.props["chegou"]), 1.0) and not s.transicao.is_empty(), "o evento da cena chega nas regras; a tela começa a escurecer")
	_ok(_perto(ana.props["posicao"], Vector3(5, 0, 0)), "Ana chegou")
	s.avancar(0.2)
	_ok(not s.conversa.is_empty(), "a conversa começa")
	var parada := s.tempo_cena()
	s.avancar(2.0)
	_ok(is_equal_approx(s.tempo_cena(), parada) and s.em_cena(), "a cena espera a conversa acabar (%.2f)" % s.tempo_cena())
	CowConversa.terminar(s)
	s.avancar(1.2)
	_ok(not s.em_cena() and str(s.mundo.props["fim"]) == "Chegada", "depois da conversa a cena acaba e avisa \"Ao terminar a cena\"")
	# pular: quem ia andar chega direto
	s.mudar(ana, "posicao", Vector3.ZERO)
	s.tocar_cena("chegada")
	s.avancar(0.1)
	s.parar_cena(true)
	_ok(not s.em_cena() and _perto(ana.props["posicao"], Vector3(5, 0, 0)), "pular a cena põe todo mundo no lugar final")
	# prévia sem regras: onde cada um está em cada instante
	var pos := CowCena.posicoes_em(c, 1.0, {"Ana": {"pos": Vector3.ZERO, "giro": 0.0}})
	_ok(_perto(pos["Ana"]["pos"], Vector3(2.5, 0, 0)) and is_equal_approx(float(pos["Ana"]["giro"]), 90.0), "prévia: no meio do caminho, olhando para onde vai (%s)" % pos["Ana"])
	_sem_avisos(s, "cenas")


func _teste_scripts_do_studio() -> void:
	var ruins := []
	for pasta in ["res://estudio", "res://motor", "res://scripts"]:
		for f in DirAccess.get_files_at(pasta):
			if f.ends_with(".gd"):
				var sc: Variant = load(pasta.path_join(f))
				if sc == null or not (sc as GDScript).can_instantiate():
					ruins.append(f)
	_ok(ruins.is_empty(), "todos os scripts compilam: %s" % str(ruins))


## Mentes: necessidades, decisão por pontuação, percepção, memória, relações, grupos, aprendizado.
func _teste_ia() -> void:
	# curvas
	var c := CowMente.consideracao("propriedade")
	c["de"] = 0.0
	c["ate"] = 100.0
	_ok(_perto(CowMente.nota(c, 50.0), 0.5) and _perto(CowMente.nota(c, 150.0), 1.0), "curva sobe reto, presa em 0..1")
	c["curva"] = "sobe devagar"
	_ok(_perto(CowMente.nota(c, 50.0), 0.25), "curva sobe devagar")
	var h := CowMente.consideracao("hora")
	h["de"] = 22.0
	h["ate"] = 6.0
	_ok(CowMente.nota(h, 23.0) == 1.0 and CowMente.nota(h, 3.0) == 1.0 and CowMente.nota(h, 12.0) == 0.0, "\"dentro\" passando da meia-noite")

	var p := CowProjeto.new()
	p.calendario["segundos_por_hora"] = 10.0
	var m := CowMente.nova("bicho", "Bicho")
	var ne := CowMente.necessidade("fome")
	ne["por_hora"] = 20.0
	m["necessidades"] = [ne]
	m["tracos"] = [CowMente.traco("coragem")]
	var em := CowMente.emocao("medo")
	em["volta_por_hora"] = 50.0
	m["emocoes"] = [em]
	m["pensar"] = 0.25
	var comer := CowMente.comportamento("comer")
	var cf := CowMente.consideracao("propriedade")
	cf["prop"] = "fome"
	cf["de"] = 20.0
	cf["ate"] = 80.0
	comer["consideracoes"] = [cf]
	var passear := CowMente.comportamento("passear")
	passear["peso"] = 0.3
	var fugir := CowMente.comportamento("fugir")
	var cm := CowMente.consideracao("propriedade")
	cm["prop"] = "medo"
	cm["de"] = 10.0
	cm["ate"] = 50.0
	fugir["consideracoes"] = [cm]
	m["comportamentos"] = [comer, passear, fugir]
	m["percepcao"]["percebe"] = ["Lobo"]
	p.mentes["bicho"] = m
	p.modelos["bicho"] = CowProjeto.novo_modelo_vazio("bicho", "Bicho")
	p.modelos["bicho"]["mente"] = "Bicho"
	p.modelos["bicho"]["regras"] = ["viu"]
	p.modelos["lobo"] = CowProjeto.novo_modelo_vazio("lobo", "Lobo")
	p.modelos["bicho"]["propriedades"] = [{"nome": "viu", "tipo": "num", "inicial": 0.0}, {"nome": "soube", "tipo": "texto", "inicial": ""}, {"nome": "comeu", "tipo": "num", "inicial": 0.0}]
	var g := CowGrafo.new()
	g.id = "viu"
	g.ligar(g.novo_no("ev.perceber"), "então", g.novo_no("dado.somar", {"propriedade": "viu", "quanto": 1.0}), ">")
	var es := g.novo_no("ev.saber")
	var ms := g.novo_no("dado.mudar", {"propriedade": "soube"})
	g.ligar(es, "então", ms, ">")
	g.ligar(es, "assunto", ms, "valor")
	g.ligar(g.novo_no("ev.entrar_estado", {"estado": "comer"}), "então", g.novo_no("dado.somar", {"propriedade": "comeu", "quanto": 1.0}), ">")
	p.regras["viu"] = g
	_ok(p.mente_de("bicho") == m, "o modelo acha a mente pelo nome")

	var s := CowSim.new(p, 7)
	var b := s.criar("bicho", {"posicao": Vector3.ZERO, "giro": 0.0})
	var b2 := s.criar("bicho", {"posicao": Vector3(30, 0, 0), "coragem": 77.0})
	s.avancar(0.0)
	var cor := float(b.props.get("coragem", -1.0))
	_ok(cor >= 0.0 and cor <= 100.0 and float(b2.props["coragem"]) == 77.0, "traço sorteado no nascimento; o escrito na entidade vale")
	for i in 4:
		s.avancar(0.25)
	_ok(str(b.props.get("estado")) == "passear", "sem fome, passeia (o peso baixo ganha de quem vale 0)")
	for i in 120:  # 30 s = 3 horas: a fome sobe 60
		s.avancar(0.25)
	_ok(float(b.props["fome"]) > 55.0 and float(b.props["fome"]) < 65.0, "a necessidade sobe por hora do jogo")
	_ok(str(b.props.get("estado")) == "comer" and float(b.props["comeu"]) == 1.0, "com fome, decide comer e entra no estado (a regra roda)")
	var notas: Dictionary = b.ia["pts"]
	_ok(float(notas["comer"]) > float(notas["passear"]), "as notas ficam guardadas para ver")

	# emoção volta ao repouso; medo alto ganha de comer
	s.mudar(b, "medo", 90.0)
	s.avancar(0.25)
	s.avancar(0.25)
	_ok(str(b.props["estado"]) == "fugir", "medo alto faz fugir")
	for i in 40:
		s.avancar(0.25)
	_ok(float(b.props["medo"]) < 90.0 - 40.0, "a emoção volta ao repouso com o tempo")

	# aprender: desgostar de comer
	var fome_antes := float(b.props["fome"])
	CowIA.dados(b)["apr"]["comer"] = -1.0
	s.mudar(b, "medo", 0.0)
	for i in 4:
		s.avancar(0.25)
	_ok(str(b.props["estado"]) == "passear" and fome_antes > 50.0, "aprendeu a não comer: passeia mesmo com fome")
	CowIA.dados(b)["apr"].erase("comer")

	# percepção: vê na frente, não vê atrás, ouve perto
	var lobo := s.criar("lobo", {"posicao": Vector3(0, 0, 8)})  # giro 0 olha para +z
	for i in 3:
		s.avancar(0.25)
	_ok(CowIA.percebe(b, lobo) and float(b.props["viu"]) == 1.0, "vê o lobo na frente e dispara \"Ao perceber alguém\"")
	s.mudar(lobo, "posicao", Vector3(0, 0, -8))
	for i in 3:
		s.avancar(0.25)
	_ok(not CowIA.percebe(b, lobo), "atrás, fora do ângulo, não vê")
	s.mudar(lobo, "posicao", Vector3(0, 0, -2))
	for i in 3:
		s.avancar(0.25)
	_ok(CowIA.percebe(b, lobo), "perto ouve, de qualquer lado")
	_ok(CowIA.percebidos(s, b, "Lobo").size() == 1, "quem percebe, só do modelo")

	# memória e boato
	CowIA.lembrar(s, b, "lobo no rio", Vector3(3, 0, 3), 20.0)
	_ok(CowIA.lembranca(s, b, "lobo no rio").get("valor") == Vector3(3, 0, 3), "lembra")
	s.mudar(b2, "posicao", Vector3(4, 0, 0))
	var n := CowIA.contar(s, b, "lobo no rio", 6.0)
	s.avancar(0.0)
	_ok(n == 1 and CowIA.lembranca(s, b2, "lobo no rio").get("valor") == Vector3(3, 0, 3) and str(b2.props["soube"]) == "lobo no rio", "contar passa a lembrança e dispara \"Ao ficar sabendo\"")
	for i in 100:
		s.avancar(0.25)
	_ok(CowIA.lembranca(s, b, "lobo no rio").is_empty(), "a lembrança passa depois do tempo dela")

	# relações
	CowIA.mudar_relacao(b, b2, "amizade", 70.0, true)
	CowIA.mudar_relacao(b, b2, "amizade", 70.0)
	CowIA.mudar_relacao(b, lobo, "amizade", -30.0)
	_ok(CowIA.relacao(b, b2, "amizade") == 100.0 and CowIA.relacao(b2, b, "amizade") == 70.0, "relação mútua, presa em 100")
	_ok(CowIA.preferido(s, b, "amizade") == b2 and CowIA.preferido(s, b, "amizade", false) == lobo, "quem mais e quem menos gosta")

	# grupo e bando
	var s2 := CowSim.new(p, 3)
	var bs: Array = []
	for i in 5:
		var x := s2.criar("lobo", {"posicao": Vector3(i * 4.0, 0, 0), "giro": 0.0})
		CowIA.entrar_grupo(s2, x, "matilha")
		bs.append(x)
	_ok(CowIA.membros(s2, "matilha").size() == 5, "membros do grupo")
	var antes := _espalhamento(bs)
	for k in 60:
		for x: CowEntidade in bs:
			CowIA.bando(s2, x, "matilha", 0.1, 30.0, 1.5, null)
	var depois := _espalhamento(bs)
	_ok(depois < antes * 0.7 and depois > 0.5, "o bando se junta sem encostar (%.1f m → %.1f m)" % [antes, depois])
	s2.destruir(bs[0])
	_ok(CowIA.membros(s2, "matilha").size() == 4, "quem é destruído sai do grupo")

	# longe e parado: não pensa nem tem fome
	p.modelos["bicho"]["longe"] = {"modo": "parado", "metros": 10.0}
	var s3 := CowSim.new(p, 1)
	var jog := s3.criar("lobo", {"posicao": Vector3.ZERO})
	s3.camera["seguir"] = jog
	var lg := s3.criar("bicho", {"posicao": Vector3(50, 0, 0)})
	for i in 40:
		s3.avancar(0.25)
	_ok(float(lg.props["fome"]) == 0.0 and str(lg.props.get("estado", "")) == "", "longe e parado: a mente não roda")
	p.modelos["bicho"].erase("longe")

	# caixinhas pelas regras: ao perceber o lobo, ganha medo dele e lembra onde ele estava
	var p5 := CowProjeto.new()
	var mg := CowMente.nova("guarda", "Guarda")
	mg["percepcao"]["percebe"] = ["lobo"]
	mg["percepcao"]["angulo"] = 360.0
	p5.mentes["guarda"] = mg
	p5.modelos["guarda"] = CowProjeto.novo_modelo_vazio("guarda", "Guarda")
	p5.modelos["guarda"]["mente"] = "guarda"
	p5.modelos["guarda"]["regras"] = ["r"]
	p5.modelos["lobo"] = CowProjeto.novo_modelo_vazio("lobo", "Lobo")
	var gr := CowGrafo.new()
	gr.id = "r"
	var ep := gr.novo_no("ev.perceber")
	var mr := gr.novo_no("ia.mudar_relacao", {"tipo": "medo", "quanto": 25.0})
	var lb := gr.novo_no("ia.lembrar", {"assunto": "lobo visto", "por": 0.0})
	var ps := gr.novo_no("esp.posicao")
	gr.ligar(ep, "então", mr, ">")
	gr.ligar(ep, "quem", mr, "com")
	gr.ligar(mr, "então", lb, ">")
	gr.ligar(ep, "quem", ps, "entidade")
	gr.ligar(ps, "ponto", lb, "valor")
	p5.regras["r"] = gr
	var s5 := CowSim.new(p5, 1)
	var gd := s5.criar("guarda", {"posicao": Vector3.ZERO})
	var lw := s5.criar("lobo", {"posicao": Vector3(5, 0, 1)})
	for i in 4:
		s5.avancar(0.25)
	_ok(CowIA.relacao(gd, lw, "medo") == 25.0, "regra: ao perceber, \"Mudar relação\" com quem chegou")
	_ok(CowIA.lembranca(s5, gd, "lobo visto").get("valor") == Vector3(5, 0, 1), "regra: \"Lembrar\" onde ele estava")
	_ok(CowOps.lista()["ia.fugir"]["cat"] == "IA" and CowOps.CATEGORIAS.has("IA"), "categoria IA nas caixinhas")

	# paredes tapam a visão; o índice dos sólidos acompanha mudar "solido" e a posição
	var p6 := CowProjeto.new()
	var mo := CowMente.nova("olho", "Olho")
	mo["percepcao"] = {"ver": 15.0, "angulo": 360.0, "ouvir": 0.0, "paredes": true, "percebe": ["alvo"]}
	p6.mentes["olho"] = mo
	p6.modelos["olho"] = CowProjeto.novo_modelo_vazio("olho", "Olho")
	p6.modelos["olho"]["mente"] = "olho"
	p6.modelos["alvo"] = CowProjeto.novo_modelo_vazio("alvo", "Alvo")
	p6.modelos["muro"] = CowProjeto.novo_modelo_vazio("muro", "Muro")
	var s6 := CowSim.new(p6, 1)
	var ol := s6.criar("olho", {"posicao": Vector3.ZERO})
	var al := s6.criar("alvo", {"posicao": Vector3(0, 0, 10)})
	var mu := s6.criar("muro", {"posicao": Vector3(0, 0, 5), "solido": true, "raio_solido": 1.0, "altura": 3.0})
	for i in 3:
		s6.avancar(0.25)
	_ok(s6._solidos.has(mu.id) and not s6.livre(null, Vector3(0, 0, 5)), "o muro entra no índice dos sólidos e bloqueia a passagem")
	_ok(not CowIA.percebe(ol, al), "a parede tapa a visão")
	s6.mudar(mu, "solido", false)
	for i in 3:
		s6.avancar(0.25)
	_ok(not s6._solidos.has(mu.id) and CowIA.percebe(ol, al), "sem \"solido\", sai do índice e não tapa mais")
	s6.mudar(mu, "solido", true)
	s6.mudar(mu, "posicao", Vector3(40, 0, 5))
	for i in 3:
		s6.avancar(0.25)
	_ok(s6._solidos.has(mu.id) and s6.perto_solidos(Vector3(40, 0, 5), 2.0).has(mu) and CowIA.percebe(ol, al), "o muro mudou de lugar: o índice acompanha e a visão abre")
	s6.destruir(mu)
	_ok(s6._solidos.is_empty() and s6._esp_solidos.is_empty(), "destruído, sai do índice dos sólidos")

	# biblioteca: o modelo leva a mente; a cena leva a conversa e a animação de andar
	var pac := CowBiblioteca.pacote(p5, [["modelo", "guarda"]])
	_ok((pac["recursos"].get("mente", {}) as Dictionary).has("guarda"), "biblioteca: o modelo leva a mente dele")
	p5.conversas["oi"] = CowConversa.nova("oi", "Oi")
	p5.animacoes["passo"] = CowAnimacao.nova("passo", "Passo")
	var cn := CowCena.nova("c", "C")
	var a1 := CowCena.acao("conversa", 0.0)
	a1["conversa"] = "Oi"
	var a2 := CowCena.acao("andar", 0.0)
	a2["animacao"] = "Passo"
	cn["acoes"] = [a1, a2]
	p5.cenas["c"] = cn
	var pc2 := CowBiblioteca.pacote(p5, [["cena", "c"]])
	_ok((pc2["recursos"].get("conversa", {}) as Dictionary).has("oi") and (pc2["recursos"].get("animacao", {}) as Dictionary).has("passo"), "biblioteca: a cena leva a conversa e a animação")


func _espalhamento(l: Array) -> float:
	var c := Vector3.ZERO
	for x: CowEntidade in l:
		c += x.props["posicao"]
	c /= l.size()
	var r := 0.0
	for x: CowEntidade in l:
		r += (x.props["posicao"] as Vector3).distance_to(c)
	return r / l.size()


## Ações com nome, analógico e mouse; corpos: pulo, impulso com massa, força contínua, quicar, corda, encostar.
func _teste_controles_e_fisica() -> void:
	var p := CowProjeto.new()
	var pular := CowControles.acao("pular")
	pular["entradas"] = ["ESPAÇO", "CONTROLE A"]
	p.controles["acoes"] = [pular]
	p.controles["andar"]["cima"] = ["I"]
	p.modelos["bola"] = CowProjeto.novo_modelo_vazio("bola", "Bola")
	p.modelos["bola"]["propriedades"] = [{"nome": "gravidade", "tipo": "num", "inicial": 20.0}, {"nome": "pulos", "tipo": "num", "inicial": 0.0},
		{"nome": "bateu", "tipo": "num", "inicial": 0.0}, {"nome": "encostou", "tipo": "num", "inicial": 0.0}]
	p.modelos["bola"]["regras"] = ["r"]
	var g := CowGrafo.new()
	g.id = "r"
	var et := g.novo_no("ev.tecla", {"tecla": "pular"})
	var fp := g.novo_no("fis.pular", {"altura": 2.0})
	g.ligar(et, "então", fp, ">")
	g.ligar(fp, "pulou", g.novo_no("dado.somar", {"propriedade": "pulos", "quanto": 1.0}), ">")
	g.ligar(g.novo_no("ev.bater"), "então", g.novo_no("dado.somar", {"propriedade": "bateu", "quanto": 1.0}), ">")
	g.ligar(g.novo_no("ev.encostar"), "então", g.novo_no("dado.somar", {"propriedade": "encostou", "quanto": 1.0}), ">")
	p.regras["r"] = g
	var s := CowSim.new(p, 1)
	var b := s.criar("bola", {"posicao": Vector3.ZERO})
	s.avancar(0.0)
	_ok(CowControles.mapa(p.controles)["ESPAÇO"] == ["PULAR"], "mapa: a tecla aciona a ação")
	s.definir_teclas({"CONTROLE A": true})
	_ok(s.teclas.has("PULAR") and s.teclas.has("CONTROLE A"), "segurando o botão, a ação fica apertada")
	s.tecla("ESPAÇO")
	_ok(float(b.props["pulos"]) == 1.0, "a tecla dispara \"Ao apertar tecla\" pelo nome da ação")
	var maior := 0.0
	for i in 120:
		s.avancar(1.0 / 60.0)
		maior = maxf(maior, (b.props["posicao"] as Vector3).y)
	_ok(absf(maior - 2.0) < 0.15 and (b.props["posicao"] as Vector3).y == 0.0, "pula 2 m e volta ao chão (subiu %.2f)" % maior)
	s.tecla("ESPAÇO")
	s.avancar(1.0 / 60.0)
	s.tecla("ESPAÇO")
	_ok(float(b.props["pulos"]) == 2.0, "no ar não pula de novo")
	for i in 120:
		s.avancar(1.0 / 60.0)

	# direção: tecla trocada e analógico
	var gd := CowGrafo.new()
	var nd := gd.novo_no("jog.direcao")
	var q := CowQuadro.new(gd, b)
	s.definir_teclas({"I": true})
	var dd: Variant = s._calcular(q, nd, s.meta(gd, nd)).get("direção")
	_ok(dd is Vector3 and (dd as Vector3).length() > 0.9 and not s.teclas.has("W"), "a tecla de andar trocada (I) anda")
	s.definir_teclas({})
	s.eixos["andar"] = Vector2(0.5, 0)
	var q2 := CowQuadro.new(gd, b)
	_ok(_perto(s._calcular(q2, nd, s.meta(gd, nd)).get("força"), 0.5), "o analógico meio inclinado dá força 0,5")
	s.eixos["andar"] = Vector2.ZERO
	# mira pelo mouse
	s.camera["seguir"] = b
	s.mouse["mundo"] = Vector3(3, 0, 0)
	var nm := gd.novo_no("jog.mira")
	var q3 := CowQuadro.new(gd, b)
	_ok((s._calcular(q3, nm, s.meta(gd, nm)).get("direção") as Vector3).distance_to(Vector3(1, 0, 0)) < 0.01, "sem analógico, mira do personagem até o mouse")

	# impulso com massa, força contínua, quicar
	var leve := s.criar("bola", {"posicao": Vector3(0, 0, 20), "gravidade": 0.0, "atrito": 2.0})
	var pesada := s.criar("bola", {"posicao": Vector3(0, 0, 30), "gravidade": 0.0, "atrito": 2.0, "massa": 2.0})
	var gi := CowGrafo.new()
	for x: CowEntidade in [leve, pesada]:
		var ni := gi.novo_no("fis.impulso", {"direção": Vector3(1, 0, 0), "força": 6.0})
		s._correr(CowQuadro.new(gi, x), ni)
	for i in 240:
		s.avancar(1.0 / 60.0)
	var xl := (leve.props["posicao"] as Vector3).x
	var xp := (pesada.props["posicao"] as Vector3).x
	_ok(xl > 2.0 and absf(xp - xl * 0.5) < 0.2, "massa 2 anda a metade (%.2f e %.2f)" % [xl, xp])
	var vento := s.criar("bola", {"posicao": Vector3(0, 0, 40), "gravidade": 0.0, "atrito": 0.0})
	var gf := CowGrafo.new()
	var nf := gf.novo_no("fis.forca", {"força": Vector3(5, 0, 0)})
	for i in 60:
		s._correr(CowQuadro.new(gf, vento), nf)
		s.avancar(1.0 / 60.0)
	var vv: Vector3 = vento.props.get("velocidade", Vector3.ZERO)
	_ok(absf(vv.x - 5.0) < 0.3, "força contínua de 5 por 1 s dá 5 m/s (%.2f)" % vv.x)
	var quica := s.criar("bola", {"posicao": Vector3(0, 5, 50), "quica": 0.6, "velocidade": Vector3(0, -0.1, 0)})
	var subiu := false
	var tocou := false
	for i in 180:
		s.avancar(1.0 / 60.0)
		var y := (quica.props["posicao"] as Vector3).y
		if y <= 0.0:
			tocou = true
		elif tocou and y > 1.0:
			subiu = true
	_ok(subiu and float(quica.props["bateu"]) >= 1.0, "quica no chão e dispara \"Ao bater\" na queda forte")

	# corda e encostar
	var preso := s.criar("bola", {"posicao": Vector3(0, 0, 60), "gravidade": 0.0, "atrito": 0.5})
	var gc := CowGrafo.new()
	var nc := gc.novo_no("fis.corda", {"presa a": Vector3(0, 0, 60), "comprimento": 2.0})
	s.mudar(preso, "velocidade", Vector3(10, 0, 0))
	var longe := 0.0
	for i in 120:
		s.avancar(1.0 / 60.0)
		s._correr(CowQuadro.new(gc, preso), nc)
		longe = maxf(longe, (preso.props["posicao"] as Vector3).distance_to(Vector3(0, 0, 60)))
	_ok(longe <= 2.0 + 0.2, "a corda segura em 2 m (chegou a %.2f)" % longe)
	var alvo := s.criar("bola", {"posicao": Vector3(4, 0, 70)})
	var bola2 := s.criar("bola", {"posicao": Vector3(0, 0, 70), "gravidade": 0.0, "atrito": 0.0, "velocidade": Vector3(6, 0, 0)})
	for i in 60:
		s.avancar(1.0 / 60.0)
	_ok(float(bola2.props["encostou"]) == 1.0 and float(alvo.props["encostou"]) == 1.0, "\"Ao encostar\" vale para as duas, uma vez por encontro")
	var gg := CowGrafo.new()
	var ng := gg.novo_no("jog.girar_camera", {"modo": "somar", "graus": 90.0})
	s.camera["giro"] = 300.0
	s._correr(CowQuadro.new(gg, b), ng)
	_ok(_perto(float(s.camera["giro"]), 30.0), "girar a câmera dá a volta (300 + 90 = 30)")


## Salvar e carregar: o jogo volta igual (referências, memórias, grupos, sorte, eventos com atraso),
## dispara "Ao carregar o jogo"; lista e apaga saves; configurações; histórico e contagens.
func _teste_saves() -> void:
	var p := CowProjeto.new()
	p.nome = "Teste de saves do Cow"
	p.modelos["pessoa"] = CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	p.modelos["pessoa"]["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 10.0}, {"nome": "amigo", "tipo": "qualquer", "inicial": null}]
	p.modelos["muro"] = CowProjeto.novo_modelo_vazio("muro", "Muro")
	p.modelos["temp"] = CowProjeto.novo_modelo_vazio("temp", "Temp")
	p.modelos[CowProjeto.MUNDO]["propriedades"] = [{"nome": "ouro", "tipo": "num", "inicial": 0.0}, {"nome": "carregou", "tipo": "num", "inicial": 0.0}, {"nome": "chegadas", "tipo": "num", "inicial": 0.0}]
	p.modelos[CowProjeto.MUNDO]["regras"] = ["m"]
	var g := CowGrafo.new()
	g.id = "m"
	g.ligar(g.novo_no("ev.carregar"), "então", g.novo_no("dado.somar", {"propriedade": "carregou", "quanto": 1.0}), ">")
	g.ligar(g.novo_no("ev.receber", {"evento": "chegou"}), "então", g.novo_no("dado.somar", {"propriedade": "chegadas", "quanto": 1.0}), ">")
	p.regras["m"] = g
	for x in CowSalvar.lista(p):
		CowSalvar.apagar(p, x["espaco"])
	var s := CowSim.new(p, 5)
	s.iniciar("")
	var ana := s.criar("pessoa", {"posicao": Vector3(1, 0, 2), "vida": 7.0}, "Ana")
	var bia := s.criar("pessoa", {"posicao": Vector3(4, 0, 2)}, "Bia")
	s.mudar(ana, "amigo", bia)
	var muro := s.criar("muro", {"posicao": Vector3(0, 0, 10), "solido": true, "raio_solido": 1.0})
	CowIA.lembrar(s, ana, "lobo", Vector3(9, 0, 9))
	CowIA.lembrar(s, ana, "pão", 3.0, 500.0)
	CowIA.mudar_relacao(ana, bia, "amizade", 30.0)
	CowIA.entrar_grupo(s, ana, "vila")
	CowIA.entrar_grupo(s, bia, "vila")
	s.mudar(s.mundo, "ouro", 50.0)
	s.telas_abertas["hud"] = true
	s.camera["seguir"] = ana
	s.contagens["colheitas"] = 3.0
	s.emitir("chegou", null, {}, null, 5.0)
	s.avancar(1.0)
	var ga := CowGrafo.new()
	var na := ga.novo_no("dado.anotar", {"texto": "A ponte caiu"})
	s._correr(CowQuadro.new(ga, s.mundo), na)
	var t_salvo := s.tempo
	var sorte := s.rng.state
	var gs := CowGrafo.new()
	var ns := gs.novo_no("dado.salvar_jogo", {"espaço": "1", "descrição": "Vila"})
	s._correr(CowQuadro.new(gs, s.mundo), ns)
	_ok(CowSalvar.existe(p, "1") and CowSalvar.lista(p).size() == 1 and CowSalvar.lista(p)[0]["descricao"] == "Vila", "salvou no espaço 1, com a descrição na lista")
	# o jogo continua e muda tudo
	s.destruir(bia)
	s.mudar(ana, "vida", 0.0)
	s.mudar(s.mundo, "ouro", 999.0)
	s.criar("temp", {"posicao": Vector3.ZERO})
	s.contagens["colheitas"] = 50.0
	s.rng.randf()
	var gl := CowGrafo.new()
	var nl := gl.novo_no("dado.carregar_jogo", {"espaço": "1"})
	s._correr(CowQuadro.new(gl, s.mundo), nl)
	_ok(s.pedido_carregar == "1", "carregar pede para o começo do próximo quadro")
	s.avancar(0.0)
	var a2 := s.achar_nome("Ana")
	var b2 := s.achar_nome("Bia")
	_ok(a2 != null and b2 != null and a2.id == ana.id and b2.id == bia.id and s.todas("temp").is_empty(), "voltaram as entidades do save, com os mesmos números; a criada depois sumiu")
	_ok(float(a2.props["vida"]) == 7.0 and a2.props["amigo"] == b2 and a2.props["posicao"] == Vector3(1, 0, 2), "propriedades voltam, e a referência aponta para a entidade nova")
	_ok(float(s.mundo.props["ouro"]) == 50.0 and float(s.mundo.props["carregou"]) == 1.0, "o Mundo volta e \"Ao carregar o jogo\" roda")
	_ok(_perto(s.tempo, t_salvo) and s.rng.state == sorte and float(s.contagens["colheitas"]) == 3.0, "o tempo, a sorte e as contagens voltam")
	_ok(CowIA.lembranca(s, a2, "lobo").get("valor") == Vector3(9, 0, 9) and is_inf(float(CowIA.lembranca(s, a2, "lobo")["ate"])) and CowIA.lembranca(s, a2, "pão").get("valor") == 3.0, "as memórias voltam (a de \"para sempre\" também)")
	_ok(CowIA.relacao(a2, b2, "amizade") == 30.0 and CowIA.membros(s, "vila").size() == 2, "relações e grupos voltam")
	_ok(s.telas_abertas.has("hud") and s.camera["seguir"] == a2, "as telas abertas e a câmera voltam")
	_ok(not s.livre(null, Vector3(0, 0, 10)) and s.perto(Vector3(1, 0, 2), 0.5).has(a2), "os índices de espaço e de sólidos são refeitos")
	var gh := CowGrafo.new()
	var nh := gh.novo_no("dado.historico", {"quantos": 5.0})
	var hist: Dictionary = s._calcular(CowQuadro.new(gh, s.mundo), nh, s.meta(gh, nh))
	_ok((hist["frases"] as Array).size() == 1 and str(hist["frases"][0]).ends_with("A ponte caiu"), "o histórico volta e vira frases")
	for i in 5:
		s.avancar(1.0)
	_ok(float(s.mundo.props["chegadas"]) == 1.0, "o evento com atraso guardado no save acontece depois de carregar")
	# modelo que não existe mais
	p.modelos.erase("muro")
	var s2 := CowSim.new(p, 1)
	s2.iniciar("")
	_ok(CowSalvar.carregar(s2, "1") and s2.todas("pessoa").size() == 2 and not s2.avisos.is_empty(), "modelo apagado do projeto: o save carrega sem ele e avisa")
	_ok(not CowSalvar.carregar(s2, "nao existe"), "espaço sem save não carrega")
	# configurações valem entre jogos
	CowSalvar.gravar_configuracao(p, "volume", 0.3)
	var s3 := CowSim.new(p, 1)
	var gc := CowGrafo.new()
	var nc := gc.novo_no("dado.configuracao", {"nome": "volume", "padrão": 1.0})
	_ok(_perto(s3._calcular(CowQuadro.new(gc, s3.mundo), nc, s3.meta(gc, nc)).get("valor"), 0.3), "a configuração gravada vale num jogo novo")
	CowSalvar.apagar(p, "1")
	_ok(not CowSalvar.existe(p, "1") and CowSalvar.lista(p).is_empty(), "apagar o save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CowSalvar.pasta(p).path_join("configuracoes.json")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CowSalvar.pasta(p)))


## Bancos de dados: colar de planilha, achar valor e linha, filtrar, sortear com peso, renomear coluna.
func _teste_bancos() -> void:
	var p := CowProjeto.new()
	var b := CowBanco.novo("itens", "Itens")
	var n := CowBanco.colar(b, "nome\tpreço\traro\tchance\nespada\t50\tnão\t1\nescudo\t35,5\tnão\t3\ncoroa\t900\tsim\t0")
	b["colunas"][2]["tipo"] = "sim_nao"
	p.bancos["itens"] = b
	_ok(n == 3 and CowBanco.tipo(b, "preço") == "num" and CowBanco.tipo(b, "nome") == "texto", "colar de planilha: 3 linhas, coluna de números vira número")
	var s := CowSim.new(p, 9)
	var g := CowGrafo.new()
	var nv := g.novo_no("banco.valor", {"banco": "itens", "linha": "Escudo", "coluna": "preço"})
	var q := CowQuadro.new(g, s.mundo)
	_ok(_perto(s._calcular(q, nv, s.meta(g, nv)).get("valor"), 35.5), "valor do banco: escudo custa 35,5 (vírgula vira ponto)")
	var nl := g.novo_no("banco.linha", {"banco": "Itens", "coluna": "raro", "valor": true})
	_ok(s._calcular(q, nl, s.meta(g, nl)).get("linha", {}).get("nome") == "coroa", "linha do banco pela coluna sim/não")
	var nf := g.novo_no("banco.linhas", {"banco": "itens", "coluna": "preço", "comparação": "<", "valor": 100.0})
	var ls: Array = s._calcular(q, nf, s.meta(g, nf)).get("lista", [])
	_ok(ls.size() == 2, "linhas do banco com filtro (preço < 100)")
	var ns := g.novo_no("banco.sortear", {"banco": "itens", "peso": "chance"})
	var conta := {}
	for i in 400:
		var l: Dictionary = s._calcular(CowQuadro.new(g, s.mundo), ns, s.meta(g, ns)).get("linha", {})
		conta[l.get("nome", "")] = int(conta.get(l.get("nome", ""), 0)) + 1
	_ok(not conta.has("coroa") and int(conta.get("escudo", 0)) > int(conta.get("espada", 0)) * 2, "sortear com peso: chance 0 nunca sai, chance 3 sai mais (%s)" % conta)
	CowBanco.renomear_coluna(b, "preço", "valor")
	_ok(float(CowBanco.achar_linha(b, "", "espada").get("valor", 0.0)) == 50.0, "renomear coluna leva os valores junto")
	var pac := CowBiblioteca.pacote(p, [["banco", "itens"]])
	_ok((pac["recursos"].get("banco", {}) as Dictionary).has("itens"), "a biblioteca leva bancos de dados")


## Missões: em ordem, contagem desde o começo, conversa, perto, opcional, próxima missão, falha por
## entidade sumida, tempo limite, eventos, textos das telas, conversa que começa missão, save.
func _teste_missoes() -> void:
	var p := CowProjeto.new()
	p.modelos["pessoa"] = CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	p.modelos[CowProjeto.MUNDO]["propriedades"] = [{"nome": "concluidas", "tipo": "num", "inicial": 0.0}, {"nome": "objs", "tipo": "num", "inicial": 0.0}]
	p.modelos[CowProjeto.MUNDO]["regras"] = ["m"]
	var g := CowGrafo.new()
	g.id = "m"
	g.ligar(g.novo_no("ev.missao", {"quando": "é concluída"}), "então", g.novo_no("dado.somar", {"propriedade": "concluidas", "quanto": 1.0}), ">")
	g.ligar(g.novo_no("ev.missao", {"quando": "cumpre um objetivo", "missão": "Lobos"}), "então", g.novo_no("dado.somar", {"propriedade": "objs", "quanto": 1.0}), ">")
	p.regras["m"] = g
	var cv := CowConversa.nova("ana", "Ana")
	var r1 := CowConversa.resposta("Aceito ajudar")
	r1["missao"] = {"acao": "comecar", "nome": "Lobos"}
	r1["se_missao"] = {"nome": "Lobos", "estado": "nenhum"}
	cv["falas"]["f1"]["respostas"] = [r1]
	p.conversas["ana"] = cv
	var m := CowMissao.nova("lobos", "Lobos")
	var o1 := CowMissao.objetivo("conversa")
	o1["texto"] = "Falar com a Ana"
	o1["nome"] = "Ana"
	var o2 := CowMissao.objetivo("contagem")
	o2["texto"] = "Derrotar lobos"
	o2["nome"] = "lobos"
	o2["quantos"] = 3.0
	var o3 := CowMissao.objetivo("perto")
	o3["texto"] = "Voltar ao poço"
	o3["nome"] = "Poço"
	o3["raio"] = 2.0
	var o4 := CowMissao.objetivo("evento")
	o4["texto"] = "Colher uma flor"
	o4["nome"] = "flor"
	o4["opcional"] = true
	m["objetivos"] = [o1, o2, o3, o4]
	m["proxima"] = "Volta"
	p.missoes["lobos"] = m
	var mv := CowMissao.nova("volta", "Volta")
	var ov := CowMissao.objetivo("manual")
	ov["texto"] = "Contar ao rei"
	mv["objetivos"] = [ov]
	p.missoes["volta"] = mv
	var me := CowMissao.nova("escolta", "Escolta")
	var oe := CowMissao.objetivo("manual")
	oe["texto"] = "Chegar"
	me["objetivos"] = [oe]
	var fe := CowMissao.objetivo("propriedade")
	fe["de"] = "Bia"
	fe["propriedade"] = "vida"
	fe["comparacao"] = "≤"
	fe["valor"] = 0.0
	me["falha"] = [fe]
	p.missoes["escolta"] = me
	var mc := CowMissao.nova("corrida", "Corrida")
	mc["objetivos"] = [oe.duplicate()]
	mc["tempo_limite"] = 5.0
	mc["avisar"] = false
	p.missoes["corrida"] = mc
	var s := CowSim.new(p, 1)
	s.iniciar("")
	var heroi := s.criar("pessoa", {"posicao": Vector3.ZERO}, "Herói")
	var ana := s.criar("pessoa", {"posicao": Vector3(2, 0, 0)}, "Ana")
	s.criar("pessoa", {"posicao": Vector3(20, 0, 0)}, "Poço")
	var bia := s.criar("pessoa", {"posicao": Vector3(5, 0, 5), "vida": 10.0}, "Bia")
	s.camera["seguir"] = heroi
	s.avancar(0.0)
	# a conversa começa a missão (a resposta só aparece com a missão em "nenhum")
	CowConversa.comecar(s, cv, ana, heroi)
	_ok(CowConversa.respostas(s).size() == 1, "a resposta com \"se a missão não começou\" aparece")
	CowConversa.escolher(s, 0)
	_ok(CowMissao.estado(s, m) == "ativa" and s.avisos_tela.any(func(a: Dictionary) -> bool: return str(a["texto"]) == "Nova missão: Lobos"), "a resposta começa a missão e avisa")
	s.contagens["lobos"] = 2.0  # contados antes contam? não: só desde o começo
	for i in 4:
		s.avancar(0.25)
	_ok(s.missoes["lobos"]["feitos"].has("0") and not s.missoes["lobos"]["feitos"].has("1"), "a conversa que terminou cumpre o primeiro objetivo")
	var gc := CowGrafo.new()
	var nc := gc.novo_no("dado.contar", {"nome": "lobos", "quanto": 3.0})
	s._correr(CowQuadro.new(gc, s.mundo), nc)
	for i in 4:
		s.avancar(0.25)
	_ok(s.missoes["lobos"]["feitos"].has("1"), "a contagem subiu 3 desde o começo da missão")
	var fr := CowMissao.frases(s, m)
	_ok(fr.size() == 3 and fr[0] == "✓ Falar com a Ana" and fr[2] == "Voltar ao poço", "frases em ordem, até o objetivo de agora (%s)" % [fr])
	_ok(CowTela.preencher("{missão}: {objetivo}", null, s) == "Lobos: Voltar ao poço", "{missão} e {objetivo} nas telas")
	s.mudar(heroi, "posicao", Vector3(19, 0, 0))
	for i in 4:
		s.avancar(0.25)
	_ok(CowMissao.estado(s, m) == "concluída" and float(s.mundo.props["concluidas"]) == 1.0 and float(s.mundo.props["objs"]) == 3.0, "perto do poço: concluída (o opcional não segura) e os eventos rodam")
	_ok(CowMissao.estado(s, mv) == "ativa" and CowTela.preencher("{missão}", null, s) == "Volta", "a próxima missão começa sozinha")
	var gm := CowGrafo.new()
	var nm := gm.novo_no("mis.cumprir", {"missão": "volta", "objetivo": 1.0})
	s._correr(CowQuadro.new(gm, s.mundo), nm)
	_ok(CowMissao.estado(s, mv) == "concluída", "\"Cumprir objetivo\" pelo número")
	# falha: a Bia morreu
	CowMissao.comecar(s, me)
	s.destruir(bia)
	for i in 4:
		s.avancar(0.25)
	_ok(CowMissao.estado(s, me) == "falhou", "falha quando a entidade da condição some")
	CowMissao.comecar(s, mc)
	var foto := CowSalvar.foto(s)
	for i in 28:
		s.avancar(0.25)
	_ok(CowMissao.estado(s, mc) == "falhou", "tempo limite: falhou")
	var s2 := CowSim.new(p, 1)
	s2.iniciar("")
	CowSalvar.aplicar(s2, JSON.parse_string(JSON.stringify(foto)))
	_ok(CowMissao.estado(s2, m) == "concluída" and CowMissao.estado(s2, mc) == "ativa" and CowMissao.estado(s2, me) == "falhou", "o save guarda as missões")
	CowConversa.comecar(s, cv, ana, heroi)
	_ok(CowConversa.respostas(s).is_empty(), "com a missão já feita, a resposta some")
	var pac := CowBiblioteca.pacote(p, [["conversa", "ana"]])
	_ok((pac["recursos"].get("missao", {}) as Dictionary).has("lobos") and (pac["recursos"]["missao"] as Dictionary).has("volta"), "biblioteca: a conversa leva a missão, e a missão leva a próxima")


## A caixa da conversa feita com uma tela: qual tela, {falante} e {fala}, quem fala, e continuar
## durante a digitação só mostra o texto inteiro.
func _teste_caixa_conversa() -> void:
	var p := CowProjeto.new()
	p.modelos["pessoa"] = CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	p.modelos["pessoa"]["propriedades"] = [{"nome": "humor", "tipo": "num", "inicial": 3.0}]
	var tl := CowTela.nova("caixa", "Caixa de conversa")
	p.telas["caixa"] = tl
	var tl2 := CowTela.nova("rei", "Caixa do rei")
	p.telas["rei"] = tl2
	var cv := CowConversa.nova("oi", "Oi")
	cv["falas"]["f1"]["texto"] = "Bom dia!"
	cv["falas"]["f1"]["depois"] = "f2"
	cv["falas"]["f2"] = CowConversa.fala("f2", "npc", "Tchau.")
	p.conversas["oi"] = cv
	var cr := CowConversa.nova("rei", "Rei")
	cr["tela"] = "Caixa do rei"
	p.conversas["rei"] = cr
	p.conversa_tela = "caixa"
	var s := CowSim.new(p, 1)
	var j := s.criar("pessoa", {}, "Herói")
	var ana := s.criar("pessoa", {"humor": 7.0}, "Ana")
	_ok(CowConversa.ids_telas(p).has("caixa") and CowConversa.ids_telas(p).has("rei"), "as telas de conversa são conhecidas (não abrem como telas comuns)")
	CowConversa.comecar(s, cv, ana, j)
	_ok(CowConversa.tela(s).get("id") == "caixa", "a conversa usa a caixa de todas")
	_ok(CowTela.preencher("{falante}: {fala}", null, s) == "Ana: Bom dia!", "{falante} e {fala}")
	var el := {"liga": {"quem": "falante"}}
	_ok(CowTela.quem(el, s) == ana, "\"Quem está falando\" liga em quem fala")
	s.conversa["digitando"] = true
	CowConversa.escolher(s, 0)
	_ok(str(s.conversa.get("fala")) == "f1" and bool(s.conversa.get("pular_digitar", false)), "continuar enquanto digita só mostra o texto inteiro")
	s.conversa["digitando"] = false
	CowConversa.escolher(s, 0)
	_ok(str(s.conversa.get("fala")) == "f2", "depois continua de verdade")
	CowConversa.terminar(s)
	CowConversa.comecar(s, cr, ana, j)
	_ok(CowConversa.tela(s).get("id") == "rei", "uma conversa pode ter a caixa dela")


## Editor de cubinhos: formas, girar, espelhar, dobrar, torcer, afinar, curvar, irregular, cortar,
## juntar, variações, simetria em volta, e tudo desfaz.
func _teste_pecas_formas() -> void:
	var m := Modelo.new()
	var v := Modelo.valor(1, 5)
	var n := m.forma("caixa", Vector3i(0, 0, 0), Vector3i(4, 3, 2), v)
	_ok(n == 24 and m.cubos.size() == 24, "caixa 4x3x2 = 24 cubinhos")
	m.desfazer()
	_ok(m.cubos.is_empty(), "a forma desfaz de uma vez")
	var nb := m.forma("bola", Vector3i(0, 0, 0), Vector3i(10, 10, 10), v)
	_ok(absf(nb - 4.0 / 3.0 * PI * 125.0) / (4.0 / 3.0 * PI * 125.0) < 0.15, "bola de 10: perto do volume da esfera (%d)" % nb)
	m.desfazer()
	var noca := m.forma("bola", Vector3i(0, 0, 0), Vector3i(10, 10, 10), v, true)
	_ok(noca < nb * 0.7 and noca > 0, "bola oca: só a casca (%d de %d)" % [noca, nb])
	m.desfazer()
	var nc := m.forma("cone", Vector3i(0, 0, 0), Vector3i(9, 9, 9), v)
	var cx: Array = Modelo._caixa_de(m.cubos.keys())
	var em_baixo := m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 0).size()
	var em_cima := m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == cx[1].y).size()
	_ok(nc > 0 and em_baixo > em_cima * 4, "cone: largo embaixo, fino em cima (%d e %d)" % [em_baixo, em_cima])
	m.desfazer()
	# girar e espelhar
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(6, 2, 2), v)
	m.girar("y")
	var c2: Array = Modelo._caixa_de(m.cubos.keys())
	_ok(m.cubos.size() == 24 and (c2[1] - c2[0]) == Vector3i(1, 1, 5), "girar em pé: 6 de largura viram 6 de fundo")
	m.girar("z")
	var c3: Array = Modelo._caixa_de(m.cubos.keys())
	_ok(m.cubos.size() == 24 and c3[0].y == 0 and (c3[1] - c3[0]).y == 1 and (c3[1] - c3[0]).x == 1, "deitar de lado mantém a base no chão")
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(2, 2, 2), v)
	m.por(Vector3i(1, 2, 0), Modelo.valor(1, 9))
	m.espelhar("y")
	_ok(m.cubos.get(Vector3i(1, 0, 0), -1) == Modelo.valor(1, 9), "de cabeça para baixo: o de cima vai para baixo")
	# dobrar e metade, só a tinta
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(2, 2, 2), v)
	m.escalar(true)
	_ok(m.cubos.size() == 64 and Modelo._caixa_de(m.cubos.keys())[0].y == 0, "dobrar: 8 cubinhos viram 64, no mesmo chão")
	m.escalar(false)
	_ok(m.cubos.size() == 8, "metade volta para 8")
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(2, 4, 2), v)
	m.forma("caixa", Vector3i(0, 4, 0), Vector3i(2, 2, 2), Modelo.valor(1, 9))
	m.mover(Vector3i(5, 0, 0), 9)
	_ok(m.cubos.has(Vector3i(5, 4, 0)) and m.cubos.has(Vector3i(0, 0, 0)) and not m.cubos.has(Vector3i(0, 4, 0)), "mover só a tinta escolhida")
	# deformar
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(6, 12, 2), v)
	var antes := m.cubos.size()
	m.torcer(90.0)
	var topo: Array = m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 11)
	var ct: Array = Modelo._caixa_de(topo)
	_ok(absf(m.cubos.size() - antes) < antes * 0.25 and (ct[1] - ct[0]).z > (ct[1] - ct[0]).x, "torcer 90°: em cima a tábua ficou virada")
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(10, 10, 10), v)
	m.afinar(0.2)
	var topo2: Array = m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 9)
	_ok(topo2.size() < 16 and m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 0).size() == 100, "afinar: embaixo igual, em cima fino (%d)" % topo2.size())
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(2, 10, 2), v)
	m.curvar(6.0)
	var t3: Array = Modelo._caixa_de(m.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 9))
	_ok(t3[0].x >= 4 and m.cubos.has(Vector3i(0, 0, 0)), "curvar: em cima foi para o lado, a base ficou")
	m.cubos.clear()
	m.forma("bola", Vector3i(0, 0, 0), Vector3i(12, 12, 12), v)
	var ab := m.cubos.duplicate()
	m.irregular(0.6, 3)
	_ok(m.cubos != ab, "irregular mexe na casca")
	# cortar e juntar
	m.cubos.clear()
	m.forma("caixa", Vector3i(0, 0, 0), Vector3i(2, 6, 2), v)
	var tir := m.cortar("y", 4, "acima")
	_ok(tir.size() == 8 and m.cubos.size() == 16, "cortar acima da altura 4")
	var o := Modelo.new()
	o.vox = m.vox * 2.0
	o.por(Vector3i(0, 0, 0), v)
	m.juntar(o, Vector3i(10, 0, 0))
	_ok(m.cubos.has(Vector3i(10, 0, 0)) and m.cubos.has(Vector3i(11, 1, 1)) and m.cubos.size() == 24, "juntar outra peça com cubinho maior: ela entra no tamanho desta")
	# variações
	m.cubos.clear()
	m.forma("cilindro", Vector3i(0, 0, 0), Vector3i(6, 14, 6), v)
	var va := m.variacao(5, 1.0, 1.0, 0.0)
	var vb := m.variacao(6, 1.0, 1.0, 0.0)
	_ok(va.cubos != m.cubos and va.cubos != vb.cubos and m.cubos.size() > 0, "variações saem diferentes e a peça não muda")
	# simetria em volta
	var vi := Vista.new()
	vi.espelho = false
	vi.radial = 4
	var sim := vi.simetricas(Vector3i(3, 2, 0))
	_ok(sim.size() == 4 and sim.has(Vector3i(-1, 2, 3)), "simetria em volta com 4 cópias")
	vi.espelho_z = true
	vi.radial = 0
	_ok(vi.simetricas(Vector3i(3, 2, 1)).has(Vector3i(3, 2, -2)), "espelho de frente para trás")
	vi.free()


## O painel de teste acompanha os eventos com nomes que dá para entender (e sem "A cada quadro").
func _teste_acompanhar_eventos() -> void:
	var p := CowProjeto.new()
	p.modelos["pessoa"] = CowProjeto.novo_modelo_vazio("pessoa", "Pessoa")
	var s := CowSim.new(p, 1)
	s.acompanhar = true
	var a := s.criar("pessoa", {}, "Ana")
	s.emitir("porta aberta", null, {}, a)
	s.tecla("e")
	s.avancar(0.1)
	var nomes: Array = s.eventos_vistos.map(func(x: Array) -> String: return "%s|%s" % [x[1], x[2]])
	_ok(nomes.has("nasceu|Ana") and nomes.has("evento \"porta aberta\"|Ana") and nomes.has("tecla E|para todos"), "eventos acompanhados com nome em português (%s)" % [nomes])
	_ok(not nomes.any(func(x: String) -> bool: return x.begins_with("|")), "\"A cada quadro\" não enche a lista")


## Biblioteca: trazer com outro nome (ficam os dois) e as referências do pacote acompanham.
func _teste_biblioteca_renomear() -> void:
	var a := CowProjeto.new()
	a.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	a.modelos["arvore"]["regras"] = ["crescer"]
	a.modelos["arvore"]["propriedades"] = [{"nome": "altura", "tipo": "num", "inicial": 2.0}]
	var g := CowGrafo.new()
	g.id = "crescer"
	g.nome = "Crescer"
	g.ligar(g.novo_no("ev.novo_dia"), "então", g.novo_no("ent.criar", {"modelo": "Árvore"}), ">")
	a.regras["crescer"] = g
	var mi := CowMissao.nova("plantar", "Plantar")
	mi["proxima"] = "Colher"
	a.missoes["plantar"] = mi
	a.missoes["colher"] = CowMissao.nova("colher", "Colher")
	var pac := CowBiblioteca.pacote(a, [["modelo", "arvore"], ["missao", "plantar"]])
	# o outro projeto tem uma Árvore, uma regra Crescer e uma missão Colher diferentes
	var b := CowProjeto.new()
	b.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	var gb := CowGrafo.new()
	gb.id = "crescer"
	gb.nome = "Crescer"
	gb.novo_no("ev.nascer")
	b.regras["crescer"] = gb
	var cb := CowMissao.nova("colher", "Colher")
	cb["descricao"] = "a minha"
	b.missoes["colher"] = cb
	var rel := CowBiblioteca.importar(b, pac, false, true)
	_ok(b.modelos.has("arvore") and b.modelos.has("arvore_2") and b.modelos["arvore_2"]["nome"] == "Árvore (2)", "a árvore do pacote entra como Árvore (2); a minha fica")
	_ok(b.modelos["arvore_2"]["regras"] == ["crescer_2"] and b.regras.has("crescer_2") and b.regras["crescer_2"].nome == "Crescer (2)", "o modelo novo aponta para a regra nova")
	var cria := ""
	for no: Dictionary in b.regras["crescer_2"].nos.values():
		if no["op"] == "ent.criar":
			cria = str(no["v"].get("modelo", ""))
	_ok(cria == "Árvore (2)" and b.regras["crescer"].nos.size() == 1, "a caixinha dentro da regra nova cria a Árvore (2) (a minha regra não mudou)")
	_ok(str(b.missoes["plantar"]["proxima"]) == "Colher (2)" and str(b.missoes["colher"]["descricao"]) == "a minha", "a missão do pacote segue para a Colher (2)")
	_ok(rel["renomeados"].size() == 3, "três com outro nome (%s)" % [rel["renomeados"]])


## Componentes de interface: fazer com elementos escolhidos, parâmetros, soltar, usos, salvar, biblioteca e regras.
func _teste_componentes() -> void:
	var p := CowProjeto.new()
	var base := Vector2(1920, 1080)
	var nome := CowTela.elemento("texto", "nome")
	nome["texto"] = "[título]"
	nome["pos"] = [100.0, 200.0]
	nome["tam"] = [200.0, 30.0]
	var barra := CowTela.elemento("barra", "barra")
	barra["pos"] = [100.0, 232.0]
	barra["tam"] = [200.0, 20.0]
	barra["liga"] = {"quem": "componente", "nome": "", "propriedade": "[atributo]", "maximo": "100"}
	var par := CowTela.de_elementos([nome, barra], base, "barra_nome", "Barra com nome")
	var comp: Dictionary = par[0]
	var inst: Dictionary = par[1]
	_ok(comp["tam"] == [200.0, 52.0] and comp["elementos"][1]["pos"] == [0.0, 32.0] and inst["pos"] == [100.0, 200.0], "o componente cerca os elementos, que passam a se arrumar dentro dele")
	_ok(CowTela.parametros_usados(comp) == ["título", "atributo"], "acha os [parâmetros] que os elementos usam")
	comp["parametros"] = [{"nome": "título", "padrao": "Vida"}, {"nome": "atributo", "padrao": "vida"}]
	p.componentes["barra_nome"] = comp
	inst["valores"] = {"título": "Mana"}
	var vals := CowTela.valores(inst, comp, {"atributo": "mana"})
	var b2 := CowTela.com_parametros(comp["elementos"][1], vals)
	_ok(vals == {"título": "Mana", "atributo": "mana"} and b2["liga"]["propriedade"] == "mana" and comp["elementos"][1]["liga"]["propriedade"] == "[atributo]", "parâmetros: padrão, o da tela e o das regras; o componente não muda")
	# usado em duas telas
	var t1 := CowTela.nova("hud", "HUD")
	t1["elementos"] = [inst]
	var i2: Dictionary = inst.duplicate(true)
	i2["id"] = "outra"
	var grade := CowTela.elemento("grade", "mochila")
	grade["celula"] = "Barra com nome"
	var t2 := CowTela.nova("inv", "Inventário")
	t2["elementos"] = [i2, grade]
	p.telas["hud"] = t1
	p.telas["inv"] = t2
	_ok(CowTela.usos(p, "barra_nome").size() == 2 and CowTela.achar_componente(p, "barra com nome") == "barra_nome", "acha onde o componente é usado (pelo id ou pelo nome)")
	# maior = tudo maior
	var grande: Dictionary = inst.duplicate(true)
	grande["tam"] = [400.0, 104.0]
	var soltos := CowTela.soltar(grande, comp, base)
	_ok(soltos.size() == 2 and soltos[0]["texto"] == "Mana" and soltos[1]["tam"] == [400.0, 40.0] and soltos[1]["pos"] == [100.0, 264.0] and float(soltos[0]["fonte"]) == 44.0, "soltar: viram elementos no lugar e no tamanho em que aparecem, com os valores")
	_ok(soltos[1]["liga"]["quem"] == "jogador", "soltar: \"De quem = componente\" passa a ser quem a tela dava")
	# De quem = componente
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	var s := CowSim.new(p, 1)
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	h.props["vida"] = 40.0
	CowTela.dono = h
	_ok(_perto(CowTela.fracao(b2, s), 0.0) and CowTela.quem(b2, s) == h, "\"De quem = componente\" lê a entidade que o componente mostra")
	var b3 := CowTela.com_parametros(comp["elementos"][1], CowTela.valores({}, comp))
	_ok(_perto(CowTela.fracao(b3, s), 0.4), "com o padrão, a barra mostra a vida (40 de 100)")
	CowTela.dono = null
	# Aparece quando o texto não está vazio
	var q := CowTela.elemento("texto", "qtd")
	q["texto"] = "[qtd]"
	q["quando"] = {"modo": "tem_texto"}
	_ok(not CowTela.visivel(CowTela.com_parametros(q, {"qtd": ""}), s, {}) and CowTela.visivel(CowTela.com_parametros(q, {"qtd": "5"}), s, {}), "\"Quando o texto não está vazio\": a quantidade some quando é 1")
	# regras mudam e leem parâmetros
	var g := CowGrafo.new()
	var nm := g.novo_no("ui.parametro", {"tela": "HUD", "elemento": "outra", "parâmetro": "título", "valor": "Fôlego"})
	s._correr(CowQuadro.new(g, s.mundo), nm)
	var nl := g.novo_no("ui.ler_parametro", {"tela": "Inventário", "elemento": "outra", "parâmetro": "título"})
	var nl2 := g.novo_no("ui.ler_parametro", {"tela": "inv", "elemento": "outra", "parâmetro": "atributo"})
	_ok(s.ui_valores.get("hud/outra", {}).get("título") == "Fôlego", "Mudar parâmetro guarda o valor da tela e do elemento")
	_ok(s._calcular(CowQuadro.new(g, s.mundo), nl, s.meta(g, nl)).get("valor") == "Mana" and s._calcular(CowQuadro.new(g, s.mundo), nl2, s.meta(g, nl2)).get("valor") == "vida", "Parâmetro do componente lê o da tela, ou o padrão")
	var foto := CowSalvar.foto(s)
	s.ui_valores.clear()
	CowSalvar.aplicar(s, foto)
	_ok(s.ui_valores.get("hud/outra", {}).get("título") == "Fôlego", "os parâmetros mudados no jogo vão no save")
	# salvar e abrir o projeto
	var pasta := "user://teste_componentes"
	p.salvar(ProjectSettings.globalize_path(pasta))
	var p2 := CowProjeto.abrir(ProjectSettings.globalize_path(pasta))
	_ok(p2 != null and p2.componentes.has("barra_nome") and (p2.componentes["barra_nome"]["parametros"] as Array).size() == 2, "o componente vai junto ao salvar o projeto")
	# biblioteca: a tela leva o componente; com outro nome, a tela aponta para o novo
	var pac := CowBiblioteca.pacote(p, [["tela", "inv"]])
	_ok((pac["recursos"] as Dictionary).has("componente") and pac["recursos"]["componente"].has("barra_nome"), "levar uma tela para a biblioteca leva o componente dela")
	var p3 := CowProjeto.new()
	var outro := CowTela.novo_componente("barra_nome", "Barra com nome")
	p3.componentes["barra_nome"] = outro
	CowBiblioteca.importar(p3, pac, false, true)
	_ok(p3.componentes.has("barra_nome_2") and p3.telas["inv"]["elementos"][0]["componente"] == "barra_nome_2" and str(p3.telas["inv"]["elementos"][1]["celula"]) == "Barra com nome (2)", "com outro nome: a tela passa a usar o componente novo (e a grade também)")


## Mundo aberto: janela do chão, regiões que dormem no disco e acordam, referências, save, editor e geração.
## Mundo aberto com fim: as regiões de fora são a borda (mar com praia, montanhas), não nascem das
## regras nem vão para o disco; ninguém passa da beira; no editor, o que ficou fora volta guardado.
## O capim vivo: a altura em cada casa (crescer, encurtar, cortar, altura, queimar, normal), no json, nos
## pedaços do mundo aberto, na janela que anda, e pelas caixinhas no jogo.
func _teste_fios() -> void:
	var antes: Dictionary = Catalogo.do_projeto
	Catalogo.do_projeto = {}
	CowMalhas.versao_fios()
	# um bloco de 4 x 4 x 4 cubinhos de 5 cm: metade de cima é Pelo (6), a de baixo é Pano (2)
	var cubos := {}
	for x in 4:
		for y in 4:
			for z in 4:
				cubos[Vector3i(x, y, z)] = Modelo.valor(6 if y >= 2 else 2, 10)
	var sem := CowMalhas.com_fios(CowMalhas.de_cubos(cubos, 0.05))
	_ok(sem.get_surface_count() == 1, "sem fios ligados, a malha é só a superfície")
	var v0 := CowMalhas.versao_fios()
	Catalogo.do_projeto = {6: {"fios": 0.8, "fios_comprimento": 0.1, "fios_cair": 0.9}}
	var v1 := CowMalhas.versao_fios()
	_ok(v1 != v0 and CowMalhas.versao_fios() == v1, "ligar fios muda a versão (quem desenha refaz as peças) só uma vez")
	var com := CowMalhas.com_fios(CowMalhas.de_cubos(cubos, 0.05))
	_ok(com.get_surface_count() == 2, "com fios no Pelo, a malha ganha a parte dos fios")
	var fa := com.surface_get_arrays(1)
	var fv: PackedVector3Array = fa[Mesh.ARRAY_VERTEX]
	var fuv: PackedVector2Array = fa[Mesh.ARRAY_TEX_UV]
	var fuv2: PackedVector2Array = fa[Mesh.ARRAY_TEX_UV2]
	var so_pelo := true
	var pontas := 0
	var baixo := 0.0
	for i in fv.size():
		if int(fuv[i].x + 0.5) != 6:
			so_pelo = false
		if fuv2[i].y > 1.99:
			pontas += 1
			baixo = minf(baixo, fv[i].y)
	_ok(so_pelo and fv.size() > 100 and fv.size() % 6 == 0, "os fios saem só do Pelo (o Pano não ganha): %d pontos" % fv.size())
	_ok(pontas > 0 and fuv2[0].y >= 1.0 and absf(fuv2[0].x) > 0.5, "cada fio tem o pé, a ponta e a largura em pixels")
	_ok(baixo < 0.05, "com Cair, os fios do lado caem para baixo do começo do pelo (cabelo): %.2f" % baixo)
	# muitos fios: fica mais ralo, sem passar do limite
	var grande := {}
	for x in 40:
		for z in 40:
			grande[Vector3i(x, 0, z)] = Modelo.valor(6, 10)
	Catalogo.do_projeto = {6: {"fios": 1.0}}
	CowMalhas.versao_fios()
	var gm := CowMalhas.com_fios(CowMalhas.de_cubos(grande, 0.1))
	var n_fios := (gm.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 12
	_ok(n_fios <= int(CowMalhas.MAX_FIOS * 1.1) and n_fios > CowMalhas.MAX_FIOS / 2, "peça grande: os fios ficam mais ralos, até o limite: %d" % n_fios)
	# partes do esqueleto: cada parte tem os seus fios (andam com a parte)
	var esq := CowEsqueleto.novo(cubos)
	(esq["partes"] as Array).append({"nome": "cabeça", "pai": CowEsqueleto.RAIZ, "pivo": [2, 2, 2]})
	var cab := []
	for c: Vector3i in cubos:
		if c.y >= 2:
			cab.append_array([c.x, c.y, c.z])
	esq["cubos"] = {"cabeça": cab}
	var sep := CowMalhas.separar(cubos, 0.05, esq)
	var com_fio := 0
	for p: Dictionary in sep["partes"]:
		if p["malha"] != null and (p["malha"] as ArrayMesh).get_surface_count() == 2:
			com_fio += 1
	_ok(com_fio == 1, "nas peças com esqueleto, só a parte de Pelo (a cabeça) leva fios, e eles vão com ela: %d" % com_fio)
	Catalogo.do_projeto = antes
	CowMalhas.versao_fios()


func _teste_chuva_tracos() -> void:
	var ef := CowEfeito.novo("ct", "Chuva em traços", "Chuva em traços")
	_ok(CowEfeito.PRONTOS.has("Chuva em traços") and str(ef["camadas"][0].get("desenho", "")) == "traços", "o pronto Chuva em traços tem a camada de gotas em traços")
	var fx := CowParticulas.new()
	fx.montar(ef, 10.0)
	for i in 30:
		fx.passo(1.0 / 30.0)
	var mis: Array = fx.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	var gotas: MultiMeshInstance3D = mis[0]
	var resp: MultiMeshInstance3D = mis[1]
	_ok((gotas.material_override as ShaderMaterial).shader == CowParticulas.SHADER_TRACO and (resp.material_override as ShaderMaterial).shader == CowParticulas.SHADER,
		"a camada de traços usa o desenho de risco; o respingo continua de letras")
	var mm := gotas.multimesh
	_ok(mm.visible_instance_count > 50, "a chuva solta gotas: %d" % mm.visible_instance_count)
	var tr := CowParticulas.transform_traco(Vector3(1, 5, 2), Vector3(1.0, -10.0, 0.0), 0.05)
	_ok(tr.basis.x.is_equal_approx(Vector3(0.05, -0.5, 0.0)) and tr.origin == Vector3(1, 5, 2) and absf(tr.basis.determinant()) > 0.0001,
		"o risco vai de onde a gota estava até onde está, sem ficar achatado: %s" % str(tr.basis.x))
	var parada := CowParticulas.transform_traco(Vector3.ZERO, Vector3.ZERO, 0.05)
	_ok(parada.basis.x.length() > 0.01 and absf(parada.basis.determinant()) > 0.000001, "partícula parada ainda tem um risquinho")
	ef["camadas"][0]["desenho"] = "letras"
	var fx2 := CowParticulas.new()
	fx2.montar(ef, 10.0)
	_ok(((fx2.get_child(0) as MultiMeshInstance3D).material_override as ShaderMaterial).shader == CowParticulas.SHADER, "voltando para letras, desenha letras")
	fx.free()
	fx2.free()


func _teste_capim_vivo() -> void:
	var t := CowTerreno.novo(16, 1.0)
	_ok(_perto(t.capim_em(0.5, 0.5), 1.0) and t.capim.is_empty(), "capim: sem mexer, a altura é a normal e não ocupa memória")
	t.mudar_capim(Vector3(0, 0, 0), 2.0, "cortar")
	_ok(_perto(t.capim_em(0.5, 0.5), 0.0) and _perto(t.capim_em(6.5, 6.5), 1.0), "cortar: só dentro do círculo")
	t.mudar_capim(Vector3(0, 0, 0), 2.0, "crescer", 0.3)
	t.mudar_capim(Vector3(6, 0, 6), 1.0, "altura", 2.0)
	_ok(_perto(t.capim_em(0.5, 0.5), 0.3) and _perto(t.capim_em(6.5, 6.5), 2.0), "crescer soma; altura exata põe (%.2f e %.2f)" % [t.capim_em(0.5, 0.5), t.capim_em(6.5, 6.5)])
	var t2 := CowTerreno.de_json(t.para_json())
	_ok(_perto(t2.capim_em(0.5, 0.5), 0.3) and _perto(t2.capim_em(6.5, 6.5), 2.0), "capim: vai e volta no json (o mundo e o save)")
	var f := t.fatia(8, 8, 4)
	var t3 := CowTerreno.novo(8, 1.0)
	t3.por_fatia(f, 0, 0, 4)
	_ok(_perto(t3.capim_em(-3.5, -3.5), 0.3), "capim: um pedaço do chão leva a altura junto (mundo aberto)")
	t.deslocar(t.canto + Vector2(2, 0))
	_ok(_perto(t.capim_em(0.5, 0.5), 0.3), "capim: a janela anda e o capim fica no mesmo lugar do mundo")
	t.mudar_capim(Vector3(0, 0, 0), 2.0, "normal")
	_ok(_perto(t.capim_em(0.5, 0.5), 1.0), "voltar ao normal")
	t.mudar_capim(Vector3(0, 0, 0), 1.0, "queimar")
	_ok(t.tipo_em(0.5, 0.5) == 8 and _perto(t.capim_em(0.5, 0.5), 0.0), "queimar: corta e a grama vira cinzas")
	# no jogo, pela caixinha
	var p := CowProjeto.new()
	p.mundos["w"] = {"id": "w", "nome": "W", "entidades": [], "terreno": CowTerreno.novo(16, 1.0).para_json()}
	p.mundo_inicial = "w"
	var s := CowSim.new(p, 1)
	s.iniciar("w")
	var v0 := s.terreno_versao
	var m := CowProjeto.novo_modelo_vazio("jardineiro", "Jardineiro")
	m["regras"] = ["jardim"]
	p.modelos["jardineiro"] = m
	var g := CowGrafo.new()
	g.id = "jardim"
	var nasce := g.novo_no("ev.nascer")
	var muda := g.novo_no("ter.mudar_capim", {"ponto": Vector3(0, 0, 0), "raio": 99.0, "modo": "Crescer", "quanto": 0.5})
	var le := g.novo_no("ter.capim", {"ponto": Vector3(3.5, 0, 3.5)})
	var guarda := g.novo_no("dado.mudar", {"propriedade": "vi"})
	g.ligar(nasce, "então", muda, ">")
	g.ligar(muda, "então", guarda, ">")
	g.ligar(le, "altura", guarda, "valor")
	p.regras["jardim"] = g
	var jd := s.criar("jardineiro", {"posicao": Vector3(0, 0, 0)})
	s.avancar(0.1)
	_ok(_perto(s.terreno.capim_em(3.5, 3.5), 1.5) and _perto(float(jd.props.get("vi", 0.0)), 1.5) and s.terreno_versao > v0, "caixinhas: o mundo todo cresceu (raio grande) e \"Altura do capim aqui\" lê 1,5")
	var sv := CowSalvar.foto(s)
	_ok(sv.get("terreno") is Dictionary and str((sv["terreno"] as Dictionary).get("capim", "")) != "", "o save guarda o capim")


## Os instrumentos prontos: entram uma vez só, tocam (não ficam mudos) e o tom deles é Dó.
func _teste_instrumentos() -> void:
	var p := CowProjeto.new()
	_ok(CowSom.por_instrumentos(p) == 8 and CowSom.por_instrumentos(p) == 0, "instrumentos prontos: 8 entram; de novo, nenhum (não repete)")
	var mudos: Array = []
	for nome: String in CowSom.INSTRUMENTOS:
		var a := CowSom.amostras(CowSom.achar(p.sons, nome))
		var pico := 0.0
		for x in a:
			pico = maxf(pico, absf(x))
		if pico < 0.05:
			mudos.append(nome)
	_ok(mudos.is_empty(), "todos os instrumentos tocam (mudos: %s)" % str(mudos))
	_ok(CowSom.nota(float(CowSom.achar(p.sons, "Piano")["camadas"][0]["freq"])) == "Dó 4" and CowSom.nota(float(CowSom.achar(p.sons, "Baixo")["camadas"][0]["freq"])) == "Dó 2", "piano em Dó 4 e baixo em Dó 2 (o meio da grade)")


func _teste_mundo_com_fim() -> void:
	var p := CowProjeto.new()
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.mundos["w"] = {"id": "w", "nome": "Ilha", "entidades": [
		{"modelo": "heroi", "nome": "Herói", "props": {"posicao": Vector3(0, 0, 0)}}], "terreno": CowTerreno.novo(32, 1.0).para_json()}
	p.mundo_inicial = "w"
	CowMundoAberto.ligar(p, "w", 32, 1)
	var w: Dictionary = p.mundos["w"]
	_ok(CowMundoAberto.limite_em_volta(Vector2i.ZERO, 3, 2) == [-1, 0, 1, 1] and CowMundoAberto.limite_em_volta(Vector2i(5, 5), 1, 1) == [5, 5, 5, 5], "limite em volta do começo: 3 × 2 regiões")
	w["aberto"]["limite"] = [-1, -1, 1, 1]
	var c := CowMundoAberto.config(w)
	var area := CowMundoAberto.area_de(c, 1.0)
	_ok(area == Rect2(-48, -48, 96, 96) and CowMundoAberto.fora(c, Vector2i(2, 0)) and not CowMundoAberto.fora(c, Vector2i(1, -1)), "3 × 3 regiões de 32 m = 96 × 96 m; a região 2,0 fica fora")
	# a borda: mar com praia, montanha que sobe
	var mar := CowTerreno.novo(32, 1.0)
	mar.por_fatia(CowMundoAberto.regiao_borda(p, "w", Vector2i(2, 0)).get("terreno", {}), 0, 0, 32)
	_ok(mar.chao[5 * 32 + 0] == 2 and mar.chao[5 * 32 + 20] == CowTerreno.AGUA, "borda de mar: praia de areia na beira, água depois")
	w["aberto"]["borda"] = "montanha"
	var mt := CowTerreno.novo(32, 1.0)
	mt.por_fatia(CowMundoAberto.regiao_borda(p, "w", Vector2i(2, 0)).get("terreno", {}), 0, 0, 32)
	_ok(mt.alturas[5 * 33 + 0] < 1.0 and mt.alturas[5 * 33 + 30] > 15.0, "borda de montanha: sobe a partir da beira (%.1f → %.1f m)" % [mt.alturas[5 * 33 + 0], mt.alturas[5 * 33 + 30]])
	w["aberto"]["borda"] = "mar"
	# jogando: a parede que não se vê, e as regiões de fora não vão para o disco
	var s := CowSim.new(p, 1)
	s.iniciar("w")
	var heroi := s.achar_nome("Herói")
	s.camera["seguir"] = heroi
	_ok(s.limites.has_area() and s.aberto.n_geradas == 0, "o jogo sabe onde é a beira; nada fora foi gerado")
	s.mudar(heroi, "posicao", Vector3(200, 0, -10))
	var hp: Vector3 = heroi.props["posicao"]
	_ok(hp.x < 48.0 and hp.x > 47.0 and _perto(hp.z, -10.0), "ninguém passa da beira: pediu x 200, ficou em %.1f" % hp.x)
	for i in 3:
		s.aberto._t_olhar = 0.0
		s.avancar(0.1)
	_ok(s.aberto.centro == Vector2i(1, 0) and s.terreno.tipo_em(70.0, -10.0) == CowTerreno.AGUA, "na beira, a janela mostra o mar do outro lado")
	s.mudar(heroi, "posicao", Vector3(-40, 0, -10))
	for i in 3:
		s.aberto._t_olhar = 0.0
		s.avancar(0.1)
	_ok(not FileAccess.file_exists(CowMundoAberto.arquivo(s.aberto.pasta_viva, Vector2i(2, 0))), "as regiões de fora não vão para o disco")
	# no editor: diminuir o limite guarda o que ficou fora; aumentar traz de volta
	w["entidades"].append({"modelo": "heroi", "nome": "Fora", "props": {"posicao": Vector3(40, 0, 0)}})
	var tj := CowTerreno.de_json(w["terreno"])
	tj.alturas[tj.casa_de(40, 0).y * (tj.n + 1) + tj.casa_de(40, 0).x] = 4.0
	w["terreno"] = tj.para_json()
	var velho: Array = w["aberto"]["limite"]
	w["aberto"]["limite"] = [-1, -1, 0, 1]
	CowMundoAberto.editor_aplicar_limite(p, "w", velho)
	var g: Dictionary = w["guardadas"]
	_ok(g.has("1,0") and (g["1,0"]["entidades"] as Array).size() == 1 and (w["entidades"] as Array).size() == 1 and CowTerreno.de_json(w["terreno"]).tipo_em(40, 0) == CowTerreno.AGUA and CowTerreno.de_json(w["terreno"]).tipo_em(16.5, 0) == 2, "editor: o que ficou fora foi guardado e a janela mostra a borda")
	w["aberto"]["limite"] = velho
	CowMundoAberto.editor_aplicar_limite(p, "w", [-1, -1, 0, 1])
	var tv := CowTerreno.de_json(w["terreno"])
	_ok((w["entidades"] as Array).size() == 2 and not g.has("1,0") and _perto(tv.alturas[tv.casa_de(40, 0).y * (tv.n + 1) + tv.casa_de(40, 0).x], 4.0), "editor: aumentar o limite traz de volta o chão e as coisas")
	s.aberto = null


func _teste_mundo_aberto() -> void:
	# o chão como janela
	var t := CowTerreno.novo(8, 1.0)
	_ok(t.canto == Vector2(-4, -4) and t.dentro(3.9, -3.9) and not t.dentro(4.5, 0), "o chão comum fica no meio (canto = -metade)")
	t.alturas[2 * 9 + 5] = 3.0
	t.chao[2 * 8 + 5] = 2
	var h_antes := t.altura_em(1.0, -2.0)
	t.deslocar(Vector2(-2, -4))
	_ok(_perto(t.altura_em(1.0, -2.0), h_antes) and t.tipo_em(1.5, -1.5) == 2 and t.canto == Vector2(-2, -4), "andar a janela mantém o chão no mesmo lugar do mundo")
	var f := t.fatia(2, 0, 4)
	var t2 := CowTerreno.novo(4, 1.0)
	t2.por_fatia(f, 0, 0, 4)
	_ok(_perto(t2.alturas[2 * 5 + 1], 3.0) and t2.chao[2 * 4 + 1] == 2, "um pedaço do chão sai e entra igual")
	# um projeto com árvores e um herói
	var p := CowProjeto.new()
	p.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	p.modelos["arvore"]["propriedades"] = [{"nome": "idade", "tipo": "num", "inicial": 0.0}]
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	var acordou := CowGrafo.new()
	acordou.id = "acordou"
	acordou.nome = "Acordou"
	var na := acordou.novo_no("ev.acordar")
	var nm := acordou.novo_no("dado.mudar", {"propriedade": "dormiu"})
	acordou.ligar(na, "então", nm, ">")
	acordou.ligar(na, "dormiu", nm, "valor")
	p.regras["acordou"] = acordou
	p.modelos["arvore"]["regras"] = ["acordou"]
	p.mundos["w"] = {"id": "w", "nome": "Aberto", "entidades": [
		{"modelo": "heroi", "nome": "Herói", "props": {"posicao": Vector3(0, 0, 0)}},
		{"modelo": "arvore", "nome": "Perto", "props": {"posicao": Vector3(5, 0, 5)}},
		{"modelo": "arvore", "nome": "Leste", "props": {"posicao": Vector3(40, 0, 3)}},
		{"modelo": "arvore", "nome": "Sem lugar", "props": {}}], "terreno": CowTerreno.novo(48, 1.0).para_json()}
	p.mundo_inicial = "w"
	CowMundoAberto.ligar(p, "w", 32, 1)
	var w: Dictionary = p.mundos["w"]
	var tj := CowTerreno.de_json(w["terreno"])
	_ok(tj.n == 96 and tj.canto == Vector2(-48, -48) and CowMundoAberto.regiao_de(40, 3, 32, 1.0) == Vector2i(1, 0), "ligar: o chão vira a janela de 3 × 3 regiões de 32 m")
	# no editor: andar a janela guarda as regiões que saem e traz de volta
	CowMundoAberto.editor_mover(p, "w", Vector2i(3, 0))
	var g: Dictionary = w["guardadas"]
	var ents_g := 0
	for k: String in g:
		ents_g += (g[k]["entidades"] as Array).size()
	_ok(g.has("0,0") and g.has("1,0") and g.has("-1,1") and ents_g == 3 and (w["entidades"] as Array).size() == 1, "editor: as regiões que saem ficam guardadas com as coisas delas (a sem lugar fica)")
	CowMundoAberto.editor_mover(p, "w", Vector2i(0, 0))
	_ok((w["entidades"] as Array).size() == 4 and not g.has("0,0") and g.has("3,0"), "editor: voltar traz as regiões guardadas")
	# jogando
	var s := CowSim.new(p, 1)
	s.iniciar("w")
	var heroi := s.achar_nome("Herói")
	var leste := s.achar_nome("Leste")
	s.camera["seguir"] = heroi
	_ok(s.aberto != null and s.terreno.n == 96 and s.entidades.size() == 4 and leste != null, "o jogo começa com a janela em volta do começo e o que há nela")
	var id_leste := leste.id
	s.mudar(leste, "idade", 5.0)
	heroi.props["arvore_fav"] = leste
	heroi.props["lista"] = [leste]
	s.terreno.alturas[s.terreno.casa_de(40, 3).y * 97 + s.terreno.casa_de(40, 3).x] = 2.5
	var h_mudada := s.terreno.altura_em(40, 3)
	var fx := 0.0
	# o herói anda 10 regiões para o leste
	for i in 10:
		fx += 32.0
		heroi.props["posicao"] = Vector3(fx, 0, 0)
		s.aberto._t_olhar = 0.0
		s.avancar(0.1)
	_ok(s.aberto.centro == Vector2i(10, 0) and s.achar(id_leste) == null and (heroi.props["arvore_fav"] as CowEntidade).viva == false, "longe: a região da árvore dormiu (saiu da memória) e o herói ficou com um lugar vazio")
	_ok(FileAccess.file_exists(CowMundoAberto.arquivo(s.aberto.pasta_viva, Vector2i(1, 0))) and s.entidades.size() <= 3, "a região que dormiu está no disco; na memória só o que está perto")
	_ok(s.aberto.n_geradas == 21, "as regiões que ninguém fez nasceram (chão plano, sem regras de gerar): %d; as 9 que o editor já tinha feito vieram guardadas" % s.aberto.n_geradas)
	var t_dormiu := s.tempo
	for i in 5:
		s.avancar(1.0)
	# volta
	for i in 10:
		fx -= 32.0
		heroi.props["posicao"] = Vector3(fx, 0, 0)
		s.aberto._t_olhar = 0.0
		s.avancar(0.1)
	s.aberto.terminar_pendentes()
	var leste2 := s.achar(id_leste)
	_ok(leste2 != null and float(leste2.props["idade"]) == 5.0 and leste2.nome == "Leste", "de volta: a árvore acordou com o mesmo número e o que tinha mudado")
	_ok(heroi.props["arvore_fav"] == leste2 and (heroi.props["lista"] as Array)[0] == leste2, "quem apontava para ela aponta de novo (também dentro de listas)")
	_ok(_perto(s.terreno.altura_em(40, 3), h_mudada), "o chão mudado voltou mudado")
	_ok(leste2.props.get("dormiu") is float and float(leste2.props["dormiu"]) >= 5.0, "\"Ao acordar\" diz quanto tempo ela dormiu (%.1f s)" % float(leste2.props.get("dormiu", 0.0)))
	# save e carregar com regiões dormindo
	heroi.props["posicao"] = Vector3(320, 0, 0)
	s.aberto._t_olhar = 0.0
	s.avancar(0.1)
	_ok(s.achar(id_leste) == null, "andou de novo: a árvore dorme")
	CowSalvar.salvar(s, "teste_aberto")
	heroi.props["posicao"] = Vector3(0, 0, 0)
	s.aberto._t_olhar = 0.0
	s.avancar(0.1)
	s.aberto.terminar_pendentes()
	s.mudar(s.achar(id_leste), "idade", 99.0)
	_ok(CowSalvar.carregar(s, "teste_aberto"), "carregou o save")
	var h2 := s.achar_nome("Herói")
	_ok(s.aberto != null and s.aberto.centro == Vector2i(10, 0) and h2 != null and s.achar(id_leste) == null, "o save volta com a janela onde estava")
	s.camera["seguir"] = h2
	h2.props["posicao"] = Vector3(0, 0, 0)
	s.aberto._t_olhar = 0.0
	s.avancar(0.1)
	s.aberto.terminar_pendentes()
	_ok(s.achar(id_leste) != null and float(s.achar(id_leste).props["idade"]) == 5.0, "e as regiões que dormiam voltam como estavam no save (idade 5, não 99)")
	CowSalvar.apagar(p, "teste_aberto")
	# gerar regiões: as vizinhas se encaixam, e a mesma região sai igual
	var gg := CowGrafo.new()
	gg.id = "gerar"
	gg.nome = "Gerar"
	var ng := gg.novo_no("ev.gerar")
	var nc := gg.novo_no("ter.cada_casa", {"passo": 1.0})
	var nr := gg.novo_no("ter.ruido", {"escala": 15.0})
	var nmul := gg.novo_no("mat.multiplicar", {"b": 6.0})
	var nh := gg.novo_no("ter.mudar_altura", {"raio": 0.0})
	gg.ligar(ng, "então", nc, ">")
	gg.ligar(nc, "cada casa", nh, ">")
	gg.ligar(nc, "ponto", nr, "ponto")
	gg.ligar(nc, "ponto", nh, "ponto")
	gg.ligar(nr, "valor", nmul, "a")
	gg.ligar(nmul, "resultado", nh, "altura")
	var nc2 := gg.novo_no("ter.cada_casa", {"passo": 8.0})
	var ncr := gg.novo_no("ent.criar", {"modelo": "Árvore"})
	gg.ligar(nc, "fim", nc2, ">")
	gg.ligar(nc2, "cada casa", ncr, ">")
	gg.ligar(nc2, "ponto", ncr, "posição")
	p.regras["gerar"] = gg
	p.modelos[CowProjeto.MUNDO]["regras"] = ["gerar"]
	var a1 := CowMundoAberto.gerar_regiao(p, "w", Vector2i(5, 0))
	var a2 := CowMundoAberto.gerar_regiao(p, "w", Vector2i(6, 0))
	var b1 := CowMundoAberto.gerar_regiao(p, "w", Vector2i(5, 0))
	var ha: Array = a1["terreno"]["alturas"]
	var hb: Array = a2["terreno"]["alturas"]
	var pior := 0.0
	var alto := 0.0
	for j in 33:
		pior = maxf(pior, absf(float(ha[j * 33 + 32]) - float(hb[j * 33])))
		alto = maxf(alto, absf(float(ha[j * 33 + 32])))
	_ok(pior < 0.011 and alto > 0.1, "regiões vizinhas geradas separadas se encaixam na borda (diferença %.3f m)" % pior)
	_ok((a1["entidades"] as Array).size() == 16 and JSON.stringify(a1) == JSON.stringify(b1), "a mesma região gera igual (16 árvores, uma a cada 8 m)")
	# salvar e abrir o projeto com regiões guardadas; "Nunca dorme"
	p.modelos["heroi"]["nunca_dorme"] = true
	var pasta := ProjectSettings.globalize_path("user://teste_aberto_proj")
	p.salvar(pasta)
	_ok(FileAccess.file_exists(pasta.path_join("mundos/w/r_3_0.json")), "as regiões guardadas viram arquivos (mundos/w/r_3_0.json)")
	var p2 := CowProjeto.abrir(pasta)
	var g2: Dictionary = p2.mundos["w"].get("guardadas", {})
	_ok(g2.size() == (w["guardadas"] as Dictionary).size() and g2.has("3,0") and CowMundoAberto.ligado(p2.mundos["w"]) and bool(p2.modelos["heroi"].get("nunca_dorme", false)), "e voltam ao abrir o projeto")
	var s3 := CowSim.new(p2, 1)
	s3.iniciar("w")
	var outro := s3.criar("heroi", {"posicao": Vector3(10, 0, 10)}, "Outro herói")
	var seg := s3.criar("arvore", {"posicao": Vector3(0, 0, 0)})
	s3.camera["seguir"] = seg
	seg.props["posicao"] = Vector3(500, 0, 0)
	s3.aberto._t_olhar = 0.0
	s3.avancar(0.1)
	_ok(s3.aberto.centro.x > 10 and outro.viva and s3.achar_nome("Perto") == null, "\"Nunca dorme\": o outro herói continua carregado; a árvore perto do começo dorme")

## Sons e músicas gravados (WAV, OGG, MP3), notas e volume de pista pelas regras, e a biblioteca levando o arquivo.
func _teste_sons_gravados() -> void:
	var pasta := ProjectSettings.globalize_path("user://teste_sons_proj")
	DirAccess.make_dir_recursive_absolute(pasta)
	var p := CowProjeto.new()
	p.salvar(pasta)
	# um WAV feito aqui (meio segundo de Lá)
	var a := PackedFloat32Array()
	a.resize(11025)
	for i in a.size():
		a[i] = sin(TAU * 440.0 * i / 22050.0) * 0.5
	var wav := ProjectSettings.globalize_path("user://bip_teste.wav")
	CowSom.para_stream(a).save_to_wav(wav)
	var s1 := CowSom.trazer(p, wav)
	_ok(not s1.has("erro") and FileAccess.file_exists(pasta.path_join(str(s1["arquivo"]))) and _perto(float(s1["duracao"]), 0.5), "trazer um WAV copia para sons/ e mede a duração (%s)" % str(s1.get("duracao", s1.get("erro"))))
	p.sons[s1["id"]] = s1
	var am := CowSom.amostras(s1)
	var am_oit := CowSom.amostras(s1, 1, 12.0)
	_ok(am.size() == 11025 and absi(am_oit.size() - 5512) <= 1, "as amostras do WAV saem, e uma oitava acima dura metade")
	var ogg := CowSom.trazer(p, ProjectSettings.globalize_path("res://testes/dados/bip.ogg"))
	var mp3 := CowSom.trazer(p, ProjectSettings.globalize_path("res://testes/dados/bip.mp3"))
	_ok(CowSom.stream(ogg) is AudioStreamOggVorbis and CowSom.stream(mp3) is AudioStreamMP3 and _perto(float(ogg["duracao"]), 0.5) and float(mp3["duracao"]) > 0.3, "OGG e MP3 abrem como som")
	_ok(CowSom.amostras(ogg).is_empty() and CowSom.trazer(p, "/tmp/nada.txt").has("erro"), "OGG não dá amostras (instrumento só WAV); outro tipo de arquivo é recusado")
	var rep: Dictionary = ogg.duplicate()
	rep["repetir"] = true
	_ok((CowSom.stream(rep) as AudioStreamOggVorbis).loop and not (CowSom.stream(ogg) as AudioStreamOggVorbis).loop, "repetir vira laço no arquivo")
	# o WAV como instrumento numa música; uma música gravada
	var m := CowMusica.nova("m", "M")
	var pi := CowMusica.pista("Bip", str(s1["nome"]))
	CowMusica.alternar_nota(pi, 0, 0)
	m["pistas"].append(pi)
	var picos := 0.0
	for x in CowMusica.amostras_pista(p.sons, m, pi):
		picos = maxf(picos, absf(x))
	_ok(picos > 0.1, "o WAV toca como instrumento na grade")
	var mg := {"id": "mg", "nome": "Gravada", "arquivo": ogg["arquivo"], "volume": 0.6, "repetir": true}
	_ok(CowMusica.streams(p.sons, mg).size() == 1 and (CowMusica.streams(p.sons, mg)[0] as AudioStreamOggVorbis).loop and CowMusica.pistas_de(mg).size() == 1, "uma música gravada é uma pista só, repetindo")
	# regras: tocar nota e volume da pista
	p.musicas["m"] = m
	var s := CowSim.new(p, 1)
	var g := CowGrafo.new()
	var nn := g.novo_no("som.nota", {"som": s1["nome"], "nota": "Mi", "oitava": 1.0})
	var nv := g.novo_no("som.pista", {"pista": "bip", "volume": 0.25})
	s._correr(CowQuadro.new(g, s.mundo), nn)
	_ok(s.sons.size() == 1 and _perto(float(s.sons[0].get("tom", 0.0)), 16.0), "Tocar nota: Mi uma oitava acima = 16 semitons")
	s.musica = {"id": "m"}
	s._correr(CowQuadro.new(g, s.mundo), nv)
	_ok(_perto(CowMusica.volume_ligado(pi, s), 0.25), "Volume da pista: a regra manda no volume da pista")
	# biblioteca: o arquivo vai junto
	var pac := CowBiblioteca.pacote(p, [["som", s1["id"]]])
	_ok(str(pac["recursos"]["som"][s1["id"]].get("_arquivo_dados", "")).length() > 1000, "o pacote da biblioteca leva o arquivo do som")
	var pasta2 := ProjectSettings.globalize_path("user://teste_sons_proj2")
	DirAccess.make_dir_recursive_absolute(pasta2)
	var p2 := CowProjeto.new()
	p2.salvar(pasta2)
	CowBiblioteca.importar(p2, pac)
	var s2: Dictionary = p2.sons.get(s1["id"], {})
	_ok(not s2.is_empty() and not s2.has("_arquivo_dados") and FileAccess.file_exists(pasta2.path_join(str(s2["arquivo"]))), "trazer da biblioteca escreve o arquivo em sons/ do outro projeto")
	CowSom.pasta = p.pasta

## Poder rápido: o formulário vira caixinha, regra da tecla e (no projétil) modelo com a regra do acerto.
func _teste_poderes() -> void:
	var p := CowProjeto.new()
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.modelos["heroi"]["propriedades"] = [{"nome": "mana", "tipo": "num", "inicial": 100.0}, {"nome": "vida", "tipo": "num", "inicial": 100.0}]
	p.modelos["alvo"] = CowProjeto.novo_modelo_vazio("alvo", "Alvo")
	p.modelos["alvo"]["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 100.0}, {"nome": "velocidade_andar", "tipo": "num", "inicial": 4.0}]
	var c := CowPoder.novo("Onda")
	c["tipo"] = "circulo"
	c["custo_prop"] = "mana"
	c["custo"] = 10.0
	c["dano"] = 25.0
	c["alcance"] = 3.0
	c["alvos"] = "Alvo"
	c["temp_prop"] = "velocidade_andar"
	c["temp_quanto"] = -2.0
	c["tecla"] = "Q"
	c["dono"] = "Herói"
	var id := CowPoder.criar(p, c)
	var ids: Dictionary = p.poderes[id]["ids"]
	_ok(p.caixinhas.has(ids["caixinha"]) and p.regras.has(ids["regra_tecla"]) and (p.modelos["heroi"]["regras"] as Array).has(ids["regra_tecla"]), "o poder vira uma caixinha e a regra da tecla no Herói")
	var s := CowSim.new(p, 1)
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	var perto := s.criar("alvo", {"posicao": Vector3(2, 0, 0)})
	var longe := s.criar("alvo", {"posicao": Vector3(10, 0, 0)})
	s.camera["seguir"] = h
	s.tecla("Q")
	s.avancar(0.1)
	_ok(_perto(float(perto.props["vida"]), 75.0) and _perto(float(longe.props["vida"]), 100.0) and _perto(float(h.props["mana"]), 90.0), "Q: tira 25 de vida de quem está perto, gasta 10 de mana")
	_ok(_perto(float(perto.props["velocidade_andar"]), 2.0), "e deixa mais lento por um tempo")
	s.tecla("Q")
	s.avancar(0.1)
	_ok(_perto(float(h.props["mana"]), 90.0) and _perto(float(perto.props["vida"]), 75.0), "de novo antes da recarga: não usa")
	s.avancar(1.0)
	h.props["mana"] = 5.0
	s.tecla("Q")
	s.avancar(0.1)
	_ok(_perto(float(perto.props["vida"]), 75.0) and _perto(float(h.props["mana"]), 5.0), "sem mana suficiente: não usa")
	for i in 40:
		s.avancar(0.1)
	_ok(_perto(float(perto.props["velocidade_andar"]), 4.0), "o efeito por um tempo passa")
	# projétil
	var c2 := CowPoder.novo("Flecha")
	c2["tipo"] = "projetil"
	c2["dano"] = 40.0
	c2["alcance"] = 20.0
	c2["velocidade"] = 20.0
	c2["tecla"] = "E"
	c2["dono"] = "heroi"
	c2["empurrar"] = 6.0
	var id2 := CowPoder.criar(p, c2)
	var ids2: Dictionary = p.poderes[id2]["ids"]
	_ok(p.modelos.has(ids2["modelo_projetil"]) and (p.modelos[ids2["modelo_projetil"]]["regras"] as Array).has(ids2["regra_acerto"]), "projétil: um modelo novo com a regra do acerto")
	var s2 := CowSim.new(p, 1)
	var h2 := s2.criar("heroi", {"posicao": Vector3.ZERO})
	var frente := s2.criar("alvo", {"posicao": Vector3(0, 0, 6)})
	var lado := s2.criar("alvo", {"posicao": Vector3(6, 0, 0)})
	s2.tecla("E")
	for i in 20:
		s2.avancar(0.05)
	_ok(_perto(float(frente.props["vida"]), 60.0) and _perto(float(lado.props["vida"]), 100.0), "E: a flecha voa para a frente e acerta só quem está na frente")
	_ok((frente.props["posicao"] as Vector3).z > 6.05, "o empurrão leva o alvo para trás")
	# atualizar e apagar
	c2["tecla"] = ""
	CowPoder.criar(p, c2, id2)
	_ok(not (p.modelos["heroi"]["regras"] as Array).has(ids2.get("regra_tecla", "x")) and not p.regras.has(str(ids2.get("regra_tecla", "x"))), "atualizar sem tecla tira a regra da tecla")
	CowPoder.apagar(p, id2)
	_ok(not p.poderes.has(id2) and not p.modelos.has(str(ids2.get("modelo_projetil", ""))) and not p.caixinhas.has(str(ids2["caixinha"])), "apagar o poder tira o que ele fez")

## Animação procedural: faixas de fórmula e de caixinha.
func _teste_anim_procedural() -> void:
	var p := CowProjeto.new()
	var a := CowAnimacao.nova("aceno", "Aceno")
	var f1 := CowAnimacao.faixa(a, "parte", "braco", "giro", true)
	f1["tipo"] = "formula"
	f1["formula"] = {"texto": "u * 90", "eixos": [1.0, 0.0, 0.0]}
	var am := CowAnimacao.amostrar(a, 0.5)
	_ok(_perto(am["partes"]["braco"]["giro"], Vector3(45, 0, 0)), "fórmula: u × 90 no meio da animação gira 45 em x")
	var f2 := CowAnimacao.faixa(a, "prop", "brilho", "valor", true)
	f2["tipo"] = "formula"
	f2["formula"] = {"texto": "p.vida * 2 + t"}
	var e := CowEntidade.new()
	e.props["vida"] = 7.0
	CowAnimacao.contexto = {"e": e}
	_ok(_perto(float(CowAnimacao.amostrar(a, 0.5)["props"]["brilho"]), 14.5), "fórmula lê as propriedades de quem anima (p.vida)")
	CowAnimacao.contexto = {}
	_ok(CowAnimacao.erro_formula("sin(t * ") != "" and CowAnimacao.erro_formula("sin(t * 6) * 20") == "", "diz quando a fórmula está errada")
	f2["formula"] = {"texto": "sin(t *"}
	_ok(CowAnimacao.amostrar(a, 0.5)["props"]["brilho"] == 0.0, "fórmula errada deixa o canal normal (sem travar)")
	# caixinha de cálculo
	var g := CowGrafo.new()
	g.id = "anim_sobe"
	g.tipo = "caixinha"
	g.nome = "Sobe"
	g.fluxo = false
	g.fluxo_saidas = []
	g.entradas = [{"nome": "tempo", "tipo": "num", "padrao": 0.0}, {"nome": "entidade", "tipo": "entidade", "padrao": null}]
	g.saidas = [{"nome": "valor", "tipo": "num"}]
	var en := g.novo_no("cx.entrada")
	var mu := g.novo_no("mat.multiplicar", {"b": 10.0})
	var sa := g.novo_no("cx.saida")
	g.ligar(en, "tempo", mu, "a")
	g.ligar(mu, "resultado", sa, "valor")
	p.caixinhas["anim_sobe"] = g
	var f3 := CowAnimacao.faixa(a, "parte", "corpo", "posicao", true)
	f3["tipo"] = "caixinha"
	f3["caixinha"] = {"id": "anim_sobe", "eixos": [0.0, 1.0, 0.0]}
	_ok(CowAnimacao.amostrar(a, 0.5)["partes"]["corpo"]["posicao"] == Vector3.ZERO, "caixinha sem jogo rodando: o canal fica normal")
	var s := CowSim.new(p, 1)
	CowAnimacao.contexto = {"sim": s, "e": null}
	_ok(_perto(CowAnimacao.amostrar(a, 0.5)["partes"]["corpo"]["posicao"], Vector3(0, 5, 0)), "caixinha: tempo × 10 em y, no meio (0,5 s) sobe 5")
	CowAnimacao.contexto = {}
	# no jogo, a faixa de propriedade muda a entidade
	p.animacoes["aceno"] = a
	f2["formula"] = {"texto": "p.vida * 2"}
	p.modelos["boneco"] = CowProjeto.novo_modelo_vazio("boneco", "Boneco")
	p.modelos["boneco"]["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 3.0}, {"nome": "brilho", "tipo": "num", "inicial": 0.0}]
	var b := s.criar("boneco", {"posicao": Vector3.ZERO})
	CowAnimacao.tocar(b.anim, a, s.tempo)
	s._animados[b.id] = b
	s.avancar(0.1)
	_ok(_perto(float(b.props["brilho"]), 6.0), "no jogo a fórmula da faixa muda a propriedade (vida 3 × 2 = 6)")

## Viajar entre mundos: o mundo que fica é guardado como está, quem viaja chega perto da entrada, itens sem
## lugar vão junto, referências voltam, "Ao chegar no mundo", save no meio da viagem e mundo aberto.
func _teste_viajar_mundos() -> void:
	var p := CowProjeto.new()
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.modelos["coisa"] = CowProjeto.novo_modelo_vazio("coisa", "Coisa")
	var g := CowGrafo.new()
	g.id = "entrar"
	g.nome = "Entrar"
	var ne := g.novo_no("ev.tecla", {"tecla": "E"})
	var ni := g.novo_no("jog.ir_mundo", {"mundo": "Casa", "chegada": "Porta"})
	g.ligar(ne, "então", ni, ">")
	var nv := g.novo_no("ev.tecla", {"tecla": "V"})
	var nr := g.novo_no("jog.ir_mundo", {"mundo": "Vila", "chegada": "Árvore"})
	g.ligar(nv, "então", nr, ">")
	var nc := g.novo_no("ev.chegar_mundo")
	var nm := g.novo_no("dado.mudar", {"propriedade": "veio_de"})
	g.ligar(nc, "então", nm, ">")
	g.ligar(nc, "de", nm, "valor")
	p.regras["entrar"] = g
	p.modelos["heroi"]["regras"] = ["entrar"]
	p.mundos["vila"] = {"id": "vila", "nome": "Vila", "terreno": CowTerreno.novo(48, 1.0).para_json(), "entidades": [
		{"modelo": "heroi", "nome": "Herói", "props": {"posicao": Vector3(0, 0, 0)}},
		{"modelo": "coisa", "nome": "Árvore", "props": {"posicao": Vector3(3, 0, 0)}},
		{"modelo": "coisa", "nome": "Ana", "props": {"posicao": Vector3(5, 0, 0)}},
		{"modelo": "coisa", "nome": "Espada", "props": {}}]}
	p.mundos["casa"] = {"id": "casa", "nome": "Casa", "terreno": CowTerreno.novo(16, 1.0).para_json(), "entidades": [
		{"modelo": "coisa", "nome": "Porta", "props": {"posicao": Vector3(4, 0, 4)}},
		{"modelo": "coisa", "nome": "Baú", "props": {"posicao": Vector3(5, 0, 4)}}]}
	p.mundo_inicial = "vila"
	var s := CowSim.new(p, 1)
	s.iniciar("vila")
	var h := s.achar_nome("Herói")
	s.camera["seguir"] = h
	var ana := s.achar_nome("Ana")
	var espada := s.achar_nome("Espada")
	var id_ana := ana.id
	ana.props["humor"] = 5.0
	h.props["amiga"] = ana
	h.props["mochila"] = [espada]
	s.tecla("E")
	s.avancar(0.1)
	_ok(s.mundo_id == "casa" and s.terreno.n == 16 and s.achar_nome("Porta") != null and s.achar(id_ana) == null, "E: foi para a Casa (chão dela, a Porta está, a Ana ficou na Vila)")
	_ok(((h.props["posicao"] as Vector3) - Vector3(4, 0, 4)).length() < 1.5 and h.props.get("veio_de") == "Vila", "chegou perto da Porta, e \"Ao chegar no mundo\" diz de onde veio")
	_ok(espada.viva and (h.props["mochila"] as Array)[0] == espada and (h.props["amiga"] as CowEntidade).viva == false, "o que não tem lugar (a espada na mochila) foi junto; a Ana virou um lugar vazio")
	s.mudar(s.achar_nome("Baú"), "aberto", 1.0)
	CowSalvar.salvar(s, "teste_viagem")
	s.tecla("V")
	s.avancar(0.1)
	var ana2 := s.achar(id_ana)
	_ok(s.mundo_id == "vila" and ana2 != null and float(ana2.props["humor"]) == 5.0 and h.props["amiga"] == ana2, "V: de volta à Vila, a Ana está como ficou e o herói aponta para ela de novo")
	_ok(s.achar_nome("Baú") == null and s.mundos_guardados.has("casa"), "a Casa ficou guardada")
	s.tecla("E")
	s.avancar(0.1)
	_ok(float(s.achar_nome("Baú").props.get("aberto", 0.0)) == 1.0, "e voltar à Casa encontra o baú como ficou")
	_ok(CowSalvar.carregar(s, "teste_viagem"), "carregou o save feito na Casa")
	_ok(s.mundo_id == "casa" and s.mundos_guardados.has("vila") and s.achar(id_ana) == null, "o save volta na Casa, com a Vila guardada")
	s.camera["seguir"] = s.achar_nome("Herói")
	s.tecla("V")
	s.avancar(0.1)
	_ok(s.achar(id_ana) != null and float(s.achar(id_ana).props["humor"]) == 5.0, "e a Vila guardada no save volta igual")
	CowSalvar.apagar(p, "teste_viagem")
	# um mundo aberto no caminho
	p.mundos["longe"] = {"id": "longe", "nome": "Terras Longe", "terreno": CowTerreno.novo(32, 1.0).para_json(), "entidades": [
		{"modelo": "coisa", "nome": "Pedra", "props": {"posicao": Vector3(40, 0, 0)}}]}
	CowMundoAberto.ligar(p, "longe", 32, 1)
	var h3 := s.achar_nome("Herói")
	s.ir_para_mundo("Terras Longe", [h3], "", Vector3(40, 0, 1))
	_ok(s.aberto != null and s.achar_nome("Pedra") != null and s.aberto.centro == Vector2i(1, 0), "indo para um mundo aberto: a janela abre em volta de onde chega")
	h3.props["posicao"] = Vector3(200, 0, 0)
	s.aberto._t_olhar = 0.0
	s.avancar(0.1)
	s.aberto.terminar_pendentes()
	_ok(s.achar_nome("Pedra") == null, "andou para longe: a pedra dormiu")
	s.ir_para_mundo("Vila", [h3], "Árvore")
	_ok(s.aberto == null and s.mundos_guardados["longe"].get("aberto") is Dictionary and s.achar(id_ana) != null, "de volta à Vila: o mundo aberto ficou guardado")
	s.ir_para_mundo("Terras Longe", [h3], "", Vector3(40, 0, 1))
	_ok(s.aberto != null and s.achar_nome("Pedra") != null, "e voltar a ele acorda a pedra do disco")

## Camadas de interface (ordem, mostrar e esconder pelas regras, transparência com tempo) e os problemas de uma tela.
func _teste_camadas_ui() -> void:
	var p := CowProjeto.new()
	p.camadas_ui = [{"nome": "HUD", "comeca_visivel": true, "alfa": 1.0}, {"nome": "Menus", "comeca_visivel": true, "alfa": 0.8}, {"nome": "Cinemática", "comeca_visivel": false, "alfa": 1.0}]
	var hud := CowTela.nova("hud", "HUD")
	hud["grupo"] = "HUD"
	hud["camada"] = 50.0
	var menu := CowTela.nova("menu", "Menu")
	menu["grupo"] = "menus"
	var solta := CowTela.nova("solta", "Solta")
	solta["camada"] = 99.0
	_ok(CowTela.ordem(p, solta) < CowTela.ordem(p, hud) and CowTela.ordem(p, hud) < CowTela.ordem(p, menu), "a camada manda na ordem (Menus na frente do HUD mesmo com número menor)")
	var s := CowSim.new(p, 1)
	var cine := CowTela.nova("cine", "Faixas pretas")
	cine["grupo"] = "Cinemática"
	_ok(_perto(CowTela.alfa_camada(p, s, menu), 0.8) and CowTela.alfa_camada(p, s, cine) == 0.0, "transparência da camada; a que começa escondida não aparece")
	var g := CowGrafo.new()
	var n1 := g.novo_no("ui.camada", {"camada": "hud", "aparece": false, "segundos": 1.0})
	var n2 := g.novo_no("ui.camada", {"camada": "Cinemática", "aparece": true, "segundos": 0.0})
	s._correr(CowQuadro.new(g, s.mundo), n1)
	s._correr(CowQuadro.new(g, s.mundo), n2)
	s.avancar(0.5)
	_ok(_perto(CowTela.alfa_camada(p, s, hud), 0.5) and CowTela.alfa_camada(p, s, cine) == 1.0, "a regra esconde o HUD aos poucos (metade em 0,5 s) e mostra a cinemática na hora")
	s.avancar(0.6)
	_ok(CowTela.alfa_camada(p, s, hud) == 0.0, "depois de 1 s o HUD sumiu")
	# problemas
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	p.modelos["heroi"]["propriedades"] = [{"nome": "vida", "tipo": "num", "inicial": 10.0}]
	var t := CowTela.nova("t", "T")
	var b := CowTela.elemento("barra", "vida")
	var tx := CowTela.elemento("texto", "ouro")
	tx["texto"] = "Vida {vida} · Ouro {ouro}"
	var bt := CowTela.elemento("botao", "abrir")
	bt["clique"] = {"acao": "abrir", "alvo": "Mapa"}
	var fora := CowTela.elemento("texto", "fora")
	fora["pos"] = [3000.0, 40.0]
	t["elementos"] = [b, tx, bt, fora]
	var ps := CowTela.problemas(p, t)
	var textos := " | ".join(ps.map(func(x: Array) -> String: return str(x[1])))
	_ok(ps.size() == 4 and textos.contains("escolha a propriedade") and textos.contains("{ouro}") and textos.contains("\"Mapa\", que não existe") and textos.contains("fora da tela"), "acha os problemas da tela em português: %s" % textos)
	b["liga"]["propriedade"] = "vida"
	tx["texto"] = "Vida {vida}"
	bt["clique"] = {"acao": "abrir", "alvo": "HUD"}
	p.telas["hud"] = hud
	fora["pos"] = [40.0, 40.0]
	_ok(CowTela.problemas(p, t).is_empty(), "corrigidos, não sobra nenhum")

## Biomas: gerar (clima, chão, relevo, vegetação), regiões geradas separadas se encaixam, o bioma de um
## lugar, "Ao entrar num bioma", criaturas que aparecem de noite e somem de dia, e salvar.
func _teste_biomas() -> void:
	var p := CowProjeto.new()
	p.modelos["arvore"] = CowProjeto.novo_modelo_vazio("arvore", "Árvore")
	p.modelos["lobo"] = CowProjeto.novo_modelo_vazio("lobo", "Lobo")
	p.modelos["heroi"] = CowProjeto.novo_modelo_vazio("heroi", "Herói")
	for b: Dictionary in CowBioma.exemplos():
		p.biomas[b["id"]] = b
	p.biomas["floresta"]["vegetacao"] = [{"modelo": "Árvore", "por_100m2": 8.0, "chao": -1}]
	p.biomas["campo"]["criaturas"] = [{"modelo": "Lobo", "quantas": 2, "quando": "noite"}]
	p.biomas["campo"]["propriedades"] = {"perigo": 3.0}
	var s := CowSim.new(p, 1)
	s.terreno = CowTerreno.novo(240, 1.0)
	var t0 := Time.get_ticks_msec()
	var nasc := CowBioma.gerar(s, Rect2(), 7)
	var ms := Time.get_ticks_msec() - t0
	var vistos := {}
	for j in range(0, 240, 6):
		for i in range(0, 240, 6):
			var pt := s.terreno.ponto_de(i + 0.5, j + 0.5)
			vistos[s.terreno.bioma_em(pt.x, pt.y)] = true
	_ok(vistos.size() >= 2 and not vistos.has(""), "gerar com biomas: cada casa tem bioma, e há vários (%s) em %d ms" % [", ".join(vistos.keys()), ms])
	var ok_chao := true
	for j in range(0, 240, 7):
		for i in range(0, 240, 7):
			var pt2 := s.terreno.ponto_de(i + 0.5, j + 0.5)
			var bid := s.terreno.bioma_em(pt2.x, pt2.y)
			if s.terreno.tipo_em(pt2.x, pt2.y) != int(p.biomas[bid]["chao"]):
				ok_chao = false
	_ok(ok_chao, "o chão de cada casa é o do bioma dela")
	var arv := s.todas("arvore")
	var na_floresta := arv.filter(func(e: CowEntidade) -> bool: return s.terreno.bioma_em(e.props["posicao"].x, e.props["posicao"].z) == "floresta")
	_ok(nasc == arv.size() and (vistos.has("floresta") == (arv.size() > 0)) and na_floresta.size() == arv.size(), "a vegetação nasce só no bioma dela (%d árvores)" % arv.size())
	# duas regiões geradas separadas se encaixam e dão as mesmas árvores
	var sa := CowSim.new(p, 1)
	sa.terreno = CowTerreno.novo(32, 1.0)
	sa.terreno.canto = Vector2(0, 0)
	CowBioma.gerar(sa, Rect2(), 7)
	var sb := CowSim.new(p, 1)
	sb.terreno = CowTerreno.novo(32, 1.0)
	sb.terreno.canto = Vector2(32, 0)
	CowBioma.gerar(sb, Rect2(), 7)
	var sab := CowSim.new(p, 1)
	sab.terreno = CowTerreno.novo(64, 1.0)
	sab.terreno.canto = Vector2(0, 0)
	CowBioma.gerar(sab, Rect2(0, 0, 64, 32), 7)
	var pior := 0.0
	for z in 33:
		pior = maxf(pior, absf(sa.terreno.altura_em(32.0, z) - sb.terreno.altura_em(32.0, z)))
	var junta := sa.entidades.size() + sb.entidades.size()
	_ok(pior < 0.01 and junta == sab.entidades.size(), "regiões geradas separadas se encaixam (borda %.3f m) e têm as mesmas árvores (%d)" % [pior, junta])
	# o bioma de um lugar
	var g := CowGrafo.new()
	var pc := s.terreno.ponto_de(120.5, 120.5)
	var nb := g.novo_no("ter.bioma", {"ponto": Vector3(pc.x, 0, pc.y)})
	var r: Dictionary = s._calcular(CowQuadro.new(g, s.mundo), nb, s.meta(g, nb))
	_ok(str(r["bioma"]) == str(p.biomas[s.terreno.bioma_em(pc.x, pc.y)]["nome"]), "\"Bioma em\" diz o nome (%s)" % r["bioma"])
	# fatia leva o bioma
	var f := s.terreno.fatia(0, 0, 32)
	var t2 := CowTerreno.novo(32, 1.0)
	t2.por_fatia(f, 0, 0, 32)
	t2.canto = s.terreno.canto
	_ok(t2.bioma_em(s.terreno.canto.x + 5.5, s.terreno.canto.y + 5.5) == s.terreno.bioma_em(s.terreno.canto.x + 5.5, s.terreno.canto.y + 5.5), "um pedaço do chão leva o bioma junto")
	var tj := CowTerreno.de_json(s.terreno.para_json())
	_ok(tj.bioma_em(pc.x, pc.y) == s.terreno.bioma_em(pc.x, pc.y), "o bioma vai no arquivo do chão")
	# criaturas de noite, no bioma de quem a câmera segue
	var ss := CowSim.new(p, 3)
	ss.terreno = CowTerreno.novo(120, 1.0)
	CowBioma.pintar(p, ss.terreno, Vector3(0, 0, 0), 200.0, "campo")
	var h := ss.criar("heroi", {"posicao": Vector3(0, 0, 0)})
	ss.camera["seguir"] = h
	ss.tempo = 22.0 * 25.0  # 22 h
	for i in 6:
		CowBioma.povoar(ss)
	var lobos := ss.todas("lobo")
	_ok(lobos.size() == 2 and lobos.all(func(e: CowEntidade) -> bool: return (e.props["posicao"] as Vector3).length() >= 17.9 and e.props.get("do_bioma") == "campo"), "de noite, no campo, aparecem 2 lobos, longe da vista")
	ss.tempo += 10.0 * 25.0  # 8 h da manhã
	CowBioma.povoar(ss)
	_ok(ss.todas("lobo").is_empty(), "de dia os lobos da noite somem (estavam longe)")
	var nv := g.novo_no("ter.valor_bioma", {"ponto": Vector3(3, 0, 3), "propriedade": "perigo"})
	_ok(ss._calcular(CowQuadro.new(g, ss.mundo), nv, ss.meta(g, nv)).get("valor") == 3.0, "\"Valor do bioma\" lê uma propriedade sua do bioma")
	# Ao entrar num bioma
	CowBioma.pintar(p, ss.terreno, Vector3(30, 0, 0), 10.0, "deserto")
	var ge := CowGrafo.new()
	ge.id = "bioma_ev"
	var ne := ge.novo_no("ev.bioma")
	var nm := ge.novo_no("dado.mudar", {"propriedade": "onde"})
	ge.ligar(ne, "então", nm, ">")
	ge.ligar(ne, "bioma", nm, "valor")
	p.regras["bioma_ev"] = ge
	p.modelos["heroi"]["regras"] = ["bioma_ev"]
	var h2 := ss.criar("heroi", {"posicao": Vector3(0, 0, 0)})
	ss.avancar(0.0)
	ss.mudar(h2, "posicao", Vector3(30, 0, 0))
	ss.avancar(0.0)
	_ok(h2.props.get("onde") == "Deserto", "\"Ao entrar num bioma\" avisa quando anda para o deserto")
	# projeto salva os biomas
	var pasta := ProjectSettings.globalize_path("user://teste_biomas")
	p.salvar(pasta)
	var p2 := CowProjeto.abrir(pasta)
	_ok(p2.biomas.size() == 5 and (p2.biomas["campo"]["criaturas"] as Array).size() == 1, "os biomas vão junto com o projeto")
	# luz e ar: o do bioma de quem a câmera segue, devagar; as regras mudam e voltam; vai no save
	var sar := CowSim.new(p, 5)
	sar.terreno = CowTerreno.novo(80, 1.0)
	CowBioma.pintar(p, sar.terreno, Vector3(0, 0, 0), 200.0, "campo")
	CowBioma.pintar(p, sar.terreno, Vector3(25, 0, 0), 8.0, "deserto")
	var har := sar.criar("heroi", {"posicao": Vector3(0, 0, 0)})
	sar.camera["seguir"] = har
	sar.avancar(0.1)
	_ok(is_equal_approx(float(sar.ar["forca"]), 0.0), "no campo a luz é a normal")
	sar.mudar(har, "posicao", Vector3(25, 0, 0))
	sar.avancar(0.6)
	var meio_f := float(sar.ar["forca"])
	for i in 40:
		sar.avancar(0.1)
	_ok(meio_f > 0.0 and meio_f < 0.3 and is_equal_approx(float(sar.ar["forca"]), 0.3) and (sar.ar["cor"] as Color).is_equal_approx(Color("#ffd9a0")), "no deserto a luz fica amarela devagar (%.2f no meio)" % meio_f)
	var gl := CowGrafo.new()
	gl.id = "luz_teste"
	var nl := gl.novo_no("fx.luz_ar", {"cor da luz": "#4060ff", "força": 0.8, "névoa": 0.5, "segundos": 0.0})
	sar._correr(CowQuadro.new(gl, sar.mundo), nl)
	sar.avancar(0.1)
	_ok(is_equal_approx(float(sar.ar["forca"]), 0.8) and is_equal_approx(float(sar.ar["nevoa"]), 0.5), "\"Luz e ar\" das regras manda (em 0 segundos, na hora)")
	var foto_ar := CowSalvar.foto(sar)
	var sbr := CowSim.new(p, 5)
	CowSalvar.aplicar(sbr, foto_ar)
	_ok(is_equal_approx(float(sbr.ar_regra.get("luz_forca", 0.0)), 0.8), "a luz das regras vai no save")
	sar._correr(CowQuadro.new(gl, sar.mundo), gl.novo_no("fx.luz_bioma", {"segundos": 1.0}))
	for i in 12:
		sar.avancar(0.1)
	_ok(is_equal_approx(float(sar.ar["forca"]), 0.3), "\"Voltar à luz do bioma\" volta à do deserto")



## Interfaces: recortes (o pincel grava em partes, cada uma com a caixa dela; cliques só na parte que
## aparece), efeitos dentro das telas, "Deslocar elemento" (devagar, vai no save) e os problemas novos.
func _teste_recortes_e_efeitos_ui() -> void:
	var pc := CowPincelTelas.new()
	pc.comecar(true)
	pc.draw_rect(Rect2(0, 0, 10, 10), Color.RED)
	pc.cortar(Rect2(100, 100, 200, 100))
	pc.draw_rect(Rect2(90, 90, 50, 50), Color.BLUE)
	pc.cortar(Rect2(250, 150, 200, 200))
	var dentro_dois: Variant = pc.corte()
	pc.fim_corte()
	pc.fim_corte()
	pc.draw_rect(Rect2(0, 0, 5, 5), Color.GREEN)
	_ok(pc.partes.size() == 5 and pc.partes[1]["corte"] == Rect2(100, 100, 200, 100) and (pc.partes[1]["cmds"] as Array).size() == 1 and pc.partes[4]["corte"] == null and (pc.partes[4]["cmds"] as Array).size() == 1, "o pincel grava em partes, na ordem, cada uma com o seu recorte")
	_ok(dentro_dois == Rect2(250, 150, 50, 50), "recorte dentro de recorte fica só com o que os dois têm")
	pc.comecar(true)
	pc.cortar(Rect2(100, 100, 200, 100))
	_ok(pc.no_corte(Rect2(250, 150, 100, 100)) == Rect2(250, 150, 50, 50) and not pc.no_corte(Rect2(0, 0, 50, 50)).has_area(), "o clique fica só na parte que aparece (fora do recorte não clica)")
	var dono := Control.new()
	dono.size = Vector2(800, 600)
	var folhas: Array = []
	pc.draw_rect(Rect2(120, 120, 10, 10), Color.BLUE)
	pc.fim_corte()
	pc.espalhar(dono, folhas)
	var vis := folhas.filter(func(f: Control) -> bool: return f.visible)
	_ok(vis.size() == 1 and (vis[0] as Control).clip_contents and (vis[0] as Control).position == Vector2(100, 100) and (vis[0] as Control).size == Vector2(200, 100), "a folha do recorte fica na caixa dele e corta o que passa da borda")
	dono.free()
	var pd := CowPincelTelas.new()
	pd.comecar(false)
	_ok(pd.partes.is_empty(), "sem recortes nada é gravado (desenha direto, como antes)")
	# efeito dentro da tela
	var fogo := CowEfeito.novo("fogo_ui", "Fogo da tela", "Fogo")
	var fx := CowParticulasTela.new(fogo)
	for i in 20:
		fx.passo(0.05)
	_ok(fx.vivas() > 5 and not fx.acabou(), "o fogo roda dentro da tela (%d letras vivas)" % fx.vivas())
	var bum := CowParticulasTela.new(CowEfeito.novo("bum", "Estouro", "Explosão"))
	for i in 60:
		bum.passo(0.05)
	_ok(bum.acabou(), "um efeito com duração acaba (a explosão)")
	# deslocar elemento
	var p := CowExemplos.projeto()
	var t := CowTela.nova("lista", "Lista")
	t["elementos"] = [{"id": "janela", "tipo": "painel", "tam": [300, 200], "pos": [100, 100], "ancora": "topo_esq"},
		{"id": "itens", "tipo": "texto", "tam": [300, 600], "pos": [100, 100], "ancora": "topo_esq", "dentro": "janela"},
		{"id": "brilho", "tipo": "efeito", "tam": [100, 100], "pos": [0, 0], "ancora": "topo_esq", "efeito": "nada", "dentro": "sumiu"}]
	p.telas["lista"] = t
	var sm := CowSim.new(p, 1)
	var g := CowGrafo.new()
	var nd := g.novo_no("ui.deslocar", {"tela": "Lista", "elemento": "itens", "y": -200.0, "segundos": 1.0})
	sm._correr(CowQuadro.new(g, sm.mundo), nd)
	sm.avancar(0.5)
	var meio := sm.desloc_ui("lista", "itens")
	sm.avancar(0.6)
	_ok(meio.y < -100.0 and meio.y > -200.0 and _perto(sm.desloc_ui("lista", "itens").y, -200.0), "\"Deslocar elemento\" rola devagar (%.0f no meio, -200 no fim)" % meio.y)
	var n2 := g.novo_no("ui.deslocar", {"tela": "Lista", "elemento": "itens", "y": -50.0, "somar": true})
	sm._correr(CowQuadro.new(g, sm.mundo), n2)
	_ok(_perto(sm.desloc_ui("lista", "itens").y, -250.0), "\"somar\" anda a partir de onde está")
	var sm2 := CowSim.new(p, 1)
	CowSalvar.aplicar(sm2, CowSalvar.foto(sm))
	_ok(_perto(sm2.desloc_ui("lista", "itens").y, -250.0), "o deslocamento vai no save")
	var probs: Array = CowTela.problemas(p, t).map(func(x: Array) -> String: return x[1])
	_ok(probs.any(func(x: String) -> bool: return x.contains("recortado pela caixa de \"sumiu\"")) and probs.any(func(x: String) -> bool: return x.contains("não tem efeito")), "problemas: recorte por um elemento que não existe e efeito vazio")
	_ok(not probs.any(func(x: String) -> bool: return x.contains("\"janela\"")), "o recorte pela janela que existe não é problema")


## Climas: sorteio pela chance do bioma (ou do Mundo), troca quando acaba ou quando o lugar não tem
## aquele clima, "Mudar clima" (fica mesmo onde não acontece), "Ao mudar o clima", luz e ar com o clima
## por cima do bioma, save e biblioteca (o bioma leva os climas dele).
func _teste_climas() -> void:
	var p := CowExemplos.projeto()
	for b: Dictionary in CowBioma.exemplos():
		p.biomas[b["id"]] = b
	for c: Dictionary in CowClima.exemplos():
		p.climas[c["id"]] = c
	p.biomas["campo"]["climas"] = [{"clima": "", "chance": 0.0}, {"clima": "Chuva", "chance": 1.0}]
	p.biomas["deserto"]["climas"] = [{"clima": "", "chance": 1.0}]
	var s := CowSim.new(p, 9)
	s.terreno = CowTerreno.novo(80, 1.0)
	CowBioma.pintar(p, s.terreno, Vector3(0, 0, 0), 200.0, "campo")
	CowBioma.pintar(p, s.terreno, Vector3(25, 0, 0), 8.0, "deserto")
	var h := s.criar("heroi", {"posicao": Vector3(0, 0, 0)})
	s.camera["seguir"] = h
	var g := CowGrafo.new()
	g.id = "clima_ev"
	var ne := g.novo_no("ev.clima")
	var nm := g.novo_no("dado.mudar", {"propriedade": "clima_visto"})
	g.ligar(ne, "então", nm, ">")
	g.ligar(ne, "clima", nm, "valor")
	p.regras["clima_ev"] = g
	p.modelos["heroi"]["regras"] = ["clima_ev"]
	var h2 := s.criar("heroi", {"posicao": Vector3(0, 0, 0)})
	s.avancar(1.1)
	_ok(s.clima == "chuva" and s.clima_ate > s.tempo, "no campo (só chuva na lista) começa a chover")
	_ok(h2.props.get("clima_visto") == "Chuva", "\"Ao mudar o clima\" avisa (Chuva)")
	for i in 100:
		s.avancar(0.1)
	_ok(s.ar.get("efeito") == "Chuva" and _perto(s.ar["nevoa"], 0.25), "a luz e o ar ficam os da chuva (névoa, efeito no ar)")
	s.mudar(h, "posicao", Vector3(25, 0, 0))
	s.avancar(1.1)
	_ok(s.clima == "", "no deserto (sem chuva na lista) a chuva para")
	_ok(_perto(s.clima_ate - s.tempo, 0.0, 6.0 * 25.0) and s.clima_ate - s.tempo >= 2.0 * 25.0 - 2.0, "o tempo limpo dura de 2 a 6 horas")
	var gm := CowGrafo.new()
	var nc := gm.novo_no("fx.clima", {"clima": "Neblina", "horas": 2.0})
	s._correr(CowQuadro.new(gm, s.mundo), nc)
	s.avancar(1.1)
	_ok(s.clima == "neblina" and s.clima_regra and _perto(s.clima_ate - s.tempo, 50.0, 1.5), "\"Mudar clima\" manda por 2 horas, mesmo no deserto")
	var na := gm.novo_no("fx.clima_agora")
	var r: Dictionary = s._calcular(CowQuadro.new(gm, s.mundo), na, s.meta(gm, na))
	_ok(r.get("clima") == "Neblina" and float(r.get("horas")) > 1.9, "\"Clima agora\" diz o nome e as horas que faltam")
	var s2 := CowSim.new(p, 9)
	CowSalvar.aplicar(s2, CowSalvar.foto(s))
	_ok(s2.clima == "neblina" and s2.clima_regra, "o clima vai no save")
	var j := CowClima.juntar(p.biomas["deserto"], p.climas["tempestade"])
	_ok(j["luz"] == "#5a6680" and j["efeito_ar"] == "Chuva" and _perto(float(j["nevoa"]), 0.35), "clima por cima do bioma: a luz e a névoa da tempestade")
	var j2 := CowClima.juntar(p.biomas["neve"], p.climas["chuva"])
	_ok(_perto(float(j2["nevoa"]), 0.25) and j2["nevoa_cor"] == "#7d8a99", "a névoa maior ganha")
	# biblioteca: o bioma leva os climas e o efeito do clima
	p.efeitos["chuva"] = CowEfeito.novo("chuva", "Chuva", "Chuva")
	var pac := CowBiblioteca.pacote(p, [["bioma", "campo"]], "Campo chuvoso")
	_ok((pac["recursos"] as Dictionary).has("clima") and (pac["recursos"]["clima"] as Dictionary).has("chuva") and (pac["recursos"].get("efeito", {}) as Dictionary).has("chuva"), "a biblioteca leva o bioma com o clima e o efeito dele")
	var dest := CowProjeto.new()
	dest.climas["chuva"] = CowClima.novo("chuva", "Chuva")
	CowBiblioteca.importar(dest, pac, false, true)
	var cl_novo: String = str(dest.biomas["campo"]["climas"][1]["clima"])
	_ok(dest.climas.size() == 2 and cl_novo == "Chuva (2)", "trazer com outro nome: o bioma passa a apontar para o clima renomeado (%s)" % cl_novo)


## Itens: guardar com pilhas, casas e peso; tirar; contar; pesar; passar entre entidades; dividir pilha;
## ordenar; filtrar; receitas (ter e gastar); e as caixinhas por cima.
func _teste_itens() -> void:
	var p := CowExemplos.projeto()
	var s := CowSim.new(p, 1)
	var madeira := {"nome": "Madeira", "peso": 2.0, "categoria": "material"}
	var r := CowItens.guardar(s, [], madeira, 150.0, 64.0, 2.0)
	_ok(r["lista"].size() == 2 and _perto(r["guardou"], 128.0) and _perto(r["sobrou"], 22.0), "guardar: pilhas de 64 em 2 casas (128 guardadas, 22 sobram)")
	var r2 := CowItens.guardar(s, [], madeira, 10.0, 99.0, 0.0, 9.0)
	_ok(_perto(r2["guardou"], 4.0) and _perto(r2["sobrou"], 6.0), "guardar: o peso máximo (9) deixa entrar 4 madeiras de peso 2")
	var l: Array = CowItens.guardar(s, [], madeira, 30.0, 20.0)["lista"]
	l = CowItens.guardar(s, l, {"nome": "Espada", "peso": 5.0, "categoria": "arma", "valor": 80.0}, 1.0)["lista"]
	l = CowItens.guardar(s, l, {"nome": "Maçã", "peso": 0.2, "categoria": "comida", "valor": 2.0}, 5.0)["lista"]
	_ok(_perto(CowItens.quantos(s, l, "madeira"), 30.0) and l.size() == 4, "quantos tem (somando as pilhas, sem ligar para maiúscula)")
	_ok(_perto(CowItens.peso(s, l), 30.0 * 2.0 + 5.0 + 1.0), "peso da lista")
	var t := CowItens.tirar(s, l, "Madeira", 25.0)
	_ok(_perto(t["tirou"], 25.0) and _perto(CowItens.quantos(s, t["lista"], "Madeira"), 5.0) and t["lista"].size() == 3, "tirar das últimas pilhas; a pilha vazia some")
	var d := CowItens.dividir(l, 1, 8.0)
	_ok(d.size() == 5 and _perto(CowItens.qtd_de(d[0]), 12.0) and _perto(CowItens.qtd_de(d[4]), 8.0), "dividir a pilha (20 vira 12 e 8)")
	var o := CowItens.ordenar(s, l, "valor", true)
	_ok(CowItens.nome_de(s, o[0]) == "Espada", "ordenar pelo valor, do maior")
	_ok(CowItens.filtrar(s, l, "categoria", "=", "material").size() == 2 and CowItens.filtrar(s, l, "peso", "<", 1.0).size() == 1, "filtrar por categoria e por peso")
	_ok(CowItens.falta(s, l, "Madeira x10, Maçã x2") == "" and CowItens.falta(s, l, "Madeira x40, Ferro") == "Madeira x10, Ferro x1", "receita em texto: tem tudo, ou diz o que falta")
	_ok(CowItens.falta(s, l, [{"nome": "Espada", "quantidade": 1.0}]) == "", "receita como linhas de banco de dados")
	# caixinhas
	var h := s.criar("heroi", {"posicao": Vector3.ZERO})
	var bau := s.criar("heroi", {"posicao": Vector3(2, 0, 0)})
	s.mudar(bau, "inventario", CowItens.guardar(s, [], madeira, 12.0)["lista"])
	var g := CowGrafo.new()
	var np := g.novo_no("it.passar", {"de": bau, "para": h, "nome": "Madeira", "quantidade": 10.0, "peso máximo": 14.0})
	var q := CowQuadro.new(g, h)
	s._correr(q, np)
	_ok(_perto(CowItens.quantos(s, s.ler(h, "inventario"), "Madeira"), 7.0) and _perto(CowItens.quantos(s, s.ler(bau, "inventario"), "Madeira"), 5.0), "passar do baú: só o que cabe no peso (7 de 10); o resto fica no baú")
	var ng := g.novo_no("it.gastar", {"receita": "Madeira x4"})
	s._correr(CowQuadro.new(g, h), ng)
	_ok(_perto(CowItens.quantos(s, s.ler(h, "inventario"), "Madeira"), 3.0), "gastar ingredientes tira a receita")
	var ng2 := g.novo_no("it.gastar", {"receita": "Madeira x4"})
	s._correr(CowQuadro.new(g, h), ng2)
	_ok(_perto(CowItens.quantos(s, s.ler(h, "inventario"), "Madeira"), 3.0), "sem ingredientes, não tira nada")


## Interações das telas: atalho, clique direito, duplo, segurar, passar o mouse (e a dica), foco pelo
## teclado (setas, Enter), cancelar (fecha a tela e avisa) e a rodinha rolando o que está recortado.
func _teste_interacoes_ui() -> void:
	var p := CowExemplos.projeto()
	var vistos: Array = []
	for nome: String in ["um", "dois", "duplo", "seg", "passou", "cancelar"]:
		var g := CowGrafo.new()
		g.id = "ui_" + nome
		var ne := g.novo_no("ev.receber", {"evento": nome})
		var nm := g.novo_no("dado.somar", {"propriedade": "n_" + nome, "quanto": 1.0})
		g.ligar(ne, "então", nm, ">")
		p.regras[g.id] = g
		(p.modelos[CowProjeto.MUNDO]["regras"] as Array).append(g.id)
	var t := CowTela.nova("menu_ui", "Menu")
	t["bloqueia"] = true
	var b1 := CowTela.elemento("botao", "b1")
	b1["pos"] = [100.0, 100.0]
	b1["clique"] = {"acao": "evento", "alvo": "um"}
	b1["tecla"] = "M"
	b1["dica"] = "Abre o mapa"
	var b2 := CowTela.elemento("botao", "b2")
	b2["pos"] = [100.0, 300.0]
	b2["clique_direito"] = {"acao": "evento", "alvo": "dois"}
	b2["clique_duplo"] = {"acao": "evento", "alvo": "duplo"}
	b2["segurar"] = {"acao": "evento", "alvo": "seg", "segundos": 0.5}
	b2["passar"] = {"acao": "evento", "alvo": "passou"}
	var jan := CowTela.elemento("painel", "janela")
	jan["pos"] = [600.0, 100.0]
	jan["tam"] = [300.0, 200.0]
	var lista := CowTela.elemento("texto", "lista")
	lista["pos"] = [600.0, 100.0]
	lista["tam"] = [300.0, 800.0]
	lista["dentro"] = "janela"
	t["elementos"] = [b1, b2, jan, lista]
	p.telas["menu_ui"] = t
	var s := CowSim.new(p, 1)
	s.telas_abertas["menu_ui"] = true
	var tj := CowTelasJogo.new()
	tj.sim = s
	tj.size = Vector2(1920, 1080)
	var desenhar := func() -> void:
		tj._g.alvo = tj
		tj._g.comecar(true)
		tj._relogio = Time.get_ticks_msec() / 1000.0
		tj._desenhar_tudo()
	desenhar.call()
	_ok(tj._alvos.size() == 2, "só os elementos com interação viram alvos (%d)" % tj._alvos.size())
	var k := InputEventKey.new()
	k.keycode = KEY_M
	k.pressed = true
	_ok(tj.tecla(k), "a tecla de atalho é usada pela tela")
	var dir := InputEventMouseButton.new()
	dir.button_index = MOUSE_BUTTON_RIGHT
	dir.pressed = true
	dir.position = Vector2(150, 320)
	tj._gui_input(dir)
	var duplo := InputEventMouseButton.new()
	duplo.button_index = MOUSE_BUTTON_LEFT
	duplo.pressed = true
	duplo.double_click = true
	duplo.position = Vector2(150, 320)
	tj._gui_input(duplo)
	s.avancar(0.0)
	var m := s.mundo
	_ok(_perto(m.props.get("n_um", 0.0), 1.0) and _perto(m.props.get("n_dois", 0.0), 1.0) and _perto(m.props.get("n_duplo", 0.0), 1.0), "atalho, clique direito e clique duplo avisam os eventos deles")
	# passar o mouse e segurar
	tj._mouse = Vector2(150, 320)
	tj._passo_interacoes()
	tj._segurar = {"alvo": tj._alvo_em(tj._mouse), "desde": tj._relogio - 1.0}
	tj._passo_interacoes()
	s.avancar(0.0)
	_ok(_perto(m.props.get("n_passou", 0.0), 1.0) and _perto(m.props.get("n_seg", 0.0), 1.0), "passar o mouse avisa uma vez; segurar avisa depois do tempo")
	tj._mouse = Vector2(150, 120)
	tj._passo_interacoes()
	tj._sob_desde -= 1.0
	desenhar.call()
	var achou_dica := false
	for parte: Dictionary in tj._g.partes:
		for c: Array in parte["cmds"]:
			if c[0] == &"draw_string" and str(c[1][2]) == "Abre o mapa":
				achou_dica = true
	_ok(achou_dica, "a dica aparece depois de parar o mouse em cima")
	# foco pelo teclado
	var baixo := InputEventKey.new()
	baixo.keycode = KEY_DOWN
	baixo.pressed = true
	tj._foco = ""
	tj.tecla(baixo)
	var primeiro := tj._foco
	tj.tecla(baixo)
	_ok(primeiro.contains("b1") and tj._foco.contains("b2"), "as setas levam o foco de um botão para o de baixo")
	var enter := InputEventKey.new()
	enter.keycode = KEY_UP
	enter.pressed = true
	tj.tecla(enter)
	enter.keycode = KEY_ENTER
	tj.tecla(enter)
	s.avancar(0.0)
	_ok(_perto(m.props.get("n_um", 0.0), 2.0), "Enter confirma o botão com foco")
	# rolar o recortado
	var roda := InputEventMouseButton.new()
	roda.button_index = MOUSE_BUTTON_WHEEL_DOWN
	roda.pressed = true
	roda.position = Vector2(700, 200)
	for i in 20:
		tj._gui_input(roda)
	_ok(_perto(s.desloc_ui("menu_ui", "lista").y, -600.0), "a rodinha rola a lista até o fim dela (-600), não além")
	roda.button_index = MOUSE_BUTTON_WHEEL_UP
	for i in 20:
		tj._gui_input(roda)
	_ok(_perto(s.desloc_ui("menu_ui", "lista").y, 0.0), "e volta até o começo, não além")
	# cancelar
	var bk := InputEventKey.new()
	bk.keycode = KEY_BACKSPACE
	bk.pressed = true
	tj.tecla(bk)
	s.avancar(0.0)
	_ok(not s.telas_abertas.has("menu_ui") and _perto(m.props.get("n_cancelar", 0.0), 1.0), "cancelar fecha a tela que bloqueia e avisa \"cancelar\"")
	tj.free()


## Combos: a sequência na ordem, com tempo máximo entre as teclas; outras teclas no meio não atrapalham;
## consumir faz o combo não valer de novo.
func _teste_combos() -> void:
	var p := CowExemplos.projeto()
	var s := CowSim.new(p, 1)
	s.tecla("J")
	s.avancar(0.2)
	s.tecla("W")
	s.tecla("J")
	s.avancar(0.2)
	s.tecla("K")
	_ok(s.combo(["J", "J", "K"], 0.5, false), "J, J, K com outra tecla (W) no meio vale")
	_ok(not s.combo(["J", "K", "K"], 0.5, false), "sequência diferente não vale")
	s.avancar(0.6)
	_ok(not s.combo(["J", "J", "K"], 0.5, false), "depois do tempo não vale mais")
	s.tecla("J")
	s.avancar(0.7)
	s.tecla("J")
	s.tecla("K")
	_ok(not s.combo(["J", "J", "K"], 0.5, false), "um intervalo grande no meio quebra o combo")
	s.tecla("J")
	s.tecla("J")
	s.tecla("K")
	var g := CowGrafo.new()
	var n := g.novo_no("jog.combo", {"sequência": "j, j, k", "segundos": 0.5})
	var r: Variant = s._calcular(CowQuadro.new(g, s.mundo), n, s.meta(g, n)).get("sim")
	_ok(r == true and not s.combo(["J", "J", "K"], 0.5), "a caixinha Combo vale uma vez (consome)")
	# o poder rápido com combo
	var conf := CowPoder.novo("Golpe triplo")
	conf["tipo"] = "circulo"
	conf["dono"] = "Herói"
	conf["tecla"] = "j, j, k"
	var pid := CowPoder.criar(p, conf)
	var rt := str(p.poderes[pid]["ids"].get("regra_tecla", ""))
	var gr: CowGrafo = p.regras.get(rt)
	var ops_r: Array = gr.nos.values().map(func(no: Dictionary) -> String: return str(no["op"])) if gr else []
	var ev_k: Array = gr.nos.values().filter(func(no: Dictionary) -> bool: return no["op"] == "ev.tecla") if gr else []
	_ok(ops_r.has("jog.combo") and ops_r.has("ctl.se") and ev_k.size() == 1 and ev_k[0]["v"]["tecla"] == "K", "poder com combo: a regra escuta K e confere J, J, K")


## Conversa entre NPCs: falas em balões em cima de quem fala, andando sozinhas; a segunda escolhe uma
## resposta; no fim avisa "fim da conversa".
func _teste_conversa_entre_npcs() -> void:
	var p := CowExemplos.projeto()
	var c := CowConversa.nova("fofoca", "Fofoca")
	c["falas"]["f1"] = CowConversa.fala("f1", "npc", "Viu o dragão?")
	c["falas"]["f1"]["respostas"] = [CowConversa.resposta("Vi sim!", "f2")]
	c["falas"]["f2"] = CowConversa.fala("f2", "npc", "Que medo.")
	p.conversas["fofoca"] = c
	var s := CowSim.new(p, 1)
	var a := s.criar("heroi", {"posicao": Vector3.ZERO}, "Ana")
	var b := s.criar("heroi", {"posicao": Vector3(1, 0, 0)}, "Beto")
	var g := CowGrafo.new()
	var n := g.novo_no("conv.entre", {"conversa": "Fofoca", "primeira": a, "segunda": b})
	s._correr(CowQuadro.new(g, s.mundo), n)
	_ok(s.baloes.size() == 1 and s.baloes[0]["ent"] == a and s.baloes[0]["texto"] == "Viu o dragão?", "a primeira fala aparece num balão em cima de Ana")
	var falas: Array = []
	for i in 120:
		s.avancar(0.1)
		for bl: Dictionary in s.baloes:
			var linha := "%s: %s" % [(bl["ent"] as CowEntidade).nome, bl["texto"]]
			if not falas.has(linha):
				falas.append(linha)
	_ok(falas == ["Ana: Viu o dragão?", "Beto: Vi sim!", "Ana: Que medo."], "anda sozinha: Beto responde e Ana continua (%s)" % ", ".join(falas))
	_ok(s.conversas_npc.is_empty(), "no fim a conversa sai da lista")


## Construção pelo jogador: ponto na grade, pontos de conexão (encaixes "conexão..." do esqueleto) e a
## prévia de construção.
func _teste_construcao_jogador() -> void:
	var p := CowExemplos.projeto()
	var m := Modelo.new()
	m.vox = 0.1
	for x in 30:
		for y in 12:
			for z in 3:
				m.cubos[Vector3i(x, y, z)] = 70
	var cam := OS.get_user_data_dir().path_join("teste_conexoes/muro_t.cubos")
	DirAccess.make_dir_recursive_absolute(cam.get_base_dir())
	m.salvar(cam)
	p.pecas["muro_t"] = cam
	p.esqueletos["muro_t"] = {"partes": [{"nome": CowEsqueleto.RAIZ, "pai": "", "pivo": [15.0, 0.0, 1.5]}], "cubos": {},
		"encaixes": [{"nome": "Conexão A", "parte": CowEsqueleto.RAIZ, "pos": [0.0, 6.0, 1.5]}, {"nome": "conexao b", "parte": CowEsqueleto.RAIZ, "pos": [30.0, 6.0, 1.5]},
			{"nome": "mão", "parte": CowEsqueleto.RAIZ, "pos": [15.0, 6.0, 1.5]}]}
	var md := CowProjeto.novo_modelo_vazio("muro_t", "Muro")
	md["aparencia"] = "muro_t"
	p.modelos["muro_t"] = md
	_ok(CowConstrucao.conexoes(p, "muro_t").size() == 2, "só os encaixes \"conexão...\" são pontos de conexão (com ou sem acento)")
	var s := CowSim.new(p, 1)
	s.terreno = CowTerreno.novo(32, 1.0)
	s.criar("muro_t", {"posicao": Vector3.ZERO, "giro": 0.0})
	var g := CowGrafo.new()
	var nc := g.novo_no("con.conectar", {"modelo": "Muro", "ponto": Vector3(3.3, 0, 0.6), "giro": 0.0})
	var r: Dictionary = s._calcular(CowQuadro.new(g, s.mundo), nc, s.meta(g, nc))
	_ok(r.get("achou") == true and (r["ponto"] as Vector3).is_equal_approx(Vector3(3, 0, 0)), "\"Ponto de conexão\" gruda a peça nova ponta com ponta (%s)" % str(r.get("ponto")))
	var nl := g.novo_no("con.conectar", {"modelo": "Muro", "ponto": Vector3(9, 0, 9), "giro": 0.0})
	var r2: Dictionary = s._calcular(CowQuadro.new(g, s.mundo), nl, s.meta(g, nl))
	_ok(r2.get("achou") == false and (r2["ponto"] as Vector3).is_equal_approx(Vector3(9, 0, 9)), "longe de outra peça: devolve o próprio ponto")
	var ng := g.novo_no("con.grade", {"ponto": Vector3(2.34, 0, -1.6), "grade": 0.5})
	_ok((s._calcular(CowQuadro.new(g, s.mundo), ng, s.meta(g, ng)).get("ponto") as Vector3).is_equal_approx(Vector3(2.5, 0, -1.5)), "ponto na grade de meio metro")
	var np := g.novo_no("con.previa", {"modelo": "Muro", "ponto": Vector3(3, 0, 0), "giro": 90.0, "pode": false})
	s._correr(CowQuadro.new(g, s.mundo), np)
	_ok(s.previa_construcao.get("modelo") == "muro_t" and s.previa_construcao.get("pode") == false, "a prévia de construção fica guardada para a vista")
	var nv := g.novo_no("con.previa", {"modelo": ""})
	s._correr(CowQuadro.new(g, s.mundo), nv)
	_ok(s.previa_construcao.is_empty(), "modelo vazio tira a prévia")


## Líquidos: a camada no chão (pintar, ler, pedaços, janela que anda, arquivo), a cor deles no chão,
## os parâmetros dos shaders e as caixinhas.
func _teste_liquidos() -> void:
	var p := CowExemplos.projeto()
	for l: Dictionary in CowLiquido.exemplos():
		p.liquidos[l["id"]] = l
	CowLiquido.publicar(p)
	var t := CowTerreno.novo(40, 1.0)
	t.pintar(Vector3(5, 0, 5), 3.0, CowTerreno.AGUA, "lava")
	t.pintar(Vector3(-8, 0, -8), 2.0, CowTerreno.AGUA)
	_ok(t.liquido_em(5, 5) == "lava" and t.liquido_em(-8, -8) == "" and t.tipo_em(-8, -8) == CowTerreno.AGUA and t.liquido_em(0, 0) == "", "pintar lava e água comum; fora da água não há líquido")
	var tj := CowTerreno.de_json(t.para_json())
	_ok(tj.liquido_em(5, 5) == "lava", "o líquido vai no arquivo do chão")
	var pedaco := t.fatia(20, 20, 10)
	var t2 := CowTerreno.novo(40, 1.0)
	t2.por_fatia(pedaco, 20, 20, 10)
	_ok(t2.liquido_em(5, 5) == "lava", "um pedaço do chão leva o líquido junto")
	var t3 := CowTerreno.de_json(t.para_json())
	t3.deslocar(t3.canto + Vector2(4, 0))
	_ok(t3.liquido_em(5, 5) == "lava", "a janela do chão anda e o líquido continua no lugar")
	var m := t.malha_pedaco(0, 0, 40, 40)
	var uvs: PackedVector2Array = m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	_ok(uvs.has(Vector2(14, 17)) and uvs.has(Vector2(14, 25)), "no chão a lava tem a cor dela (laranja) e a água comum continua azul")
	var par := CowLiquido.parametros(p)
	_ok(_perto(par["brilho"][17], 0.9) and (par["correnteza"][24] as Vector2).is_equal_approx(Vector2(1.2, 0)) and _perto(par["reflexo"][25], 1.0), "parâmetros por cor: a lava brilha, o rio corre, a água comum fica como sempre")
	var s := CowSim.new(p, 1)
	s.terreno = t
	var g := CowGrafo.new()
	var nl := g.novo_no("ter.liquido", {"ponto": Vector3(5, 0, 5)})
	var nv := g.novo_no("ter.valor_liquido", {"ponto": Vector3(5, 0, 5), "propriedade": "dano"})
	var na := g.novo_no("ter.liquido", {"ponto": Vector3(-8, 0, -8)})
	_ok(s._calcular(CowQuadro.new(g, s.mundo), nl, s.meta(g, nl)).get("líquido") == "Lava" and s._calcular(CowQuadro.new(g, s.mundo), na, s.meta(g, na)).get("líquido") == "Água", "\"Líquido em\": Lava, e Água na água comum")
	_ok(_perto(s._calcular(CowQuadro.new(g, s.mundo), nv, s.meta(g, nv)).get("valor"), 20.0), "\"Valor do líquido\" lê o dano da lava")
	var np := g.novo_no("ter.pintar_liquido", {"ponto": Vector3(0, 0, 0), "raio": 2.0, "líquido": "Pântano"})
	s._correr(CowQuadro.new(g, s.mundo), np)
	_ok(t.liquido_em(0, 0) == "pantano" and t.tipo_em(0, 0) == CowTerreno.AGUA, "\"Pintar líquido\" põe pântano (e água no chão)")
	var pasta := ProjectSettings.globalize_path("user://teste_liquidos")
	p.salvar(pasta)
	_ok(CowProjeto.abrir(pasta).liquidos.size() == 4, "os líquidos vão junto com o projeto")


## Formas para o que o chão de alturas não faz: rocha irregular, ilha flutuante (larga em cima, ponta
## embaixo) e túnel (arco aberto de um lado ao outro, para cavernas e pontes).
func _teste_formas_terreno() -> void:
	var m := Modelo.new()
	var n := m.forma("tunel", Vector3i(0, 0, 0), Vector3i(20, 16, 20), 70)
	var meio_vazio := not m.cubos.has(Vector3i(0, 2, 0)) and not m.cubos.has(Vector3i(-9, 2, 0)) and not m.cubos.has(Vector3i(9, 2, 0))
	_ok(n > 0 and meio_vazio and m.cubos.has(Vector3i(0, 15, 0)) and m.cubos.has(Vector3i(0, 2, -9)), "túnel: dá para passar de um lado ao outro, com teto e paredes")
	var ilha := Modelo.new()
	ilha.forma("ilha", Vector3i(0, 0, 0), Vector3i(30, 20, 30), 70)
	var em_cima := ilha.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 14).size()
	var embaixo := ilha.cubos.keys().filter(func(c: Vector3i) -> bool: return c.y == 2).size()
	_ok(em_cima > embaixo * 3 and embaixo > 0, "ilha flutuante: larga em cima (%d) e ponta embaixo (%d)" % [em_cima, embaixo])
	var r1 := Modelo.new()
	var r2 := Modelo.new()
	r1.forma("rocha", Vector3i(0, 0, 0), Vector3i(16, 16, 16), 70)
	r2.forma("rocha", Vector3i(0, 0, 0), Vector3i(16, 16, 16), 70)
	var bola := Modelo.new()
	bola.forma("bola", Vector3i(0, 0, 0), Vector3i(16, 16, 16), 70)
	_ok(r1.cubos.size() == r2.cubos.size() and r1.cubos.size() != bola.cubos.size(), "rocha: irregular (diferente da bola) e sempre igual")


## Toda caixinha aparece em algum grupo de "O que você quer fazer?" (e os grupos só citam caixinhas que existem).
func _teste_toda_caixinha_tem_grupo() -> void:
	var nos_grupos := {}
	for g: Array in CowBusca.GRUPOS:
		for op: String in g[2]:
			nos_grupos[op] = true
	var sem: Array = CowOps.lista().keys().filter(func(op: String) -> bool: return not nos_grupos.has(op))
	var inventadas: Array = nos_grupos.keys().filter(func(op: String) -> bool: return not CowOps.lista().has(op))
	_ok(sem.is_empty(), "toda caixinha tem um grupo por intenção%s" % ("" if sem.is_empty() else " (faltam: " + ", ".join(sem) + ")"))
	_ok(inventadas.is_empty(), "os grupos só citam caixinhas que existem%s" % ("" if inventadas.is_empty() else " (" + ", ".join(inventadas) + ")"))
	var nas_palavras: Array = []
	for k: String in CowBusca.INTENCOES:
		for op2: String in CowBusca.INTENCOES[k]:
			if not CowOps.lista().has(op2):
				nas_palavras.append(op2)
	_ok(nas_palavras.is_empty(), "as palavras só levam a caixinhas que existem%s" % ("" if nas_palavras.is_empty() else " (" + ", ".join(nas_palavras) + ")"))


## "Número que sobe": em cima de quem roda a regra (ou de um ponto), com o texto e a cor; some no tempo.
func _teste_numeros() -> void:
	var p := CowExemplos.projeto()
	var s := CowSim.new(p, 1)
	var h := s.criar("heroi", {"posicao": Vector3(3, 0, 4)})
	var g := CowGrafo.new()
	var n := g.novo_no("ui.numero", {"texto": -12.0, "cor": "#ff0000", "segundos": 0.5})
	s._correr(CowQuadro.new(g, h), n)
	var n2 := g.novo_no("ui.numero", {"ponto": Vector3(9, 0, 9), "texto": "Crítico!"})
	s._correr(CowQuadro.new(g, h), n2)
	_ok(s.numeros.size() == 2 and s.numeros[0]["texto"] == "-12" and (s.numeros[0]["ponto"] as Vector3).is_equal_approx(Vector3(3, 0, 4)) and (s.numeros[1]["ponto"] as Vector3).is_equal_approx(Vector3(9, 0, 9)), "em cima de quem roda a regra, ou no ponto ligado")
	var tj := CowTelasJogo.new()
	tj.sim = s
	tj.vista = null
	s.avancar(0.6)
	tj._numeros(ThemeDB.fallback_font, 1.0)
	s.numeros = s.numeros.filter(func(x: Dictionary) -> bool: return float(x["ate"]) > s.tempo)
	_ok(s.numeros.size() == 1, "o de meio segundo já sumiu")
	tj.free()


## O desafio "Uma cesta de ovos" funciona como o tutorial ensina: "A cada" -> "Guardar item" (cesta, Ovo,
## pilha 2, casas 3) enche até 3 pilhas de 2.
func _teste_desafio_cesta() -> void:
	var p := CowExemplos.projeto()
	var gal := CowProjeto.novo_modelo_vazio("galinha", "Galinha")
	gal["propriedades"] = [{"nome": "cesta", "tipo": "lista", "inicial": []}]
	p.modelos["galinha"] = gal
	var g := CowGrafo.new()
	g.id = "cesta_regra"
	var ne := g.novo_no("ev.cada", {"segundos": 2.0})
	var ng := g.novo_no("it.guardar", {"lista": "cesta", "item": "Ovo", "pilha": 2.0, "casas": 3.0})
	g.ligar(ne, "então", ng, ">")
	p.regras["cesta_regra"] = g
	gal["regras"] = ["cesta_regra"]
	var s := CowSim.new(p, 1)
	var e := s.criar("galinha", {})
	for i in 40:
		s.avancar(1.0)
	var c: Variant = e.props.get("cesta")
	_ok(c is Array and (c as Array).size() == 3 and (c as Array).all(func(x: Dictionary) -> bool: return _perto(x["quantidade"], 2.0)), "a cesta enche até 3 pilhas de 2 ovos e para (%s)" % str(c))


## Até 59 materiais seus e 64 cores: o catálogo e as listas dos shaders vão até 64; os lugares especiais
## (partícula, terra, grama) ficaram em 60, 61 e 62.
func _teste_64_materiais() -> void:
	Catalogo.do_projeto = {45: {"nome": "Teste 45", "rampa": "..::@@#"}, 59: {"nome": "Último"}}
	Catalogo.cores_do_projeto = {50: {"nome": "Magenta", "cor": Color(1, 0.1, 0.9)}, 63: {"nome": "Última", "cor": Color.WHITE}}
	_ok(Catalogo.ids().has(45) and Catalogo.ids().has(59) and not Catalogo.ids().has(60), "materiais seus vão até o 59 (60 em diante são especiais)")
	_ok(Catalogo.indices_tintas().has(50) and Catalogo.indices_tintas().has(63), "cores vão até a 63")
	var rp := Catalogo.rampas()
	_ok(rp.size() == 64 * 7 and rp[45 * 7 + 6] == Catalogo.GLIFOS.find("#"), "as letras do material 45 chegam aos shaders")
	_ok(Catalogo.paleta().size() == 64 and (Catalogo.paleta()[50] as Vector3).is_equal_approx(Vector3(1, 0.1, 0.9)), "a cor 50 chega aos shaders")
	_ok(Catalogo.campo("emissao", 0.0).size() == 64, "as listas por material têm 64 lugares")
	_ok(CowTerreno.TIPOS.all(func(t: Dictionary) -> bool: return int(t["mat"]) == 14 or int(t["mat"]) == 10 or int(t["mat"]) >= 61), "o chão usa os lugares especiais novos (terra 61, grama 62)")
	Catalogo.do_projeto = {}
	Catalogo.cores_do_projeto = {}
