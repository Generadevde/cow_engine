class_name CowRecursos
extends RefCounted
## Tudo o que existe no projeto, por categoria, para o explorador e a pesquisa: o que listar, como
## abrir (indo ao estúdio certo), criar, renomear, duplicar e apagar. Reaproveita o que cada estúdio já
## faz; aqui só se diz "onde" e "como chegar".

## As partes do explorador, na ordem: [id, nome, [categorias]].
const SECOES := [
	["entidades", "Entidades", ["modelos"]],
	["regras", "Regras", ["regras"]],
	["caixinhas", "Caixinhas personalizadas", ["caixinhas"]],
	["poderes", "Poderes", ["poderes"]],
	["materiais", "Materiais e cores", ["materiais", "cores"]],
	["animacoes", "Animações", ["animacoes"]],
	["interfaces", "Interfaces", ["telas", "componentes", "conversas", "cenas", "missoes"]],
	["pecas", "Peças", ["pecas"]],
	["efeitos", "Efeitos", ["efeitos"]],
	["sons", "Sons e músicas", ["sons", "musicas"]],
	["mentes", "Mentes (IA)", ["mentes"]],
	["mundos", "Mundos", ["mundos", "biomas", "climas", "liquidos", "pinceis", "carimbos", "cameras"]],
	["dados", "Dados e começo do jogo", ["bancos", "jogo"]],
]
const NOMES_CATS := {
	"modelos": "Entidades", "regras": "Regras", "caixinhas": "Caixinhas", "poderes": "Poderes", "materiais": "Materiais",
	"cores": "Cores", "animacoes": "Animações", "telas": "Telas (HUD, menus)", "componentes": "Componentes",
	"conversas": "Conversas", "cenas": "Cenas", "missoes": "Missões", "pecas": "Peças", "efeitos": "Efeitos", "sons": "Sons",
	"musicas": "Músicas", "mentes": "Mentes", "mundos": "Mundos", "biomas": "Biomas", "climas": "Climas", "liquidos": "Líquidos",
	"pinceis": "Pincéis de coisas", "carimbos": "Carimbos", "bancos": "Bancos de dados", "jogo": "Começo do jogo",
	"cameras": "Câmeras",
}
## Em cada estúdio, o que aparece primeiro (aberto); o resto fica em "Outros recursos do projeto".
const RELEVANTES := {
	"Lógica": ["entidades", "regras", "caixinhas", "poderes", "dados"],
	"Mundo": ["mundos", "entidades"],
	"Peças": ["pecas", "materiais"],
	"Materiais": ["materiais"],
	"Efeitos": ["efeitos"],
	"Animação": ["animacoes", "pecas"],
	"Som": ["sons"],
	"IA": ["mentes", "entidades"],
	"Telas": ["interfaces"],
}
## Onde cada categoria se abre.
const ESTUDIO := {
	"modelos": "Lógica", "regras": "Lógica", "caixinhas": "Lógica", "poderes": "Lógica", "bancos": "Lógica", "jogo": "Lógica",
	"materiais": "Materiais", "cores": "Materiais", "animacoes": "Animação", "telas": "Telas", "componentes": "Telas",
	"conversas": "Telas", "cenas": "Telas", "missoes": "Telas", "pecas": "Peças", "efeitos": "Efeitos", "sons": "Som",
	"musicas": "Som", "mentes": "IA", "mundos": "Mundo", "biomas": "Mundo", "climas": "Mundo", "liquidos": "Mundo",
	"pinceis": "Mundo", "carimbos": "Mundo", "cameras": "Mundo",
}
## Categorias guardadas como {id: {"nome": ...}} (renomear, duplicar e apagar do jeito comum).
const COMUNS := ["poderes", "animacoes", "telas", "componentes", "conversas", "cenas", "missoes", "efeitos", "sons", "musicas",
	"mentes", "mundos", "biomas", "climas", "liquidos", "pinceis", "carimbos", "bancos", "cameras"]

var studio: CowStudio


func _p() -> CowProjeto:
	return studio.projeto


