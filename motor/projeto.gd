class_name CowProjeto
extends RefCounted
## Um projeto é uma pasta. Tudo o que o usuário cria vira um recurso com id, nome e arquivo próprio,
## e qualquer estúdio pode usar o que o outro criou pelo id.
##
##   projeto.cow.json     nome, calendário, o modelo "Mundo" e qual mundo abre primeiro
##   modelos/<id>.json    modelos de entidade (propriedades, regras, aparência, herança)
##   regras/<id>.json     grafos de regras
##   caixinhas/<id>.json  caixinhas personalizadas
##   mundos/<id>.json     o que existe quando o jogo começa
##   pecas/<id>.cow.json  peças de cubinhos (o formato do editor de cubinhos)

## O formato dos arquivos do projeto. A 1.0 congela o formato 1: o que vier depois só acrescenta, e
## um projeto antigo passa pelas migrações (_MIGRACOES) ao abrir. Um projeto de formato mais novo que
## este Studio não abre (salvar nele perderia o que ele não conhece).
const FORMATO := 1
## Passos de migração: formato n -> n + 1 (um Callable que recebe o cabeçalho e devolve ele mudado).
## Vazio enquanto o formato for o 1.
static var _MIGRACOES := {}
const MUNDO := "_mundo"  ## o modelo especial que guarda as regras e propriedades globais

var pasta := ""
var formato_lido := FORMATO  ## o formato do arquivo aberto (antes de migrar)
var _extras := {}  ## o que o arquivo tinha e este Studio não conhece: volta igual ao salvar
var nome := "Projeto sem nome"
var calendario := {"segundos_por_hora": 25.0, "horas_por_dia": 24, "dias_por_estacao": 30, "hora_inicial": 0.0,
	"estacoes": ["Primavera", "Verão", "Outono", "Inverno"]}
var mundo_inicial := ""
## Letras e zoom: "densidade" letras por metro, "menor"/"maior" altura das letras em pixels,
## "perto"/"longe" quantos metros a tela mostra no máximo de perto e de longe, "suave" (0 a 1),
## "rodinha" (a roda do mouse aproxima no jogo), "filtro" (contra cintilação) e "qualidade"
## (simples = luz calculada no passo de dados; media = luz de verdade com sombras; alta = também oclusão e reflexos).
const LETRAS_PADRAO := {"densidade": 3.5, "menor": 2.5, "maior": 44.0, "perto": 7.0, "longe": 120.0, "suave": 0.5, "rodinha": true, "filtro": true, "qualidade": "alta",
	"q_sombras": true, "q_suaves": true, "q_oclusao": true, "q_reflexos": true, "q_brilho": true, "q_sombras_luzes": true, "q_resolucao": 1.0,
	"separacao": 0.5, "halo": 0.6, "transicao": 0.6,
	"exposicao": 1.0, "saturacao": 1.0, "contraste": 1.0, "vinheta": 1.0, "cor_hora": 0.6, "preenchimento": 0.3, "sombra_cor": "#5266b3", "sombra_forca": 0.3,
	"grade_tela": false, "tamanho_tela": 10.0, "destaque_jogador": 1.2, "temperatura": 0.0, "brilho": 0.9,
	"resolucao_dinamica": true, "camera_inclinacao": 35.264, "camera_perspectiva": false, "camera_fov": 45.0, "ceu": true}
