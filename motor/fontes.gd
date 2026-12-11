class_name CowFontes
## As fontes do projeto: arquivos .ttf, .otf, .woff e .woff2 na pasta "fontes" do projeto (vão junto ao
## salvar em outra pasta e ao exportar). Cada elemento de tela escolhe a sua ("letra"); sem escolher, vale a
## fonte do Studio.

const EXTENSOES := ["ttf", "otf", "woff", "woff2"]
## Onde cada estilo de letra pode valer (Telas › Letras): o que cada tela, conversa e texto no mundo usa
## quando o elemento não escolhe um.
const USOS := [["interface", "Interfaces e menus"], ["hud", "HUD"], ["inventarios", "Inventários"], ["dialogos", "Diálogos"], ["titulos", "Títulos"], ["mundo", "Textos no mundo"]]
const PADRAO := {"nome": "Letra", "arquivo": "", "espaco": 0.0, "contorno": 0.0, "cor_contorno": "#000000cc", "sombra": 0.0, "cor_sombra": "#00000099", "alternativas": []}

static var _cache := {}  ## caminho -> FontFile
static var _estilos := {}  ## chave do estilo -> {"fonte": Font, "contorno", "cor_contorno", "sombra", "cor_sombra"}


## Os nomes dos arquivos de fonte do projeto, em ordem.
static func lista(projeto: CowProjeto) -> Array:
	var r := []
	if projeto == null or projeto.pasta == "":
		return r
	var dir := projeto.pasta.path_join("fontes")
	if not DirAccess.dir_exists_absolute(dir):
		return r
	for f in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() in EXTENSOES:
			r.append(f)
	r.sort()
	return r


## A fonte "nome" do projeto (o nome do arquivo, com ou sem extensão), ou null se não tem.
static func fonte(projeto: CowProjeto, nome: String) -> Font:
	if nome == "" or projeto == null or projeto.pasta == "":
		return null
	var arq := nome
	if arq.get_extension() == "":
		for f: String in lista(projeto):
			if f.get_basename() == nome:
				arq = f
				break
	var caminho := projeto.pasta.path_join("fontes").path_join(arq)
	if _cache.has(caminho):
		return _cache[caminho]
	if not FileAccess.file_exists(caminho):
		return null
	var ff := FontFile.new()
	if ff.load_dynamic_font(caminho) != OK:
		_cache[caminho] = null
		return null
	_cache[caminho] = ff
	return ff


## Copia um arquivo de fonte para a pasta "fontes" do projeto. Devolve o nome dele lá ("" se não deu).
static func trazer(projeto: CowProjeto, caminho: String) -> String:
	if projeto == null or projeto.pasta == "" or not FileAccess.file_exists(caminho):
		return ""
	if caminho.get_extension().to_lower() not in EXTENSOES:
		return ""
	var ff := FontFile.new()
	if ff.load_dynamic_font(caminho) != OK:
		return ""
	var dir := projeto.pasta.path_join("fontes")
	DirAccess.make_dir_recursive_absolute(dir)
	var nome := caminho.get_file()
	if DirAccess.copy_absolute(caminho, dir.path_join(nome)) != OK:
		return ""
	_cache.erase(dir.path_join(nome))
	return nome


## Esquece as fontes carregadas (outro projeto aberto, arquivo trocado).
static func esquecer() -> void:
	_cache.clear()
	_estilos.clear()


static func novo_estilo(nome: String) -> Dictionary:
	var e := PADRAO.duplicate(true)
	e["nome"] = nome
	return e


## O estilo de letra pronto para desenhar: {"fonte": Font (com espaço e alternativas), "contorno", "cor_contorno",
## "sombra", "cor_sombra"}; vazio quando não há estilo (fica a fonte do Studio, sem nada).
static func estilo(projeto: CowProjeto, id: String, padrao: Font) -> Dictionary:
	if projeto == null or id == "" or not projeto.estilos_letra.has(id):
		return {}
	var e: Dictionary = projeto.estilos_letra[id]
	var chave := "%s|%s|%d" % [projeto.pasta, id, str(e).hash()]
	if _estilos.has(chave):
		return _estilos[chave]
	var base: Font = fonte(projeto, str(e.get("arquivo", "")))
	if base == null:
		base = padrao
	var fv := FontVariation.new()
	fv.base_font = base
	fv.spacing_glyph = int(float(e.get("espaco", 0.0)))
	# as alternativas, para as letras que a fonte não tem; por último a do Studio
	var alt: Array[Font] = []
	for a: Variant in e.get("alternativas", []):
		var fa := fonte(projeto, str(a))
		if fa:
			alt.append(fa)
	if padrao and base != padrao:
		alt.append(padrao)
	if base is FontFile:
		(base as FontFile).fallbacks = alt
	var r := {"fonte": fv, "contorno": float(e.get("contorno", 0.0)), "cor_contorno": Color.from_string(str(e.get("cor_contorno", "#000000cc")), Color(0, 0, 0, 0.8)),
		"sombra": float(e.get("sombra", 0.0)), "cor_sombra": Color.from_string(str(e.get("cor_sombra", "#00000099")), Color(0, 0, 0, 0.6))}
	_estilos[chave] = r
	return r


## O estilo de um uso ("hud", "dialogos"...) no projeto.
static func do_uso(projeto: CowProjeto, uso: String, padrao: Font) -> Dictionary:
	if projeto == null:
		return {}
	var id := str(projeto.fontes_uso.get(uso, ""))
	if id == "" and uso != "interface":
		id = str(projeto.fontes_uso.get("interface", ""))
	return estilo(projeto, id, padrao)


## Que uso vale para um elemento numa tela: o que ele escolheu, o "titulo", o da tela, o do tipo de elemento.
static func uso_de(el: Dictionary, tela: Dictionary) -> String:
	if bool((tela.get("no_mundo", {}) as Dictionary).get("ligado", false)):
		return "mundo"
	var u := str(tela.get("uso", ""))
	if str(el.get("tipo", "")) == "respostas":
		return "dialogos"
	if u == "" and str(el.get("tipo", "")) == "grade":
		return "inventarios"
	return u if u != "" else "interface"


## O aviso de licença das fontes do projeto (vai junto no jogo exportado).
static func aviso_licenca(projeto: CowProjeto) -> String:
	var l := lista(projeto)
	if l.is_empty():
		return ""
	return "Fontes usadas neste jogo (pasta jogo/fontes): %s.\nCada fonte tem a licença de quem a fez: confira se ela deixa ser distribuída junto com o jogo (muitas, como as da licença OFL, deixam; ponha o arquivo da licença na pasta fontes).\n" % ", ".join(l)