func _colecao(cat: String) -> Dictionary:
	var p := _p()
	match cat:
		"poderes": return p.poderes
		"animacoes": return p.animacoes
		"telas": return p.telas
		"componentes": return p.componentes
		"conversas": return p.conversas
		"cenas": return p.cenas
		"missoes": return p.missoes
		"efeitos": return p.efeitos
		"sons": return p.sons
		"musicas": return p.musicas
		"mentes": return p.mentes
		"mundos": return p.mundos
		"biomas": return p.biomas
		"climas": return p.climas
		"liquidos": return p.liquidos
		"pinceis": return p.pinceis
		"carimbos": return p.carimbos
		"cameras": return p.cameras
		"bancos": return p.bancos
	return {}


## Os itens de uma categoria: [{"id", "nome", "dica"}], em ordem de nome.
func itens(cat: String) -> Array:
	var p := _p()
	var r: Array = []
	if p == null:
		return r
	match cat:
		"modelos":
			for k: String in p.modelos:
				var m: Dictionary = p.modelos[k]
				var her := str(m.get("herda", ""))
				r.append({"id": k, "nome": ("Mundo (o jogo todo)" if k == CowProjeto.MUNDO else str(m.get("nome", k))),
					"dica": ("Guarda o que vale para o jogo inteiro." if k == CowProjeto.MUNDO else "%d propriedades, %d regras%s" % [(m.get("propriedades", []) as Array).size(), (m.get("regras", []) as Array).size(), ("; herda de " + str(p.modelos[her].get("nome", her))) if her != "" and p.modelos.has(her) else ""])})
		"regras":
			for k: String in p.regras:
				var g: CowGrafo = p.regras[k]
				r.append({"id": k, "nome": g.nome, "dica": g.descricao})
		"caixinhas":
			for k: String in p.caixinhas:
				var g: CowGrafo = p.caixinhas[k]
				r.append({"id": k, "nome": g.nome, "dica": g.descricao})
		"materiais":
			for id: int in Catalogo.ids():
				var m := Catalogo.material(id)
				r.append({"id": str(id), "nome": str(m["nome"]), "dica": "Letras: " + str(m["rampa"]), "extra": str(m["rampa"])})
			# os dois chãos do terreno (só o jeito das letras: cobertura, vento, destaque...)
			r.append({"id": "61", "nome": "Chão de terra", "dica": "As letras soltas do chão de terra do terreno"})
			r.append({"id": "62", "nome": "Chão de grama", "dica": "As letras soltas do chão de grama do terreno"})
		"cores":
			for i: int in Catalogo.indices_tintas():
				var t := Catalogo.tinta(i)
				r.append({"id": str(i), "nome": str(t["nome"]), "dica": "", "cor": t["cor"]})
		"pecas":
			for k: String in p.pecas:
				if CowRocha.e_rocha(k):
					continue  # os pedaços da rocha escavável são do Mundo, não para editar aqui
				r.append({"id": k, "nome": k, "dica": str(p.pecas[k]).get_file()})
		"jogo":
			r.append({"id": "comeco", "nome": "Quem existe no começo", "dica": "O que já existe quando o jogo começa"})
			r.append({"id": "controles", "nome": "Controles e física", "dica": "Ações ligadas a teclas, controle e mouse; gravidade do mundo"})
			r.append({"id": "saves", "nome": "Saves deste projeto", "dica": "Os jogos salvos enquanto você testa"})
			return r
		_:
			var d := _colecao(cat)
			for k: String in d:
				var v: Variant = d[k]
				r.append({"id": k, "nome": str(v.get("nome", k)) if v is Dictionary else k, "dica": ""})
				if cat == "mundos" and k == p.mundo_inicial:
					r[-1]["extra"] = "começo"
					r[-1]["dica"] = "O jogo começa neste mundo"
				if cat == "cameras" and k == p.camera_inicial:
					r[-1]["extra"] = "começo"
					r[-1]["dica"] = "O jogo começa com esta câmera"
	if cat != "materiais" and cat != "cores":
		r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["nome"]).naturalnocasecmp_to(str(b["nome"])) < 0)
	if cat == "modelos":
		# o Mundo sempre em cima
		for i in r.size():
			if r[i]["id"] == CowProjeto.MUNDO:
				r.push_front(r.pop_at(i))
				break
	return r