var letras := LETRAS_PADRAO.duplicate()
## Materiais e cores do projeto (por cima dos prontos do catálogo). id -> campos; índice -> {"nome", "cor"}.
var materiais := {}
var cores := {}
## Efeitos visuais (espaço Efeitos): id -> efeito (veja CowEfeito).
var efeitos := {}
## Pincéis de coisas e carimbos do espaço Mundo: id -> dados (veja CowPincel e CowCarimbo).
var pinceis := {}
var carimbos := {}
## Telas (Estúdio de Interfaces) e conversas: id -> dados (veja CowTela e CowConversa).
var telas := {}
var conversas := {}
## Componentes de interface (veja CowTela): id -> {"nome", "tam", "elementos", "parametros"}.
var componentes := {}
## Biomas (veja CowBioma): id -> {"nome", "chao", "temperatura", "umidade", "relevo", "vegetacao", "criaturas", ...}.
var biomas := {}
var climas := {}  ## CowClima: chuva, neve, neblina...
var cameras := {}  ## CowCamera: as câmeras do projeto (id -> configuração)
var camera_inicial := ""  ## a câmera com que o jogo começa ("" = a isométrica de sempre)
var estilos_letra := {}  ## CowFontes: id -> {"nome", "arquivo", "espaco", "contorno", "cor_contorno", "sombra", "cor_sombra", "alternativas"}
var fontes_uso := {}  ## uso ("interface", "hud", "inventarios", "dialogos", "titulos", "mundo") -> id do estilo de letra
var liquidos := {}  ## CowLiquido: rio, pântano, lava...
var favoritos: Array = []  ## modelos marcados com estrela no Mundo (aparecem primeiro)
## Como você organizou o explorador do projeto: {"pastas": {"categoria/id": "Pasta/Sub"}, "pastas_vazias":
## {"categoria": ["Pasta"]}, "favoritos": ["categoria/id"]}. Só arrumação: o jogo não usa.
var organizacao := {}
## Camadas de interface (veja CowTela): [{"nome", "comeca_visivel", "alfa"}], a de baixo primeiro.
var camadas_ui: Array = []
## Poderes rápidos (Lógica › Poder): id -> o que foi preenchido no formulário (veja CowPoder).
var poderes := {}
## Opções do som no jogo: "abafar" (som abafado atrás de paredes).
var som_opcoes := {"abafar": true, "altura": true}
## Animações (Estúdio de Animação): id -> animação (veja CowAnimacao). Esqueletos: id da peça ->
## esqueleto (veja CowEsqueleto). versao_esqueleto muda a cada edição (para quem desenha refazer).
var animacoes := {}
var esqueletos := {}
## Sons (síntese) e músicas (sequenciador) do Estúdio de Som: id -> dados (veja CowSom e CowMusica).
var sons := {}
var musicas := {}
## Cenas (cinemáticas): id -> cena (veja CowCena).
var cenas := {}
## Mentes (Estúdio de IA): id -> mente (veja CowMente). Um modelo usa uma pelo campo "mente".
var mentes := {}
## Controles (ações, teclas de andar) e física do mundo (veja CowControles).
var controles := CowControles.padrao()
## Bancos de dados: id -> tabela (veja CowBanco).
var bancos := {}
## Missões: id -> missão (veja CowMissao).
var missoes := {}
## A tela que vira a caixa das conversas ("" = a caixa padrão). Cada conversa pode ter a sua ("tela").
var conversa_tela := ""
var fisica := CowControles.FISICA_PADRAO.duplicate()
var versao_esqueleto := {}
var modelos := {}  ## id -> Dictionary
var regras := {}  ## id -> CowGrafo
var caixinhas := {}  ## id -> CowGrafo
var mundos := {}  ## id -> Dictionary
var pecas := {}  ## id -> caminho do arquivo da peça


func _init() -> void:
	modelos[MUNDO] = novo_modelo_vazio(MUNDO, "Mundo")


static func novo_modelo_vazio(id: String, nome_: String) -> Dictionary:
	return {"id": id, "nome": nome_, "herda": "", "descricao": "", "propriedades": [], "regras": [], "aparencia": "", "etiquetas": []}


# --- ids e nomes -------------------------------------------------------------------

