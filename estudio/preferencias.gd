class_name CowPreferencias
## As preferências da interface do Studio (não do projeto): escala, tamanho do texto, como mostrar as
## explicações, o tamanho e o que fica aberto de cada painel em cada estúdio, as seções abertas e os
## atalhos. Ficam num arquivo da pasta do usuário e valem para todos os projetos.

const ARQUIVO := "user://interface.json"

## Os atalhos que dá para trocar: ação -> [nome que aparece, tecla padrão].
const ACOES := {
	"testar": ["Testar o jogo / parar", "F5"],
	"salvar": ["Salvar o projeto", "Ctrl+S"],
	"pesquisar": ["Pesquisar (o que você quer fazer?)", "Ctrl+K"],
	"explorador": ["Mostrar ou esconder o explorador", "Ctrl+B"],
	"inspetor": ["Mostrar ou esconder o inspetor", "Ctrl+I"],
	"painel_baixo": ["Mostrar ou esconder o painel de baixo", "Ctrl+J"],
	"ajuda": ["Abrir o Manual", "F1"],
	"pecas": ["Ir para Peças", "Ctrl+1"],
	"materiais": ["Ir para Materiais", "Ctrl+2"],
	"efeitos": ["Ir para Efeitos", "Ctrl+3"],
	"animacao": ["Ir para Animação", "Ctrl+4"],
	"som": ["Ir para Som", "Ctrl+5"],
	"mundo": ["Ir para Mundo", "Ctrl+6"],
	"logica": ["Ir para Lógica", "Ctrl+7"],
	"ia": ["Ir para IA", "Ctrl+8"],
	"telas": ["Ir para Telas", "Ctrl+9"],
}

const EXPLICACOES := ["compactas", "abertas", "escondidas"]
const NOMES_EXPLICACOES := {"compactas": "Uma linha (clique para ler tudo)", "abertas": "Sempre inteiras", "escondidas": "Escondidas (só ao passar o mouse)"}

static var dados := {}
static var _lido := false
## O estúdio aberto agora: as seções lembram aberto/fechado por estúdio.
static var espaco_atual := ""


static func _ler() -> void:
	if _lido:
		return
	_lido = true
	dados = {}
	if FileAccess.file_exists(ARQUIVO):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		if j is Dictionary:
			dados = j


static func gravar() -> void:
	_ler()
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(dados, "\t"))


static func ler(chave: String, padrao: Variant) -> Variant:
	_ler()
	var v: Variant = dados.get(chave, padrao)
	if padrao is float and (v is float or v is int):
		return float(v)
	if typeof(v) != typeof(padrao) and padrao != null:
		return padrao
	return v


static func mudar(chave: String, valor: Variant) -> void:
	_ler()
	dados[chave] = valor
	gravar()


## Quanto a interface toda cresce (1 = normal).
static func escala() -> float:
	return clampf(float(ler("escala", 1.0)), 0.75, 2.0)


## Quanto o texto cresce (1 = normal), por cima da escala.
static func texto() -> float:
	return clampf(float(ler("texto", 1.0)), 0.8, 1.5)


static func tam(px: int) -> int:
	return maxi(int(round(px * texto())), 8)


static func explicacoes() -> String:
	var e := str(ler("explicacoes", "compactas"))
	return e if e in EXPLICACOES else "compactas"


# --- painéis ------------------------------------------------------------------------------

static func painel(espaco: String, chave: String, padrao: Variant) -> Variant:
	_ler()
	var p: Variant = (dados.get("paineis", {}) as Dictionary).get(espaco, {})
	if not (p is Dictionary):
		return padrao
	var v: Variant = p.get(chave, padrao)
	if padrao is float and (v is float or v is int):
		return float(v)
	if padrao is bool and not (v is bool):
		return padrao
	return v


static func mudar_painel(espaco: String, chave: String, valor: Variant) -> void:
	_ler()
	if not (dados.get("paineis") is Dictionary):
		dados["paineis"] = {}
	var ps: Dictionary = dados["paineis"]
	if not (ps.get(espaco) is Dictionary):
		ps[espaco] = {}
	ps[espaco][chave] = valor
	gravar()


## Volta todos os painéis e seções para como vêm.
static func restaurar_organizacao() -> void:
	_ler()
	dados.erase("paineis")
	dados.erase("secoes")
	gravar()


# --- seções -------------------------------------------------------------------------------

static func secao_aberta(chave: String, padrao: bool) -> bool:
	_ler()
	var s: Variant = dados.get("secoes", {})
	if s is Dictionary and s.has(chave):
		return bool(s[chave])
	return padrao


static func lembrar_secao(chave: String, aberta: bool) -> void:
	_ler()
	if not (dados.get("secoes") is Dictionary):
		dados["secoes"] = {}
	dados["secoes"][chave] = aberta
	gravar()


# --- atalhos ------------------------------------------------------------------------------

static func atalho(acao: String) -> String:
	_ler()
	var a: Variant = dados.get("atalhos", {})
	if a is Dictionary and a.has(acao):
		return str(a[acao])
	return str(ACOES.get(acao, ["", ""])[1])


static func mudar_atalho(acao: String, tecla: String) -> void:
	_ler()
	if not (dados.get("atalhos") is Dictionary):
		dados["atalhos"] = {}
	dados["atalhos"][acao] = tecla
	gravar()


## O texto de uma tecla apertada, do jeito dos atalhos ("Ctrl+Shift+K", "F5").
static func texto_da_tecla(ev: InputEventKey) -> String:
	var partes: Array = []
	if ev.ctrl_pressed or ev.meta_pressed:
		partes.append("Ctrl")
	if ev.shift_pressed:
		partes.append("Shift")
	if ev.alt_pressed:
		partes.append("Alt")
	var k := ev.physical_keycode if ev.keycode == KEY_NONE else ev.keycode
	if k in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]:
		return ""
	partes.append(OS.get_keycode_string(k))
	return "+".join(partes)


## Qual ação esta tecla faz ("" se nenhuma).
static func acao_da_tecla(ev: InputEventKey) -> String:
	var t := texto_da_tecla(ev)
	if t == "":
		return ""
	for acao: String in ACOES:
		if atalho(acao).to_lower() == t.to_lower():
			return acao
	return ""


## Para os testes: esquecer o que foi lido (o arquivo pode ter mudado).
static func recarregar() -> void:
	_lido = false
	_ler()