func nome_de(cat: String, id: String) -> String:
	for it: Dictionary in itens(cat):
		if it["id"] == id:
			return str(it["nome"])
	return id


## O que está aberto agora nesta categoria (para marcar no explorador).
func atual(cat: String) -> String:
	var s := studio
	match cat:
		"regras", "caixinhas":
			var lg := s.logica
			if lg.grafo and lg.grafo.tipo == ("regra" if cat == "regras" else "caixinha"):
				return lg.grafo.id
		"modelos":
			if s.logica._escolha_esq.get("tipo", "") == "modelo":
				return str(s.logica._escolha_esq.get("id", ""))
		"materiais":
			return "" if s.materiais.editando_cor else str(s.materiais.escolhido)
		"cores":
			return str(s.materiais.tinta) if s.materiais.editando_cor else ""
		"efeitos":
			return s.efeitos.escolhido
		"animacoes":
			return s.animacao.anim_id
		"sons":
			return s.som.som_id if s.som.modo == "sons" else ""
		"musicas":
			return s.som.musica_id if s.som.modo == "musicas" else ""
		"mentes":
			return s.ia.mente_id
		"telas":
			return s.telas.tela_id if s.telas.modo == "telas" and s.telas.comp_id == "" else ""
		"componentes":
			return s.telas.comp_id if s.telas.modo == "telas" else ""
		"conversas":
			return s.telas.conversa_id if s.telas.modo == "conversas" else ""
		"cenas":
			return s.telas._cenas.cena_id if s.telas.modo == "cenas" else ""
		"missoes":
			return s.telas._missoes.missao_id if s.telas.modo == "missoes" else ""
		"mundos":
			return s.mundo.mundo_id
		"pecas":
			if s._espaco == "Animação":
				return s.animacao.peca
			if s.pecas and s.pecas._nome:
				return s.pecas._nome.text
	return ""


## Abre no estúdio certo (e vai até ele).
func abrir(cat: String, id: String) -> void:
	var s := studio
	# no Animação, uma peça é escolhida para animar (não abre o editor de cubinhos)
	if cat == "pecas" and s._espaco == "Animação":
		s.animacao.escolher_peca(id)
		return
	var est: String = ESTUDIO.get(cat, "")
	if est != "" and s._espaco != est:
		if s._espaco == "Jogar":
			s.parar_jogo()
		s.ir_para(est)
	match cat:
		"modelos":
			s.logica.escolher_recurso("modelo", id)
		"regras":
			s.logica.escolher_recurso("regra", id)
		"caixinhas":
			s.logica.escolher_recurso("caixinha", id)
		"bancos":
			s.logica.escolher_recurso("banco", id)
		"jogo":
			s.logica.escolher_recurso(id, "")
		"poderes":
			s.logica.abrir_poder(id)
		"materiais":
			s.materiais.escolher(int(id))
		"cores":
			s.materiais.escolher_cor(int(id))
		"efeitos":
			s.efeitos.escolhido = id
			s.efeitos._montar()
		"animacoes":
			s.animacao.escolher_animacao(id)
		"sons", "musicas":
			s.som.escolher(cat, id)
		"mentes":
			s.ia.escolher(id)
		"telas", "componentes", "conversas", "cenas", "missoes":
			s.telas.escolher_recurso(cat, id)
		"pecas":
			if s.pecas and s.pecas.has_method("_abrir"):
				s.pecas._abrir(str(_p().pecas.get(id, "")))
		"mundos":
			s.mundo.abrir_mundo(id)
		"biomas", "climas", "liquidos", "pinceis", "carimbos", "cameras":
			s.mundo.escolher_recurso(cat, id)