## Um id que ainda não existe em "onde", feito a partir do nome ("Crise climática" -> "crise_climatica").
static func id_de(nome_: String, onde: Dictionary) -> String:
	var base := ""
	var tira := {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ü": "u", "ç": "c"}
	for ch in nome_.to_lower():
		var c: String = tira.get(ch, ch)
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			base += c
		elif not base.ends_with("_") and base != "":
			base += "_"
	base = base.trim_suffix("_")
	if base == "":
		base = "item"
	var id := base
	var n := 2
	while onde.has(id):
		id = "%s_%d" % [base, n]
		n += 1
	return id


# --- modelos de entidade e herança -------------------------------------------------

## O modelo e todos os de quem ele herda, do mais distante para ele mesmo.
func cadeia(modelo_id: String) -> Array:
	var r := []
	var visto := {}
	var m := modelo_id
	while m != "" and modelos.has(m) and not visto.has(m):
		visto[m] = true
		r.push_front(modelos[m])
		m = str(modelos[m].get("herda", ""))
	return r


func herda_de(modelo_id: String, base_id: String) -> bool:
	for m: Dictionary in cadeia(modelo_id):
		if m["id"] == base_id:
			return true
	return false


## As propriedades do modelo, já com as herdadas (a do filho vence a do pai com o mesmo nome).
func propriedades_de(modelo_id: String) -> Array:
	var por_nome := {}
	var ordem := []
	for m: Dictionary in cadeia(modelo_id):
		for p: Dictionary in m.get("propriedades", []):
			if not por_nome.has(p["nome"]):
				ordem.append(p["nome"])
			por_nome[p["nome"]] = p
	var r := []
	for n in ordem:
		r.append(por_nome[n])
	return r


func propriedade(modelo_id: String, nome_: String) -> Dictionary:
	var achou := {}
	for m: Dictionary in cadeia(modelo_id):
		for p: Dictionary in m.get("propriedades", []):
			if p["nome"] == nome_:
				achou = p
	return achou


func regras_de(modelo_id: String) -> Array:
	var r := []
	for m: Dictionary in cadeia(modelo_id):
		for g in m.get("regras", []):
			if not r.has(g):
				r.append(g)
	return r


## Todos os modelos que herdam deste (incluindo ele).
func descendentes(modelo_id: String) -> Array:
	var r := []
	for k: String in modelos:
		if herda_de(k, modelo_id):
			r.append(k)
	return r


## A mente que vale para o modelo (a do filho vence a do pai). Vazio se nenhuma.
func mente_de(modelo_id: String) -> Dictionary:
	var r := {}
	for m: Dictionary in cadeia(modelo_id):
		var x := str(m.get("mente", ""))
		if x != "":
			r = CowMente.achar(mentes, x)
	return r


## Uma animação pelo id ou pelo nome. Vazio se não existe.
func resolver_animacao(texto: String) -> Dictionary:
	return CowAnimacao.achar(animacoes, texto)


## O esqueleto mudou: quem desenha a peça refaz as partes.
func esqueleto_mudou(peca: String) -> void:
	versao_esqueleto[peca] = int(versao_esqueleto.get(peca, 0)) + 1


## Acha o modelo pelo id ou pelo nome, sem ligar para maiúsculas e acentos ("Pessoa" acha "pessoa").
## Um efeito pelo id ou pelo nome (sem ligar para maiúsculas e acentos). Vazio se não existe.
func resolver_efeito(texto: String) -> Dictionary:
	if texto == "":
		return {}
	if efeitos.has(texto):
		return efeitos[texto]
	var alvo := id_de(texto, {})
	for k: String in efeitos:
		if k == alvo or id_de(str(efeitos[k].get("nome", "")), {}) == alvo:
			return efeitos[k]
	return {}


func resolver_modelo(texto: String) -> String:
	if modelos.has(texto):
		return texto
	var alvo := id_de(texto, {})
	for k: String in modelos:
		if k == alvo or id_de(str(modelos[k]["nome"]), {}) == alvo:
			return k
	return ""


## Troca o nome de uma porta de uma caixinha em todo lugar (dentro dela e em quem a usa).
## lado: "entrada", "saida" ou "fluxo". novo = "" apaga a porta e os fios dela.
func renomear_porta(cx_id: String, lado: String, antigo: String, novo: String) -> void:
	var cx: CowGrafo = caixinhas.get(cx_id)
	if cx == null:
		return
	for k: String in cx.nos:
		var no: Dictionary = cx.nos[k]
		if lado == "fluxo" and no["op"] == "cx.saida" and no["v"].get("porta", "") == antigo:
			no["v"]["porta"] = novo
		if lado == "saida" and no["op"] == "cx.saida" and no["v"].has(antigo):
			if novo != "":
				no["v"][novo] = no["v"][antigo]
			no["v"].erase(antigo)
	var nf := []
	for f: Array in cx.fios:
		var ent: bool = lado == "entrada" and cx.nos.has(f[0]) and cx.nos[f[0]]["op"] == "cx.entrada" and f[1] == antigo
		var sai: bool = lado == "saida" and cx.nos.has(f[2]) and cx.nos[f[2]]["op"] == "cx.saida" and f[3] == antigo
		if ent or sai:
			if novo == "":
				continue
			f = f.duplicate()
			if ent:
				f[1] = novo
			else:
				f[3] = novo
		nf.append(f)
	cx.fios = nf
	cx.indexar()
	for g: CowGrafo in regras.values() + caixinhas.values():
		var mexeu := false
		for k: String in g.nos:
			var no: Dictionary = g.nos[k]
			if no["op"] != "cx:" + cx_id:
				continue
			if lado == "entrada" and no["v"].has(antigo):
				if novo != "":
					no["v"][novo] = no["v"][antigo]
				no["v"].erase(antigo)
			var nf2 := []
			for f: Array in g.fios:
				var bate: bool = (lado == "entrada" and f[2] == k and f[3] == antigo) or (lado != "entrada" and f[0] == k and f[1] == antigo)
				if bate:
					mexeu = true
					if novo == "":
						continue
					f = f.duplicate()
					if lado == "entrada":
						f[3] = novo
					else:
						f[1] = novo
				nf2.append(f)
			g.fios = nf2
		if mexeu:
			g.indexar()
		g.cache.clear()


# --- descrição das portas de um nó -------------------------------------------------

## O que um nó tem: entradas, saídas, fluxo. Vale para as caixinhas prontas e para as personalizadas.
## {"ent": [[nome, tipo, padrao, extra]], "sai": [[nome, tipo]], "entra_fluxo": bool, "fsai": [nomes],
##  "pura": bool, "evento": bool, "nome": texto, "desc": texto, "cat": texto, "erro": texto}
func meta(grafo: CowGrafo, no: Dictionary) -> Dictionary:
	var op: String = no["op"]
	if op.begins_with("cx:"):
		var cx: CowGrafo = caixinhas.get(op.substr(3))
		if cx == null:
			return {"ent": [], "sai": [], "entra_fluxo": true, "fsai": [], "pura": false, "evento": false,
				"nome": op.substr(3), "desc": "", "cat": "Minhas caixinhas", "erro": "A caixinha \"%s\" não existe neste projeto." % op.substr(3)}
		var ent := []
		for e: Dictionary in cx.entradas:
			ent.append([e["nome"], e["tipo"], e.get("padrao", CowTipos.padrao(e["tipo"])), {}])
		var sai := []
		for s: Dictionary in cx.saidas:
			sai.append([s["nome"], s["tipo"]])
		return {"ent": ent, "sai": sai, "entra_fluxo": cx.fluxo, "fsai": cx.fluxo_saidas.duplicate() if cx.fluxo else [],
			"pura": not cx.fluxo, "evento": false, "nome": cx.nome, "desc": cx.descricao, "cat": cx.categoria, "erro": ""}
	if op == "cx.entrada" or op == "cx.saida":
		var sai := []
		var ent := []
		if op == "cx.entrada":
			for e: Dictionary in grafo.entradas:
				sai.append([e["nome"], e["tipo"]])
			return {"ent": [], "sai": sai, "entra_fluxo": false, "fsai": ["começo"] if grafo.fluxo else [], "pura": false,
				"evento": false, "nome": "Entrada da caixinha", "desc": "O que chega de fora quando a caixinha é usada.", "cat": "Caixinha", "erro": ""}
		ent.append(["porta", "opcao", grafo.fluxo_saidas[0] if not grafo.fluxo_saidas.is_empty() else "", {"fixo": true, "opcoes": grafo.fluxo_saidas}])
		for s: Dictionary in grafo.saidas:
			ent.append([s["nome"], s["tipo"], CowTipos.padrao(s["tipo"]), {}])
		if not grafo.fluxo:
			ent.remove_at(0)
		return {"ent": ent, "sai": [], "entra_fluxo": grafo.fluxo, "fsai": [], "pura": false, "evento": false,
			"nome": "Saída da caixinha", "desc": "O que a caixinha devolve, e por qual saída de fluxo ela continua.", "cat": "Caixinha", "erro": ""}
	var d: Dictionary = CowOps.lista().get(op, {})
	if d.is_empty():
		return {"ent": [], "sai": [], "entra_fluxo": false, "fsai": [], "pura": true, "evento": false, "nome": op, "desc": "",
			"cat": "", "erro": "Não existe caixinha chamada \"%s\"." % op}
	var fsai: Array = d["fsai"]
	if op == "ctl.escolher":
		fsai = []
		for c in str(no.get("v", {}).get("casos", "")).split("|", false):
			fsai.append(c.strip_edges())
		fsai.append("outro")
	return {"ent": d["ent"], "sai": d["sai"], "entra_fluxo": d["entra_fluxo"], "fsai": fsai, "pura": d["pura"],
		"evento": d["evento"], "nome": d["nome"], "desc": d["desc"], "cat": d["cat"], "erro": ""}


# --- checagens ---------------------------------------------------------------------

## Problemas de um grafo, em português: [{"no": id ou "", "texto": ...}]
func checar(g: CowGrafo) -> Array:
	var r := []
	var tem_comeco := false
	for k: String in g.nos:
		var no: Dictionary = g.nos[k]
		var m := meta(g, no)
		if m["erro"] != "":
			r.append({"no": k, "texto": m["erro"]})
			continue
		if m["evento"] or no["op"] == "cx.entrada":
			tem_comeco = true
		var nomes_ent := {}
		for e: Array in m["ent"]:
			nomes_ent[e[0]] = e
		for e: Array in m["ent"]:
			var extra: Dictionary = e[3] if e.size() > 3 else {}
			if extra.get("fixo", false) and not g.fonte(k, e[0]).is_empty():
				r.append({"no": k, "texto": "Em \"%s\", a entrada \"%s\" precisa ser escrita na caixinha, não ligada por fio." % [m["nome"], e[0]]})
		if m["entra_fluxo"] and not m["pura"]:
			var chega := false
			for f: Array in g.fios:
				if f[2] == k and f[3] == ">":
					chega = true
					break
			if not chega:
				r.append({"no": k, "texto": "Nada leva até \"%s\": ela nunca vai acontecer. Ligue um fio branco nela." % m["nome"]})
	for f: Array in g.fios:
		if not g.nos.has(f[0]) or not g.nos.has(f[2]):
			r.append({"no": "", "texto": "Um fio está solto (liga uma caixinha que não existe mais)."})
			continue
		if f[3] == ">":
			continue
		var md := meta(g, g.nos[f[0]])
		var mp := meta(g, g.nos[f[2]])
		var td := ""
		var tp := ""
		for s: Array in md["sai"]:
			if s[0] == f[1]:
				td = s[1]
		for e: Array in mp["ent"]:
			if e[0] == f[3]:
				tp = e[1]
		if td == "" or tp == "":
			r.append({"no": f[2], "texto": "O fio que chega em \"%s\" usa uma porta que não existe mais (\"%s\")." % [mp["nome"], f[3]]})
		elif not CowTipos.compativel(td, tp):
			r.append({"no": f[2], "texto": "\"%s\" espera %s, mas o fio traz %s." % [f[3], CowTipos.nome(tp), CowTipos.nome(td)]})
	if g.tipo == "regra" and not tem_comeco and not g.nos.is_empty():
		r.append({"no": "", "texto": "Esta regra não tem nenhum evento (uma caixinha QUANDO, azul: \"Ao ...\"), então nunca começa."})
	if g.tipo == "caixinha":
		var ciclo := _ciclo_de_caixinhas(g.id, [])
		if ciclo != "":
			r.append({"no": "", "texto": "A caixinha usa a si mesma por dentro (%s). Isso nunca terminaria." % ciclo})
	return r


func _ciclo_de_caixinhas(id: String, caminho: Array) -> String:
	if caminho.has(id):
		return " → ".join(caminho + [id])
	var cx: CowGrafo = caixinhas.get(id)
	if cx == null:
		return ""
	for u in cx.usa():
		var c := _ciclo_de_caixinhas(u, caminho + [id])
		if c != "":
			return c
	return ""


## Todas as caixinhas de que esta depende, mesmo as de dentro das de dentro.
func dependencias(cx_id: String, junta: Array = []) -> Array:
	var cx: CowGrafo = caixinhas.get(cx_id)
	if cx == null:
		return junta
	for u in cx.usa():
		if not junta.has(u):
			junta.append(u)
			dependencias(u, junta)
	return junta


## Quem usa esta caixinha (regras e outras caixinhas).
func quem_usa(cx_id: String) -> Array:
	var r := []
	for k: String in regras:
		if regras[k].usa().has(cx_id):
			r.append("regra:" + k)
	for k: String in caixinhas:
		if caixinhas[k].usa().has(cx_id):
			r.append("caixinha:" + k)
	return r


# --- arquivos ----------------------------------------------------------------------

func salvar(destino := "") -> bool:
	if destino != "":
		# sons gravados vão junto para a pasta nova
		# sons gravados e fontes vão junto para a pasta nova
		for sub_d: String in ["sons", "fontes"]:
			if pasta != "" and destino != pasta and DirAccess.dir_exists_absolute(pasta.path_join(sub_d)):
				DirAccess.make_dir_recursive_absolute(destino.path_join(sub_d))
				for f in DirAccess.get_files_at(pasta.path_join(sub_d)):
					DirAccess.copy_absolute(pasta.path_join(sub_d).path_join(f), destino.path_join(sub_d).path_join(f))
		pasta = destino
		CowSom.pasta = pasta
	if pasta == "":
		return false
	for sub in ["modelos", "regras", "caixinhas", "mundos", "pecas"]:
		DirAccess.make_dir_recursive_absolute(pasta.path_join(sub))
	var cab := {"formato": FORMATO, "nome": nome, "calendario": calendario, "mundo_inicial": mundo_inicial, "letras": letras,
		"materiais": _materiais_json(), "cores": _cores_json(), "efeitos": efeitos, "pinceis": pinceis, "carimbos": CowTipos.para_json(carimbos), "telas": telas, "conversas": conversas, "componentes": componentes, "som_opcoes": som_opcoes, "poderes": poderes, "camadas_ui": camadas_ui, "biomas": biomas, "climas": climas, "liquidos": liquidos, "favoritos": favoritos, "organizacao": organizacao,
		"cameras": CowTipos.para_json(cameras), "camera_inicial": camera_inicial, "estilos_letra": estilos_letra, "fontes_uso": fontes_uso,
		"animacoes": animacoes, "esqueletos": esqueletos, "sons": sons, "musicas": musicas, "cenas": cenas, "mentes": mentes, "controles": controles, "fisica": fisica, "bancos": bancos, "missoes": missoes, "conversa_tela": conversa_tela,
		"mundo": CowTipos.para_json(modelos[MUNDO])}
	for k: String in _extras:
		if not cab.has(k):
			cab[k] = _extras[k]
	if not _gravar(pasta.path_join("projeto.cow.json"), cab):
		return false
	_limpar(pasta.path_join("modelos"), modelos.keys().filter(func(k: String) -> bool: return k != MUNDO), ".json")
	_limpar(pasta.path_join("regras"), regras.keys(), ".json")
	_limpar(pasta.path_join("caixinhas"), caixinhas.keys(), ".json")
	_limpar(pasta.path_join("mundos"), mundos.keys(), ".json")
	for k: String in modelos:
		if k != MUNDO:
			_gravar(pasta.path_join("modelos/%s.json" % k), CowTipos.para_json(modelos[k]))
	for k: String in regras:
		_gravar(pasta.path_join("regras/%s.json" % k), regras[k].para_json())
	for k: String in caixinhas:
		_gravar(pasta.path_join("caixinhas/%s.json" % k), caixinhas[k].para_json())
	for k: String in mundos:
		var w: Dictionary = mundos[k]
		var sem: Dictionary = w.duplicate()
		sem.erase("guardadas")
		_gravar(pasta.path_join("mundos/%s.json" % k), CowTipos.para_json(sem))
		# mundo aberto: cada região feita fora da janela do editor num arquivo (mundos/<id>/r_i_j.json)
		var g: Dictionary = w.get("guardadas", {})
		var dir_r := pasta.path_join("mundos").path_join(k)
		if g.is_empty() and not DirAccess.dir_exists_absolute(dir_r):
			continue
		DirAccess.make_dir_recursive_absolute(dir_r)
		var ficam: Array = []
		for kk: String in g:
			var reg := CowMundoAberto.de_chave(kk)
			var nome_arq := "r_%d_%d" % [reg.x, reg.y]
			ficam.append(nome_arq)
			CowArquivo.gravar(dir_r.path_join(nome_arq + ".json"), JSON.stringify(CowTipos.para_json(g[kk])))
		_limpar(dir_r, ficam, ".json")
	return true


static func abrir(origem: String) -> CowProjeto:
	var cab: Variant = _ler(origem.path_join("projeto.cow.json"))
	if not (cab is Dictionary):
		return null
	var p := CowProjeto.new()
	p.formato_lido = int(cab.get("formato", 1))
	if p.formato_lido > FORMATO:
		return p  # vazio, só com o formato: quem abre avisa e não usa
	cab = migrar(cab)
	p.pasta = origem
	p.nome = str(cab.get("nome", origem.get_file()))
	p.calendario.merge(cab.get("calendario", {}), true)
	p.mundo_inicial = str(cab.get("mundo_inicial", ""))
	p.letras.merge(cab.get("letras", {}), true)
	for k: String in cab.get("materiais", {}):
		p.materiais[int(k)] = cab["materiais"][k]
	for k: String in cab.get("cores", {}):
		var c: Dictionary = cab["cores"][k]
		var rgb: Array = c.get("cor", [1, 1, 1])
		p.cores[int(k)] = {"nome": str(c.get("nome", "Cor")), "cor": Color(rgb[0], rgb[1], rgb[2])}
	for k: String in cab.get("efeitos", {}):
		p.efeitos[k] = cab["efeitos"][k]
	for k: String in cab.get("telas", {}):
		p.telas[k] = cab["telas"][k]
	for k: String in cab.get("conversas", {}):
		p.conversas[k] = cab["conversas"][k]
	for k: String in cab.get("componentes", {}):
		p.componentes[k] = cab["componentes"][k]
	p.camadas_ui = (cab.get("camadas_ui", []) as Array).duplicate(true)
	for k: String in cab.get("biomas", {}):
		p.biomas[k] = cab["biomas"][k]
	for k: String in cab.get("climas", {}):
		p.climas[k] = cab["climas"][k]
	for k: String in cab.get("liquidos", {}):
		p.liquidos[k] = cab["liquidos"][k]
	for k: String in cab.get("estilos_letra", {}):
		p.estilos_letra[k] = cab["estilos_letra"][k]
	for k: String in cab.get("fontes_uso", {}):
		p.fontes_uso[k] = str(cab["fontes_uso"][k])
	for k: String in cab.get("cameras", {}):
		p.cameras[k] = CowTipos.de_json(cab["cameras"][k])
	p.camera_inicial = str(cab.get("camera_inicial", ""))
	p.favoritos = (cab.get("favoritos", []) as Array).duplicate()
	if cab.get("organizacao") is Dictionary:
		p.organizacao = (cab["organizacao"] as Dictionary).duplicate(true)
	CowLiquido.publicar(p)
	for k: String in cab.get("poderes", {}):
		p.poderes[k] = cab["poderes"][k]
	if cab.get("som_opcoes") is Dictionary:
		p.som_opcoes.merge(cab["som_opcoes"], true)
	for k: String in cab.get("pinceis", {}):
		p.pinceis[k] = cab["pinceis"][k]
	for k: String in cab.get("animacoes", {}):
		p.animacoes[k] = cab["animacoes"][k]
	for k: String in cab.get("esqueletos", {}):
		p.esqueletos[k] = cab["esqueletos"][k]
	for k: String in cab.get("sons", {}):
		p.sons[k] = cab["sons"][k]
	for k: String in cab.get("musicas", {}):
		p.musicas[k] = cab["musicas"][k]
	for k: String in cab.get("cenas", {}):
		p.cenas[k] = cab["cenas"][k]
	for k: String in cab.get("mentes", {}):
		p.mentes[k] = cab["mentes"][k]
	for k: String in cab.get("bancos", {}):
		p.bancos[k] = cab["bancos"][k]
	for k: String in cab.get("missoes", {}):
		p.missoes[k] = cab["missoes"][k]
	p.conversa_tela = str(cab.get("conversa_tela", ""))
	if cab.get("controles") is Dictionary:
		p.controles.merge(cab["controles"], true)
	if cab.get("fisica") is Dictionary:
		p.fisica.merge(cab["fisica"], true)
	for k: String in cab.get("carimbos", {}):
		p.carimbos[k] = CowTipos.de_json(cab["carimbos"][k])
	for k: String in cab:
		if not k in CONHECIDAS:
			p._extras[k] = cab[k]
	p.aplicar_catalogo()
	if cab.has("mundo"):
		p.modelos[MUNDO] = _modelo_limpo(CowTipos.de_json(cab["mundo"]))
		p.modelos[MUNDO]["id"] = MUNDO
	for d in _ler_pasta(origem.path_join("modelos")):
		var m := _modelo_limpo(CowTipos.de_json(d))
		p.modelos[m["id"]] = m
	for d in _ler_pasta(origem.path_join("regras")):
		var g := CowGrafo.de_json(d)
		g.tipo = "regra"
		p.regras[g.id] = g
	for d in _ler_pasta(origem.path_join("caixinhas")):
		var g := CowGrafo.de_json(d)
		g.tipo = "caixinha"
		p.caixinhas[g.id] = g
	for d in _ler_pasta(origem.path_join("mundos")):
		var w: Dictionary = CowTipos.de_json(d)
		var wid := str(w.get("id", ""))
		p.mundos[wid] = w
		var dir_r := DirAccess.open(origem.path_join("mundos").path_join(wid))
		if dir_r != null:
			var g := {}
			for arq in dir_r.get_files():
				if arq.begins_with("r_") and arq.ends_with(".json"):
					var partes := arq.trim_prefix("r_").trim_suffix(".json").split("_")
					var rd: Variant = _ler(origem.path_join("mundos").path_join(wid).path_join(arq))
					if partes.size() == 2 and rd is Dictionary:
						g["%d,%d" % [int(partes[0]), int(partes[1])]] = CowTipos.de_json(rd)
			if not g.is_empty():
				w["guardadas"] = g
	p.atualizar_pecas()
	Catalogo.folha_do_projeto(p)
	CowFontes.esquecer()
	return p


## Olha de novo a pasta "pecas" (depois de salvar uma peça no espaço Peças).
func atualizar_pecas() -> void:
	pecas.clear()
	var dir := DirAccess.open(pasta.path_join("pecas"))
	if dir:
		for f in dir.get_files():
			if f.ends_with(".cow.json"):
				pecas[f.trim_suffix(".cow.json")] = pasta.path_join("pecas").path_join(f)


static func _modelo_limpo(m: Dictionary) -> Dictionary:
	var base := novo_modelo_vazio(str(m.get("id", "")), str(m.get("nome", "")))
	base.merge(m, true)
	return base


## Copia caixinhas (com tudo de que dependem) para a pasta de outro projeto ou de uma biblioteca.
func exportar_caixinhas(ids: Array, destino: String) -> Array:
	var todas := []
	for id in ids:
		if not todas.has(id):
			todas.append(id)
		for d in dependencias(id):
			if not todas.has(d):
				todas.append(d)
	DirAccess.make_dir_recursive_absolute(destino.path_join("caixinhas"))
	for id in todas:
		if caixinhas.has(id):
			_gravar(destino.path_join("caixinhas/%s.json" % id), caixinhas[id].para_json())
	return todas


## Traz as caixinhas de outra pasta. Se já existe uma com o mesmo id, fica a de versão maior.
func importar_caixinhas(origem: String) -> Array:
	var vindas := []
	for d in _ler_pasta(origem.path_join("caixinhas")):
		var g := CowGrafo.de_json(d)
		g.tipo = "caixinha"
		if caixinhas.has(g.id) and caixinhas[g.id].versao >= g.versao:
			continue
		caixinhas[g.id] = g
		vindas.append(g.id)
	return vindas


## Grava sem risco de deixar o arquivo pela metade: escreve ao lado (.tmp), confere e só então troca.
## Se o computador desligar no meio, fica o arquivo de antes, inteiro.
static func _gravar(caminho: String, dados: Variant) -> bool:
	return CowArquivo.gravar(caminho, JSON.stringify(dados, "\t"))


## As chaves do cabeçalho que este Studio conhece (as outras são guardadas e voltam ao salvar).
const CONHECIDAS := ["formato", "nome", "calendario", "mundo_inicial", "letras", "materiais", "cores", "efeitos", "pinceis",
	"carimbos", "telas", "conversas", "componentes", "som_opcoes", "poderes", "camadas_ui", "biomas", "climas", "liquidos", "estilos_letra", "fontes_uso",
	"favoritos", "organizacao", "animacoes", "esqueletos", "sons", "musicas", "cenas", "mentes", "controles", "fisica", "bancos", "missoes",
	"conversa_tela", "mundo", "cameras", "camera_inicial"]


## Leva um cabeçalho de formato antigo até o formato de agora, passo a passo.
static func migrar(cab: Dictionary) -> Dictionary:
	var f := int(cab.get("formato", 1))
	while f < FORMATO and _MIGRACOES.has(f):
		cab = (_MIGRACOES[f] as Callable).call(cab)
		f += 1
		cab["formato"] = f
	return cab


static func _ler(caminho: String) -> Variant:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return v


static func _ler_pasta(caminho: String) -> Array:
	var r := []
	var dir := DirAccess.open(caminho)
	if dir == null:
		return r
	var arqs := dir.get_files()
	arqs.sort()
	for f in arqs:
		if f.ends_with(".json") and not f.ends_with(".cow.json"):
			var d: Variant = _ler(caminho.path_join(f))
			if d is Dictionary:
				if not d.has("id"):
					d["id"] = f.trim_suffix(".json")
				r.append(d)
	return r


## Apaga os arquivos que não estão mais no projeto (recurso apagado ou renomeado).
static func _limpar(caminho: String, ficam: Array, fim: String) -> void:
	var dir := DirAccess.open(caminho)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(fim) and not f.ends_with(".cow.json") and not ficam.has(f.trim_suffix(fim)):
			dir.remove(f)


## Põe os materiais e as cores deste projeto no catálogo (peças, mundo e jogo passam a usar).
func aplicar_catalogo() -> void:
	CowSom.pasta = pasta
	Catalogo.do_projeto = materiais
	Catalogo.cores_do_projeto = cores


func _materiais_json() -> Dictionary:
	var r := {}
	for k: int in materiais:
		r[str(k)] = materiais[k]
	return r


func _cores_json() -> Dictionary:
	var r := {}
	for k: int in cores:
		var c: Color = cores[k]["cor"]
		r[str(k)] = {"nome": cores[k]["nome"], "cor": [c.r, c.g, c.b]}
	return r