## Os jeitos de criar um novo: [[texto, Callable]].
func novos(cat: String) -> Array:
	var s := studio
	var ir := func(est: String) -> void:
		if s._espaco == "Jogar":
			s.parar_jogo()
		if s._espaco != est:
			s.ir_para(est)
	match cat:
		"modelos":
			return [["Entidade nova (modelo)", func() -> void:
				ir.call("Lógica")
				s.logica._novo_modelo()]]
		"regras":
			return [["Regra nova", func() -> void:
				ir.call("Lógica")
				s.logica._nova_regra()]]
		"caixinhas":
			return [["Caixinha nova", func() -> void:
				ir.call("Lógica")
				s.logica._nova_caixinha()]]
		"poderes":
			return [["Poder novo (ataque, magia, habilidade)", func() -> void:
				ir.call("Lógica")
				s.logica.abrir_poder("")]]
		"bancos":
			return [["Banco de dados novo", func() -> void:
				ir.call("Lógica")
				CowPainelDados.novo_banco(s.logica)]]
		"materiais":
			return [["Material novo", func() -> void:
				ir.call("Materiais")
				s.materiais._novo_material()]]
		"cores":
			return [["Cor nova", func() -> void:
				ir.call("Materiais")
				s.materiais._nova_cor()]]
		"efeitos":
			var r: Array = []
			for pr: String in CowEfeito.PRONTOS:
				r.append([("Efeito novo" if pr == "Vazio" else "Efeito novo: " + pr), func() -> void:
					ir.call("Efeitos")
					s.efeitos.novo_efeito(pr)])
			return r
		"animacoes":
			return [["Animação nova", func() -> void:
				ir.call("Animação")
				s.animacao.nova_animacao("Animação")]]
		"sons":
			var r2: Array = []
			for pr2: String in CowSom.PRONTOS:
				r2.append([("Som novo" if pr2 == "Vazio" else "Som novo: " + pr2), func() -> void:
					ir.call("Som")
					s.som.mudar_modo("sons")
					s.som.novo_som(pr2)])
			r2.append(["Trazer um arquivo de som (WAV, OGG, MP3)…", func() -> void:
				ir.call("Som")
				s.som.mudar_modo("sons")
				s.som._escolher_arquivo()])
			return r2
		"musicas":
			return [["Música nova", func() -> void:
				ir.call("Som")
				s.som.mudar_modo("musicas")
				s.som.nova_musica()], ["Trazer um arquivo de música…", func() -> void:
				ir.call("Som")
				s.som.mudar_modo("musicas")
				s.som._escolher_arquivo()]]
		"mentes":
			return [["Mente nova", func() -> void:
				ir.call("IA")
				s.ia.escolher(s.ia.nova_mente())]]
		"telas", "componentes", "conversas", "cenas", "missoes":
			return [[{"telas": "Tela nova (HUD, menu, janela)", "componentes": "Componente novo", "conversas": "Conversa nova",
				"cenas": "Cena nova (cinemática)", "missoes": "Missão nova"}[cat], func() -> void:
				ir.call("Telas")
				s.telas.novo_recurso(cat)]]
		"pecas":
			return [["Peça nova", func() -> void:
				ir.call("Peças")
				if s.pecas and s.pecas.has_method("_novo"):
					s.pecas._novo(0.04)]]
		"mundos":
			return [["Mundo novo", func() -> void:
				ir.call("Mundo")
				s.mundo._novo_mundo()]]
		"biomas", "climas", "liquidos", "pinceis", "carimbos", "cameras":
			return [[{"biomas": "Bioma novo", "climas": "Clima novo", "liquidos": "Líquido novo", "pinceis": "Pincel de coisas novo", "carimbos": "Carimbo novo", "cameras": "Câmera nova"}[cat], func() -> void:
				ir.call("Mundo")
				s.mundo.novo_recurso(cat)]]
	return []


## Ações próprias de uma categoria no menu do explorador: [[texto, Callable]].
func acoes_extras(cat: String, id: String) -> Array:
	var p := _p()
	match cat:
		"mundos":
			if p.mundo_inicial != id:
				return [["O jogo começa neste mundo", func() -> void:
					p.mundo_inicial = id
					studio.recurso_mudou("mundos")
					studio.avisar("O jogo agora começa em \"%s\"." % nome_de("mundos", id))]]
	return []


func pode_renomear(cat: String) -> bool:
	return cat in COMUNS or cat in ["modelos", "regras", "caixinhas", "materiais", "cores"]


func renomear(cat: String, id: String, nome: String) -> void:
	nome = nome.strip_edges()
	if nome == "":
		return
	var p := _p()
	match cat:
		"modelos":
			if id == CowProjeto.MUNDO:
				return
			p.modelos[id]["nome"] = nome
		"regras":
			(p.regras[id] as CowGrafo).nome = nome
		"caixinhas":
			(p.caixinhas[id] as CowGrafo).nome = nome
		"materiais":
			if int(id) >= 61:
				return
			if not p.materiais.has(int(id)):
				p.materiais[int(id)] = Catalogo.material(int(id)).duplicate()
				p.materiais[int(id)].erase("pronto")
			p.materiais[int(id)]["nome"] = nome
			studio.materiais._refletir()
		"cores":
			var c := Catalogo.tinta(int(id))
			if not p.cores.has(int(id)):
				p.cores[int(id)] = {"nome": nome, "cor": c["cor"]}
			p.cores[int(id)]["nome"] = nome
			studio.materiais._refletir()
		_:
			var d := _colecao(cat)
			if d.has(id) and d[id] is Dictionary:
				d[id]["nome"] = nome
	studio.recurso_mudou(cat)


func pode_duplicar(cat: String) -> bool:
	return cat in COMUNS or cat in ["modelos", "regras", "caixinhas"]


func duplicar(cat: String, id: String) -> void:
	var p := _p()
	match cat:
		"modelos":
			if id == CowProjeto.MUNDO:
				return
			studio.logica.duplicar_recurso("modelo", id)
		"regras":
			studio.logica.duplicar_recurso("regra", id)
		"caixinhas":
			studio.logica.duplicar_recurso("caixinha", id)
		_:
			var d := _colecao(cat)
			if not (d.get(id) is Dictionary):
				return
			var c: Dictionary = (d[id] as Dictionary).duplicate(true)
			var nome := str(c.get("nome", id)) + " (cópia)"
			var novo := CowProjeto.id_de(nome, d)
			c["nome"] = nome
			if c.has("id"):
				c["id"] = novo
			d[novo] = c
			# a cópia fica na mesma pasta
			var pasta := pasta_de(cat, id)
			if pasta != "":
				mover(cat, novo, pasta)
			abrir(cat, novo)
	studio.recurso_mudou(cat)
	studio.avisar("Cópia feita. Mexa à vontade: o original continua igual.")


func pode_apagar(cat: String, id: String) -> bool:
	if cat == "modelos" and id == CowProjeto.MUNDO:
		return false
	return cat in COMUNS or cat in ["modelos", "regras", "caixinhas"]


## Apaga (perguntando antes). Os estúdios que já sabem apagar (com avisos) fazem do jeito deles.
func apagar(cat: String, id: String) -> void:
	match cat:
		"modelos":
			studio.logica._apagar_recurso("modelo", id)
			return
		"regras":
			studio.logica._apagar_recurso("regra", id)
			return
		"caixinhas":
			studio.logica._apagar_recurso("caixinha", id)
			return
	var d := _colecao(cat)
	if not d.has(id):
		return
	if cat == "mundos" and d.size() <= 1:
		studio.avisar("O projeto precisa de pelo menos um mundo.")
		return
	var dlg := ConfirmationDialog.new()
	dlg.title = "Apagar"
	dlg.ok_button_text = "Apagar"
	dlg.cancel_button_text = "Cancelar"
	dlg.dialog_text = "Apagar \"%s\" (%s)?\n\nO que usava isto pelo nome fica sem. Uma cópia de segurança do projeto é guardada ao salvar." % [nome_de(cat, id), str(NOMES_CATS.get(cat, cat)).to_lower()]
	studio.add_child(dlg)
	dlg.confirmed.connect(func() -> void:
		d.erase(id)
		var p := _p()
		if cat == "mundos" and p.mundo_inicial == id:
			for k: String in p.mundos:
				p.mundo_inicial = k
				break
		var chave := cat + "/" + id
		(p.organizacao.get("pastas", {}) as Dictionary).erase(chave)
		(p.organizacao.get("favoritos", []) as Array).erase(chave)
		studio.recurso_mudou(cat, true)
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	dlg.popup_centered()


# --- pastas e favoritos (só arrumação do explorador) --------------------------------------

func _org() -> Dictionary:
	var p := _p()
	if not (p.organizacao.get("pastas") is Dictionary):
		p.organizacao["pastas"] = {}
	if not (p.organizacao.get("pastas_vazias") is Dictionary):
		p.organizacao["pastas_vazias"] = {}
	if not (p.organizacao.get("favoritos") is Array):
		p.organizacao["favoritos"] = []
	return p.organizacao


func pasta_de(cat: String, id: String) -> String:
	return str((_org()["pastas"] as Dictionary).get(cat + "/" + id, ""))


## As pastas de uma categoria (com as vazias que você criou).
func pastas(cat: String) -> Array:
	var r := {}
	for chave: String in _org()["pastas"]:
		if chave.begins_with(cat + "/"):
			var ps := str(_org()["pastas"][chave])
			if ps != "":
				r[ps] = true
	for ps2: Variant in (_org()["pastas_vazias"] as Dictionary).get(cat, []):
		r[str(ps2)] = true
	var l := r.keys()
	l.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return l


func nova_pasta(cat: String, nome: String) -> void:
	nome = nome.strip_edges().replace("/", "-")
	if nome == "":
		return
	var v: Dictionary = _org()["pastas_vazias"]
	if not (v.get(cat) is Array):
		v[cat] = []
	if not (v[cat] as Array).has(nome):
		(v[cat] as Array).append(nome)
	studio.recurso_mudou(cat)


func mover(cat: String, id: String, pasta: String) -> void:
	if pasta == "":
		(_org()["pastas"] as Dictionary).erase(cat + "/" + id)
	else:
		_org()["pastas"][cat + "/" + id] = pasta
	studio.recurso_mudou(cat)


func renomear_pasta(cat: String, velha: String, nova: String) -> void:
	nova = nova.strip_edges().replace("/", "-")
	if nova == "" or nova == velha:
		return
	var ps: Dictionary = _org()["pastas"]
	for chave: String in ps:
		if chave.begins_with(cat + "/") and ps[chave] == velha:
			ps[chave] = nova
	var v: Array = (_org()["pastas_vazias"] as Dictionary).get(cat, [])
	if v.has(velha):
		v[v.find(velha)] = nova
	studio.recurso_mudou(cat)


## Tira a pasta (as coisas dentro dela ficam soltas na categoria).
func desfazer_pasta(cat: String, pasta: String) -> void:
	var ps: Dictionary = _org()["pastas"]
	for chave: String in ps.keys():
		if chave.begins_with(cat + "/") and ps[chave] == pasta:
			ps.erase(chave)
	((_org()["pastas_vazias"] as Dictionary).get(cat, []) as Array).erase(pasta)
	studio.recurso_mudou(cat)


func favorito(cat: String, id: String) -> bool:
	if cat == "modelos":
		return _p().favoritos.has(id)
	return (_org()["favoritos"] as Array).has(cat + "/" + id)


func alternar_favorito(cat: String, id: String) -> void:
	if cat == "modelos":
		# a mesma estrela do Mundo (os favoritos aparecem primeiro ao pôr coisas)
		if _p().favoritos.has(id):
			_p().favoritos.erase(id)
		else:
			_p().favoritos.append(id)
	else:
		var f: Array = _org()["favoritos"]
		var chave := cat + "/" + id
		if f.has(chave):
			f.erase(chave)
		else:
			f.append(chave)
	studio.recurso_mudou(cat)


## Todos os favoritos, de todas as categorias: [[cat, id]].
func favoritos() -> Array:
	var r: Array = []
	for id: Variant in _p().favoritos:
		if _p().modelos.has(str(id)):
			r.append(["modelos", str(id)])
	for chave: Variant in _org()["favoritos"]:
		var c := str(chave)
		var i := c.find("/")
		if i > 0:
			r.append([c.substr(0, i), c.substr(i + 1)])
	return r


static func secao_da_categoria(cat: String) -> String:
	for s: Array in SECOES:
		if (s[2] as Array).has(cat):
			return s[0]
	return ""
