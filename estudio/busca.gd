class_name CowBusca
extends PopupPanel
## A janelinha para pôr uma caixinha no quadro: procurar pelo nome, ver o que ela faz, escolher.

signal escolheu(op: String)

const MAIS_USADAS := ["ev.nascer", "ev.cada", "ev.receber", "ev.novo_dia", "ctl.se", "ctl.esperar", "dado.ler", "dado.mudar",
	"dado.somar", "com.emitir", "com.registrar", "log.comparar", "mat.somar", "mat.aleatorio", "ent.criar", "ent.destruir", "ctl.chance"]

## "O que você quer fazer?": as caixinhas agrupadas pela intenção, não pelo nome técnico.
const GRUPOS := [
	["Quando alguma coisa acontecer", "O começo de toda regra: nascer, a cada tantos segundos, receber um aviso, apertar uma tecla…",
		["ev.nascer", "ev.cada", "ev.receber", "ev.interagir", "ev.tecla", "ev.mudou", "ev.novo_dia", "ev.nova_hora", "ev.nova_estacao", "ev.entrar_estado", "ev.sair_estado", "ev.morrer", "ev.quadro"]],
	["Tomar uma decisão", "Fazer uma coisa ou outra conforme uma condição, ou na sorte.",
		["ctl.se", "log.comparar", "ctl.chance", "ctl.escolher", "log.e", "log.ou", "log.nao", "log.entre", "log.vazio", "mat.sorte", "log.sim_nao"]],
	["Alterar alguma coisa", "Mudar valores, estados e a aparência.",
		["dado.somar", "dado.mudar", "ctl.mudar_estado", "jog.aparencia", "dado.apagar"]],
	["Saber um valor", "Ler o que uma entidade guarda, quem é, onde está, que horas são.",
		["dado.ler", "ent.eu", "ent.mundo", "ent.nome", "esp.posicao", "tmp.calendario", "tmp.agora", "dado.tem", "ent.existe", "ent.modelo", "ent.e_do_modelo", "dado.guardado"]],
	["Fazer um cálculo", "Contas, números sorteados e textos.",
		["mat.somar", "mat.subtrair", "mat.multiplicar", "mat.dividir", "mat.formula", "mat.aleatorio", "mat.porcentagem", "mat.limitar", "mat.min", "mat.max", "mat.arredondar", "mat.numero", "mat.interpolar", "mat.mapear", "mat.resto", "mat.potencia", "mat.raiz", "mat.abs", "txt.juntar", "txt.texto", "txt.contem"]],
	["Criar ou destruir alguma coisa", "Fazer nascer entidades novas, copiar, destruir.",
		["ent.criar", "ent.destruir", "ent.copiar", "ent.dar_nome"]],
	["Movimentar alguma coisa", "Andar, ir até um lugar, pôr em outro lugar.",
		["esp.mover", "esp.ir_para", "esp.caminhar", "esp.colocar", "esp.virar_para", "esp.direcao", "esp.somar", "esp.ponto", "esp.partes", "esp.seguir_caminho", "esp.parar_caminho", "esp.no_caminho", "esp.ponto_caminho", "ev.fim_caminho", "ev.bateu_caminho"]],
	["Encontrar alguma coisa", "Quem está perto, o mais perto, todos de um tipo, quem tem mais.",
		["esp.mais_perto", "esp.perto", "ent.todas", "ent.contar", "ent.filtrar", "ent.maior", "ent.menor", "esp.distancia", "esp.dentro"]],
	["Repetir uma ação", "Fazer várias vezes, para cada um de uma lista, ou enquanto algo for verdade.",
		["ctl.repetir", "ctl.para_cada", "ctl.enquanto", "ctl.interromper"]],
	["Esperar e organizar", "Esperar um tempo, fazer em ordem, só uma vez, guardar um valor no caminho.",
		["ctl.esperar", "ctl.sequencia", "ctl.uma_vez", "ctl.guardar", "tmp.ir_hora", "tmp.passar", "tmp.pausar_jogo", "tmp.pausado", "tmp.velocidade"]],
	["Avisar e conversar", "Avisar outras entidades, interagir, escrever no registro.",
		["com.emitir", "ent.interagir", "com.registrar"]],
	["Jogador e câmera", "Teclado, a direção das setas, o que a câmera segue e o zoom.",
		["jog.direcao", "jog.tecla", "jog.camera", "jog.zoom", "jog.zoom_agora", "jog.material", "jog.aparencia", "jog.camera_angulo"]],
	["Telas e conversas", "Abrir e fechar telas (inventário, menu), avisos, balões de fala e conversas com escolhas.",
		["ui.abrir", "ui.fechar", "ui.alternar", "ui.aberta", "ui.aviso", "ui.balao", "conv.iniciar", "conv.entre", "conv.falando", "ev.receber", "ui.numero", "ui.camada", "ui.deslocar", "ui.parametro", "ui.ler_parametro"]],
	["Combate e poderes", "Projéteis, áreas de impacto, empurrões, efeitos por um tempo, recarga, interromper, tremer a tela.",
		["cmb.lancar", "ev.acertar", "ev.ser_acertado", "ev.bater", "cmb.area", "cmb.empurrar", "cmb.mudar_por", "cmb.pronto", "cmb.interromper", "cmb.olhando", "jog.combo", "jog.tremer", "fx.mostrar"]],
	["Gerar o mundo", "Morros, ilhas, biomas e florestas feitos por regras: ruído, altura, pintar o chão, pincéis e carimbos.",
		["ev.gerar", "ter.cada_casa", "ter.ruido", "ter.altura", "ter.mudar_altura", "ter.pintar", "ter.chao", "ter.inclinacao", "ter.pincel", "ter.carimbo", "ter.tamanho", "ter.pintar_regras"]],
	["Biomas, líquidos e clima", "Gerar com biomas, saber o bioma e o líquido de um lugar, pintar, mudar o clima, a luz e o ar.",
		["ter.gerar_biomas", "ter.bioma", "ter.valor_bioma", "ter.pintar_bioma", "ev.bioma", "ter.liquido", "ter.valor_liquido", "ter.pintar_liquido", "fx.clima", "fx.clima_agora", "ev.clima", "fx.luz_ar", "fx.luz_bioma", "fx.vento", "fx.vento_lugar", "fx.cor_cena", "fx.cor_cena_lugar"]],
	["Mundos", "Ir para outro mundo (a casa por dentro, a masmorra), saber em qual está, e o que acontece ao chegar ou quando uma região volta.",
		["jog.ir_mundo", "jog.mundo_atual", "ev.chegar_mundo", "ev.acordar"]],
	["Regiões", "Saber quando alguém entra ou sai de uma área desenhada no mapa e ler os valores dela.",
		["ev.entrar_regiao", "ev.sair_regiao", "ev.na_regiao", "reg.dentro", "reg.em", "reg.valor", "reg.quantos", "reg.centro"]],
	["Turnos e execução", "Combate por turnos, cartas, tabuleiro, estratégia: filas de quem joga, iniciativa, fases, rodadas, pontos de ação, ações ao mesmo tempo e pausas.",
		["tur.criar", "tur.comecar", "tur.passar", "tur.fase", "tur.pronto", "tur.parar", "tur.vez", "tur.e_vez", "tur.gastar", "tur.entrar", "tur.sair", "tur.participantes", "tur.planejar", "tur.resolver", "tur.pausar", "ev.vez", "ev.rodada", "ev.fase", "ev.fim_turnos", "ev.acao_plano"]],
	["Câmera", "Trocar de câmera aos poucos (terceira pessoa, primeira pessoa, de cima, de lado, as suas), mudar uma coisa dela, olhar para algo e voltar, limites, e mostrar ou esconder coisas.",
		["jog.usar_camera", "jog.voltar_camera", "jog.mudar_camera", "jog.ler_camera", "jog.olhar_para", "jog.voltar_seguir", "jog.limites_camera", "jog.prender_mouse", "jog.mouse_preso", "jog.camera_caminho", "jog.camera", "jog.zoom", "jog.girar_camera", "jog.tremer", "jog.camera_angulo", "fx.visao"]],
	["Construir", "Paredes, pisos, telhados, portas e janelas pelas regras; ver se uma coisa cabe num lugar.",
		["ter.cavar_rocha", "ter.por_rocha", "ter.tem_rocha", "ter.mudar_capim", "ter.capim", "con.parede", "con.piso", "con.telhado", "con.abertura", "con.livre", "con.onde_pisa", "con.coberto", "con.previa", "con.grade", "con.conectar"]],
	["Animação", "Tocar e parar animações, mudar a velocidade, mexer uma parte (olhar, apontar) e saber quando passa por uma marca.",
		["anim.tocar", "anim.parar", "anim.tocando", "anim.velocidade", "anim.tempo", "anim.mexer", "anim.soltar", "ev.marca", "ev.fim_animacao"]],
	["Cenas", "Cinemáticas: tocar e parar uma cena, saber se há uma tocando e quando ela acaba.",
		["cena.tocar", "cena.parar", "cena.em", "ev.fim_cena"]],
	["Missões", "Começar, concluir e falhar missões, cumprir objetivos, ver como está e o que falta. Os objetivos se conferem sozinhos (Telas › Missões).",
		["mis.comecar", "mis.concluir", "mis.falhar", "mis.cumprir", "mis.estado", "mis.objetivos", "mis.ativas", "ev.missao"]],
	["Salvar e dados", "Salvar e carregar o jogo em espaços, configurações, histórico, contagens e bancos de dados (tabelas que você preenche).",
		["dado.salvar_jogo", "dado.carregar_jogo", "jog.novo_jogo", "jog.sair", "dado.save", "dado.saves", "dado.apagar_save", "ev.carregar", "dado.configurar", "dado.configuracao", "dado.anotar", "dado.historico", "dado.contar", "dado.contagem", "banco.valor", "banco.linha", "banco.linhas", "banco.sortear", "banco.coluna"]],
	["Física", "Pular, impulso, força contínua (vento, correnteza), corda, saber se está no chão, quando encosta em algo. Massa, atrito, quica e gravidade são propriedades.",
		["fis.pular", "fis.impulso", "fis.forca", "fis.corda", "fis.no_chao", "fis.velocidade", "fis.parar", "ev.encostar", "ev.bater", "fis.girar", "fis.ligar", "fis.motor", "fis.pistao", "fis.ligacao_info", "fis.desligar", "ev.romper"]],
	["Controles", "Teclas, ações com nome (Controles), controle de videogame, mouse, mira e câmera.",
		["ev.tecla", "jog.tecla", "jog.direcao", "jog.mira", "jog.mouse", "jog.vibrar", "jog.girar_camera", "jog.camera", "jog.zoom"]],
	["Inteligência (IA)", "Mentes: decidir o que fazer, perceber quem chega, lembrar, contar boatos, gostar ou ter medo de alguém, andar em bando, fugir, aprender.",
		["ia.decidir", "ia.comportamento", "ia.nota", "ia.ligar", "ev.perceber", "ev.perder", "ia.percebe", "ia.percebidos", "ia.lembrar", "ia.lembranca", "ia.esquecer", "ia.contar", "ev.saber", "ia.relacao", "ia.mudar_relacao", "ia.preferido", "ia.entrar_grupo", "ia.sair_grupo", "ia.membros", "ia.no_grupo", "ia.bando", "ia.fugir", "ia.reforcar", "ia.aprendido", "ia.terminar", "ia.sinal", "ia.dar_ordem", "ia.ordem", "ia.lider", "ia.escolher_lider", "ia.reputacao", "ia.plano", "ia.estado_mente", "ia.ir_estado", "ia.por_que", "ia.por_quadro", "ev.planejou", "ev.estado_mente"]],
	["Som e música", "Tocar sons no lugar das coisas, sons que ficam tocando, e trocar a música.",
		["som.tocar", "som.parar", "som.prender", "som.nota", "som.musica", "som.pista", "som.parar_musica", "som.musica_agora"]],
	["Efeitos e aparência", "Fogo, fumaça, magia, trocar material e aparência, equipar peças no corpo.",
		["fx.mostrar", "fx.prender", "fx.distorcer", "fx.parar_distorcao", "jog.material", "fx.jeito_material", "fx.voltar_material", "fx.vento", "fx.vento_lugar", "fx.cor_cena", "fx.cor_cena_lugar", "fx.grade_letras", "jog.aparencia", "jog.tinta", "fx.equipar", "fx.desequipar", "fx.equipado"]],
	["Itens e inventários", "Guardar com pilhas, casas e peso; tirar; contar; pesar; passar de um para outro; ordenar, filtrar; receitas.",
		["it.guardar", "it.tirar", "it.quantos", "it.peso", "it.passar", "it.dividir", "it.ordenar", "it.filtrar", "it.tem_receita", "it.gastar"]],
	["Listas e tabelas", "Guardar e mexer em vários valores juntos.",
		["col.lista", "col.mais", "col.menos", "col.tamanho", "col.item", "col.contem", "col.sortear", "col.embaralhar", "col.ordenar", "col.soma", "col.juntar", "col.sem_repetir", "col.posicao", "col.pedaco", "tab.nova", "tab.pegar", "tab.por", "tab.nomes"]],
]

## O que costuma vir depois de cada caixinha (só sugestão: todas continuam na lista).
const DEPOIS := {
	"ev.nascer": ["dado.mudar", "ctl.mudar_estado", "jog.camera", "ctl.esperar", "com.registrar"],
	"ev.cada": ["dado.somar", "ctl.chance", "ctl.se", "esp.mais_perto", "ent.criar"],
	"ev.receber": ["dado.somar", "ctl.se", "com.registrar", "dado.mudar"],
	"ev.interagir": ["dado.somar", "ctl.se", "com.registrar", "ent.destruir", "jog.aparencia"],
	"ev.tecla": ["ent.interagir", "ent.criar", "com.emitir", "ctl.se"],
	"ev.quadro": ["esp.mover", "esp.ir_para", "ctl.se"],
	"ev.mudou": ["ctl.se", "com.registrar", "jog.aparencia"],
	"ev.novo_dia": ["dado.somar", "ctl.chance", "ctl.se", "ent.criar"],
	"ctl.se": ["dado.somar", "dado.mudar", "com.emitir", "com.registrar", "ent.destruir"],
	"ctl.chance": ["ent.criar", "dado.somar", "com.registrar"],
	"ctl.esperar": ["dado.mudar", "jog.aparencia", "ctl.mudar_estado", "ent.criar", "ent.destruir"],
}
const POR_TIPO := {
	"entidade": ["dado.ler", "ent.existe", "ent.interagir", "ent.destruir", "esp.distancia", "esp.posicao"],
	"num": ["log.comparar", "mat.somar", "mat.multiplicar", "dado.mudar"],
	"sim_nao": ["ctl.se", "log.e", "log.ou", "log.nao"],
	"lista": ["ctl.para_cada", "col.tamanho", "col.sortear", "ent.filtrar"],
	"ponto": ["esp.mover", "esp.colocar", "esp.distancia", "ent.criar"],
	"texto": ["com.registrar", "txt.juntar", "ctl.escolher"],
}


## Palavras do dia a dia -> caixinhas. Assim "quando uma coisa acontecer" acha os eventos.
const INTENCOES := {
	"quando": ["ev.receber", "ev.nascer", "ev.cada", "ev.mudou", "ev.interagir", "ev.tecla", "ctl.se"],
	"acontec": ["ev.receber", "ev.mudou", "ev.nascer", "com.emitir", "ctl.se"],
	"toda vez": ["ev.cada", "ev.receber", "ev.quadro"], "sempre": ["ev.cada", "ev.quadro"], "repet": ["ev.cada", "ctl.repetir", "ctl.enquanto", "ctl.para_cada"],
	"tempo": ["ev.cada", "ctl.esperar", "tmp.agora", "tmp.calendario"], "segundo": ["ev.cada", "ctl.esperar"], "esper": ["ctl.esperar"], "demor": ["ctl.esperar"],
	"se ": ["ctl.se", "log.comparar"], "condi": ["ctl.se", "log.comparar", "log.e", "log.ou"], "caso": ["ctl.se", "ctl.escolher"], "decid": ["ctl.se", "ctl.escolher", "ctl.chance", "ia.decidir"],
	"maior": ["log.comparar", "mat.max", "ent.maior"], "menor": ["log.comparar", "mat.min", "ent.menor"], "igual": ["log.comparar"],
	"sorte": ["ctl.chance", "mat.sorte", "mat.aleatorio", "col.sortear"], "aleat": ["mat.aleatorio", "ctl.chance", "col.sortear", "col.embaralhar"], "acaso": ["ctl.chance", "mat.aleatorio"], "chance": ["ctl.chance", "mat.sorte"],
	"guard": ["dado.mudar", "ctl.guardar", "dado.ler"], "atribut": ["dado.ler", "dado.mudar", "dado.somar"], "vida": ["dado.somar", "dado.ler", "dado.mudar"], "propried": ["dado.ler", "dado.mudar", "dado.somar", "ev.mudou"],
	"aument": ["dado.somar", "mat.somar"], "diminu": ["dado.somar", "mat.subtrair"], "subir": ["dado.somar", "con.onde_pisa", "esp.caminhar"], "baixar": ["dado.somar"], "tirar": ["dado.somar", "mat.subtrair", "col.menos"], "ganhar": ["dado.somar"], "perder": ["dado.somar"],
	"avis": ["com.emitir", "ev.receber", "com.registrar"], "mand": ["com.emitir"], "mensag": ["com.emitir", "com.registrar"], "comunic": ["com.emitir", "ev.receber"], "chamar": ["com.emitir"], "ouvir": ["ev.receber"], "receb": ["ev.receber"],
	"nasc": ["ev.nascer", "ent.criar"], "comec": ["ev.nascer"], "inicio": ["ev.nascer"], "morr": ["ev.morrer", "ent.destruir"], "matar": ["ent.destruir"], "sumir": ["ent.destruir"], "destru": ["ent.destruir"],
	"criar": ["ent.criar", "ent.copiar"], "aparec": ["ent.criar"], "spawn": ["ent.criar"], "copi": ["ent.copiar"],
	"perto": ["esp.perto", "esp.mais_perto", "esp.distancia"], "longe": ["esp.distancia"], "distan": ["esp.distancia", "esp.perto"], "procur": ["esp.mais_perto", "esp.perto", "ent.todas", "ent.filtrar"], "achar": ["esp.mais_perto", "ent.todas", "ent.filtrar"],
	"andar": ["esp.mover", "esp.ir_para", "esp.caminhar", "fx.visao"], "mover": ["esp.mover", "esp.ir_para", "esp.colocar"], "ir ": ["esp.ir_para"], "seguir": ["esp.ir_para"], "fugir": ["ia.fugir", "esp.mover", "esp.direcao"], "lugar": ["esp.ponto", "esp.posicao", "esp.colocar"], "onde": ["esp.posicao"],
	"dia": ["ev.novo_dia", "tmp.calendario", "tmp.ir_hora"], "noite": ["ev.nova_hora", "tmp.calendario", "tmp.ir_hora"], "hora": ["ev.nova_hora", "tmp.calendario", "tmp.ir_hora", "tmp.passar"],
	"descans": ["tmp.passar", "tmp.ir_hora"], "relógio": ["tmp.ir_hora", "tmp.passar", "tmp.calendario"], "amanhec": ["tmp.ir_hora"], "estac": ["ev.nova_estacao", "tmp.calendario", "fx.jeito_material"],
	"todos": ["ent.todas", "ctl.para_cada", "com.emitir"], "cada um": ["ctl.para_cada"], "lista": ["col.lista", "ctl.para_cada", "col.tamanho"], "quant": ["ent.contar", "col.tamanho"], "contar": ["ent.contar", "col.tamanho"],
	"escrev": ["com.registrar", "txt.juntar", "txt.texto"], "frase": ["txt.juntar"], "texto": ["txt.texto", "txt.juntar"], "registr": ["com.registrar"],
	"conta": ["mat.formula", "mat.somar", "mat.multiplicar"], "calcul": ["mat.formula"], "formula": ["mat.formula"], "porcent": ["mat.porcentagem", "ctl.chance"], "metade": ["mat.dividir", "mat.porcentagem"],
	"estado": ["ctl.mudar_estado", "ev.entrar_estado", "ev.sair_estado"], "modo": ["ctl.mudar_estado"], "dorm": ["ctl.mudar_estado", "ev.entrar_estado", "tmp.ir_hora", "tmp.passar"],
	"tecla": ["ev.tecla", "jog.tecla"], "machuc": ["dado.somar"], "dano": ["dado.somar", "ui.numero"], "ferir": ["dado.somar"], "curar": ["dado.somar", "dado.mudar"],
	"explos": ["fx.mostrar", "ent.destruir", "esp.perto", "com.emitir", "som.tocar", "cmb.empurrar"], "atac": ["esp.mais_perto", "dado.somar", "ent.interagir"], "comer": ["dado.somar", "ev.receber"],
	"cor do cabelo": ["jog.tinta"], "pele": ["jog.tinta"], "trocar cor": ["jog.tinta"], "personagem": ["jog.aparencia", "jog.tinta", "fx.equipar"], "criacao": ["jog.aparencia", "jog.tinta", "fx.equipar"], "raca": ["jog.aparencia", "dado.mudar"], "classe": ["dado.mudar"], "terminar acao": ["ia.terminar"], "acao terminou": ["ia.terminar"], "arvore de comportamento": ["ia.terminar", "ia.por_que"], "maquina de estados": ["ia.estado_mente", "ia.ir_estado", "ev.estado_mente"], "goap": ["ia.plano", "ev.planejou"], "plano": ["ia.plano", "ev.planejou"], "objetivo": ["ia.plano"], "sinal": ["ia.sinal"], "avisar": ["ia.sinal", "ui.aviso"], "ordem": ["ia.dar_ordem", "ia.ordem"], "exercito": ["ia.dar_ordem", "ia.lider", "ia.bando"], "lider": ["ia.lider", "ia.escolher_lider"], "chefe": ["ia.lider", "ia.escolher_lider"], "reputa": ["ia.reputacao"], "faccao": ["ia.reputacao", "ia.entrar_grupo"], "crenca": ["ia.lembranca", "ia.contar"], "por que": ["ia.por_que"], "motivo": ["ia.por_que"], "crescer": ["dado.somar", "ev.cada", "jog.aparencia"], "visual": ["jog.aparencia"], "aparencia": ["jog.aparencia"], "camera": ["jog.camera", "jog.zoom", "jog.usar_camera", "jog.mudar_camera", "jog.voltar_camera", "jog.olhar_para"], "zoom": ["jog.zoom", "jog.zoom_agora"], "material": ["jog.material", "fx.jeito_material", "fx.voltar_material"], "inverno": ["fx.jeito_material", "fx.luz_ar"], "ventania": ["fx.vento"], "angulo": ["jog.camera_angulo", "jog.mudar_camera"], "perspectiva": ["jog.camera_angulo", "jog.usar_camera"], "inclinac": ["jog.camera_angulo"], "letras": ["fx.grade_letras", "fx.jeito_material"], "cor da cena": ["fx.cor_cena", "fx.cor_cena_lugar"], "filme": ["fx.cor_cena"], "lembranca": ["fx.cor_cena"], "flashback": ["fx.cor_cena"], "vinheta": ["fx.cor_cena"], "exposic": ["fx.cor_cena"], "desbot": ["fx.cor_cena"], "rajada": ["fx.vento"], "brisa": ["fx.vento"], "outono": ["fx.jeito_material"], "musgo": ["fx.jeito_material"], "amaldi": ["fx.jeito_material", "fx.luz_ar"], "saturac": ["fx.jeito_material"], "atmosfera": ["fx.luz_ar", "fx.jeito_material"], "gerar": ["ev.gerar", "ter.cada_casa", "ter.ruido"], "lancar": ["cmb.lancar"], "caminho": ["esp.caminhar", "esp.seguir_caminho", "jog.camera_caminho", "esp.ponto_caminho"], "contorn": ["esp.caminhar"], "navega": ["esp.caminhar"], "tela": ["ui.abrir", "ui.fechar", "ui.alternar"], "menu": ["ui.abrir", "ui.alternar"], "inventario": ["it.guardar", "it.tirar", "it.quantos", "ui.alternar"], "hud": ["ui.abrir"], "aviso": ["ui.aviso", "ui.parametro"], "notifica": ["ui.aviso", "ui.parametro"], "componente": ["ui.parametro", "ui.ler_parametro"], "parametro": ["ui.parametro", "ui.ler_parametro"], "balao": ["ui.balao"], "falar": ["ui.balao", "conv.iniciar"], "conversa": ["conv.iniciar", "conv.entre", "ui.balao"], "dialogo": ["conv.iniciar"], "npc": ["conv.iniciar", "ev.interagir"], "projetil": ["cmb.lancar", "ev.acertar"], "flecha": ["cmb.lancar"], "tiro": ["cmb.lancar"], "bola": ["cmb.lancar", "fx.mostrar"], "acert": ["ev.acertar", "ev.ser_acertado"], "golpe": ["cmb.area", "cmb.pronto", "anim.tocar", "ev.marca"], "ataque": ["cmb.area", "cmb.lancar", "cmb.pronto", "anim.tocar"], "equip": ["fx.equipar", "fx.desequipar", "fx.equipado"], "arma": ["fx.equipar", "cmb.area"], "armadura": ["fx.equipar"], "roupa": ["fx.equipar"], "anima": ["anim.tocar", "anim.parar", "anim.tocando", "ev.marca"], "som": ["som.tocar", "som.prender", "som.parar"], "cena": ["cena.tocar", "ev.fim_cena"], "cinemat": ["cena.tocar"], "cutscene": ["cena.tocar"], "historia": ["cena.tocar", "conv.iniciar"], "missao": ["cena.tocar", "ui.aviso", "conv.iniciar"], "musica": ["som.musica", "som.pista", "som.parar_musica"], "audio": ["som.tocar", "som.musica"], "barulho": ["som.tocar"], "trilha": ["som.musica"], "passos": ["som.tocar", "ev.marca"], "pose": ["anim.mexer", "anim.tocar"], "marca": ["ev.marca"], "esqueleto": ["anim.mexer"], "osso": ["anim.mexer"], "olhar": ["anim.mexer", "esp.direcao", "jog.olhar_para"], "cabeca": ["anim.mexer"], "articula": ["anim.mexer"], "poder": ["cmb.lancar", "cmb.area", "cmb.mudar_por"], "habilidade": ["cmb.pronto", "cmb.area", "cmb.lancar"], "recarga": ["cmb.pronto"], "cooldown": ["cmb.pronto"], "empurr": ["cmb.empurrar"], "veneno": ["cmb.mudar_por", "ev.cada"], "buff": ["cmb.mudar_por"], "tremer": ["jog.tremer", "fx.distorcer"], "distor": ["fx.distorcer", "fx.parar_distorcao"], "onda de choque": ["fx.distorcer"], "calor": ["fx.distorcer"], "redemoinho": ["fx.distorcer"], "girar": ["fis.girar", "jog.girar_camera"], "barril": ["fis.girar", "fis.impulso"], "empilh": ["fis.impulso"], "desmoron": ["ent.destruir", "fis.impulso"], "interromp": ["cmb.interromper"], "esquiv": ["cmb.empurrar", "ctl.mudar_estado"], "bloque": ["ctl.mudar_estado", "ev.ser_acertado"], "combo": ["jog.combo", "cmb.pronto", "ctl.mudar_estado"], "procedural": ["ev.gerar", "ter.ruido", "ter.cada_casa"], "ruido": ["ter.ruido"], "morro": ["ter.ruido", "ter.mudar_altura"], "bioma": ["ter.gerar_biomas", "ter.bioma", "ter.valor_bioma", "ter.pintar_bioma", "ev.bioma"], "terreno": ["ter.altura", "ter.mudar_altura", "ter.pintar"], "chao": ["ter.chao", "ter.pintar", "fis.no_chao", "ter.pintar_regras"], "encosta": ["ter.pintar_regras"], "areia": ["ter.pintar_regras", "ter.pintar"], "mascara": ["ter.pintar_regras"], "regiao": ["ev.entrar_regiao", "reg.dentro", "reg.valor", "ev.na_regiao", "reg.quantos", "reg.centro"], "area": ["ev.entrar_regiao", "reg.dentro"], "territorio": ["reg.em", "ev.entrar_regiao"], "parede": ["con.parede", "con.abertura"], "constru": ["con.parede", "con.piso", "con.telhado", "con.previa", "con.grade", "con.conectar"], "casa": ["con.parede", "con.piso", "con.telhado"], "porta": ["con.abertura", "fis.ligar", "fis.motor"], "janela": ["con.abertura"], "telhado": ["con.telhado", "fx.visao"], "piso": ["con.piso"], "colis": ["con.livre", "ev.encostar", "ev.bater"], "caverna": ["con.coberto", "con.onde_pisa"], "tunel": ["con.coberto"], "teto": ["con.coberto", "con.telhado"], "coberto": ["con.coberto"], "ponte": ["con.onde_pisa", "esp.caminhar", "fis.ligar", "fis.motor"], "andar de cima": ["con.onde_pisa", "con.piso"], "escada": ["con.onde_pisa", "esp.caminhar"], "plataforma": ["con.onde_pisa", "esp.seguir_caminho"], "ilha": ["con.onde_pisa"], "cabe": ["con.livre"], "bater": ["con.livre"], "efeito": ["fx.mostrar", "fx.prender"], "fogo": ["fx.mostrar", "fx.prender"], "fumaca": ["fx.mostrar"], "magia": ["fx.mostrar", "fx.prender"], "particula": ["fx.mostrar"], "aura": ["fx.prender"], "temperatura": ["jog.material", "ev.mudou"], "brilh": ["jog.material"], "aproxim": ["jog.zoom"], "afast": ["jog.zoom"], "primeira pessoa": ["jog.usar_camera"], "terceira pessoa": ["jog.usar_camera"], "isometric": ["jog.usar_camera"], "transicao": ["jog.usar_camera", "jog.voltar_camera"], "foco": ["jog.olhar_para", "jog.voltar_seguir"], "limite": ["jog.limites_camera"], "esconder": ["fx.visao"], "transparen": ["fx.visao"], "enquanto": ["ev.na_regiao"], "quantos": ["reg.quantos"], "centro": ["reg.centro"],
	"teclado": ["jog.direcao", "jog.tecla", "ev.tecla"], "ovo": ["ent.criar", "ctl.chance"], "plant": ["ev.novo_dia", "dado.somar", "ent.criar"], "apert": ["ev.tecla"], "botao": ["ev.tecla"], "jogador": ["ev.tecla", "ev.interagir"],
	"pens": ["ia.decidir", "ia.comportamento"], "mente": ["ia.decidir", "ia.ligar", "ia.comportamento"], "ia ": ["ia.decidir", "ia.comportamento"], "inteligen": ["ia.decidir", "ia.comportamento"],
	"ver ": ["ev.perceber", "ia.percebe"], "enxerg": ["ev.perceber", "ia.percebe"], "ouvi": ["ev.perceber", "ia.percebe"], "perceb": ["ev.perceber", "ia.percebidos", "ia.percebe"], "vigi": ["ev.perceber", "ev.perder"], "patrulh": ["esp.caminhar", "ev.perceber", "esp.seguir_caminho"],
	"lembr": ["ia.lembrar", "ia.lembranca"], "memor": ["ia.lembrar", "ia.lembranca", "ia.esquecer"], "esquec": ["ia.esquecer"], "boato": ["ia.contar", "ev.saber"], "fofoc": ["ia.contar", "ev.saber", "conv.entre"], "avisar os": ["ia.contar", "com.emitir"], "alarm": ["ia.contar", "ev.saber"],
	"amig": ["ia.relacao", "ia.mudar_relacao", "ia.preferido"], "inimig": ["ia.relacao", "ia.preferido"], "relac": ["ia.relacao", "ia.mudar_relacao"], "medo": ["ia.relacao", "ia.fugir"], "gost": ["ia.relacao", "ia.reforcar"], "odi": ["ia.relacao"], "respeit": ["ia.relacao"],
	"grupo": ["ia.entrar_grupo", "ia.membros", "ia.no_grupo"], "bando": ["ia.bando", "ia.entrar_grupo"], "manada": ["ia.bando"], "time": ["ia.entrar_grupo", "ia.membros"], "famil": ["ia.entrar_grupo"], "fug": ["ia.fugir"], "corr": ["ia.fugir", "esp.mover"],
	"aprend": ["ia.reforcar", "ia.aprendido"], "trein": ["ia.reforcar"],
	"miss": ["mis.comecar", "mis.estado", "ev.missao"], "quest": ["mis.comecar", "mis.estado"], "objetiv": ["mis.cumprir", "mis.objetivos"], "tarefa": ["mis.comecar", "mis.cumprir"], "recompens": ["ev.missao"],
	"miner": ["ter.cavar_rocha", "ter.tem_rocha"], "picaret": ["ter.cavar_rocha"], "cavar": ["ter.cavar_rocha"], "escav": ["ter.cavar_rocha"], "minério": ["ter.tem_rocha", "ter.cavar_rocha"], "tapar": ["ter.por_rocha"], "muro de pedra": ["ter.por_rocha"], "capim": ["ter.mudar_capim", "ter.capim"], "grama alta": ["ter.mudar_capim"], "cortar grama": ["ter.mudar_capim"], "foice": ["ter.mudar_capim"], "queimar": ["ter.mudar_capim"], "batiz": ["ent.dar_nome"], "renome": ["ent.dar_nome"], "apelid": ["ent.dar_nome"], "pause": ["tmp.pausar_jogo"], "lent": ["tmp.velocidade"], "slow": ["tmp.velocidade"], "sair": ["jog.sair"], "fechar o jogo": ["jog.sair"], "novo jogo": ["jog.novo_jogo"], "recome": ["jog.novo_jogo"], "virar": ["esp.virar_para"], "encar": ["esp.virar_para"], "olhar para": ["esp.virar_para"], "salv": ["dado.salvar_jogo", "dado.saves"], "save": ["dado.salvar_jogo", "dado.carregar_jogo", "dado.save"], "carreg": ["dado.carregar_jogo", "ev.carregar"], "continuar": ["dado.carregar_jogo", "dado.saves"],
	"config": ["dado.configurar", "dado.configuracao"], "volume": ["dado.configurar", "dado.configuracao"], "dificuld": ["dado.configurar", "dado.configuracao"], "histor": ["dado.anotar", "dado.historico"], "diario": ["dado.anotar", "dado.historico"],
	"estatist": ["dado.contar", "dado.contagem"], "conquist": ["dado.contar", "dado.contagem"], "banco": ["banco.valor", "banco.linha", "banco.sortear"], "tabela de": ["banco.valor", "banco.linhas"],
	"preco": ["banco.valor"], "loot": ["banco.sortear"], "tesouro": ["banco.sortear"], "drop": ["banco.sortear"], "receita": ["it.tem_receita", "it.gastar", "banco.linha", "banco.linhas"], "catalog": ["banco.linhas", "banco.coluna"],
	"pul": ["fis.pular", "fis.no_chao"], "salt": ["fis.pular"], "impuls": ["fis.impulso"], "forca": ["fis.forca", "fis.impulso"], "vento": ["fis.forca", "fx.vento", "fx.vento_lugar"], "corrente": ["fis.forca", "fis.corda", "fis.ligar"],
	"corda": ["fis.corda", "fis.ligar"], "coleira": ["fis.corda"], "balanc": ["fis.corda"], "encost": ["ev.encostar"], "quic": ["fis.impulso"], "gravid": ["fis.pular"],
	"velocid": ["fis.velocidade"], "nad": ["fis.forca", "ter.chao", "ter.liquido"], "voa": ["fis.forca", "esp.mover"],
	"trajet": ["esp.seguir_caminho"], "elevador": ["esp.seguir_caminho", "fis.ligar", "fis.pistao"], "dobradi": ["fis.ligar", "fis.motor"], "pist": ["fis.ligar", "fis.pistao"], "mola": ["fis.ligar"], "pendul": ["fis.ligar"], "moinho": ["fis.ligar", "fis.motor"], "motor": ["fis.motor"], "rompe": ["ev.romper", "fis.desligar"], "solda": ["fis.ligar"], "trilho": ["fis.ligar"], "ligac": ["fis.ligar", "fis.ligacao_info", "fis.desligar"], "turno": ["tur.criar", "tur.passar", "ev.vez"], "vez": ["tur.vez", "tur.passar", "ev.vez"], "rodada": ["ev.rodada", "tur.criar"], "iniciativa": ["tur.criar"], "fase": ["tur.fase", "ev.fase"], "pausa": ["tur.pausar", "tmp.pausar_jogo", "tmp.pausado"], "cartas": ["tur.criar", "tur.planejar"], "tabuleiro": ["tur.criar"], "pontos de a": ["tur.gastar"], "mouse": ["jog.mouse", "jog.mira", "jog.prender_mouse", "jog.mouse_preso"], "clic": ["jog.mouse", "ev.tecla"], "mira": ["jog.mira"], "controle": ["ev.tecla", "jog.direcao", "jog.vibrar"], "joystick": ["jog.direcao", "jog.mira"], "vibr": ["jog.vibrar"], "girar a cam": ["jog.girar_camera"],
	"item": ["it.guardar", "it.tirar", "it.quantos", "it.passar"], "mochila": ["it.guardar", "it.peso", "it.quantos"], "pilha": ["it.guardar", "it.dividir"], "peso": ["it.peso", "it.guardar"],
	"bau": ["it.passar", "it.guardar"], "loja": ["it.passar", "it.quantos"], "comprar": ["it.passar", "it.gastar"], "vender": ["it.passar"], "crafting": ["it.tem_receita", "it.gastar", "it.guardar"], "fabric": ["it.tem_receita", "it.gastar"], "ingredient": ["it.tem_receita", "it.gastar"],
	"ordenar": ["it.ordenar", "col.ordenar"], "filtr": ["it.filtrar", "ent.filtrar"],
	"clima": ["fx.clima", "fx.clima_agora", "ev.clima"], "chuva": ["fx.clima", "ev.clima"], "neve": ["fx.clima", "ev.clima"], "tempestade": ["fx.clima"], "neblina": ["fx.clima", "fx.luz_ar"], "nevoa": ["fx.luz_ar", "fx.clima"], "luz": ["fx.luz_ar", "fx.luz_bioma"], "ar ": ["fx.luz_ar"],
	"liquid": ["ter.liquido", "ter.valor_liquido", "ter.pintar_liquido"], "lava": ["ter.valor_liquido", "ter.pintar_liquido", "fx.jeito_material"], "agua": ["ter.liquido", "ter.pintar_liquido", "ter.chao"], "rio": ["ter.liquido", "ter.pintar_liquido"],
	"mundo": ["jog.ir_mundo", "jog.mundo_atual", "ev.chegar_mundo"], "masmorra": ["jog.ir_mundo"], "dimens": ["jog.ir_mundo", "jog.mundo_atual"], "viaj": ["jog.ir_mundo", "ev.chegar_mundo"], "portal": ["jog.ir_mundo", "fx.distorcer"],
	"rolar": ["ui.deslocar", "fis.girar"], "numero": ["ui.numero"], "flutua": ["ui.numero"], "indicador": ["ui.numero"], "deslizar": ["ui.deslocar"], "camada": ["ui.camada"], "nota": ["som.nota"], "pista": ["som.pista"], "grade": ["con.grade", "it.guardar", "fx.grade_letras"], "fantasma": ["con.previa", "fx.visao"], "encaix": ["con.conectar", "fx.equipar"],
	"interag": ["ev.interagir", "ent.interagir"], "tocar": ["ev.interagir"], "usar": ["ev.interagir", "ent.interagir"], "convers": ["ev.interagir"],
}

## Um exemplo de uso para as caixinhas mais comuns.
const EXEMPLOS := {
	"ev.nascer": "Quando uma galinha nasce, pôr fome 0.",
	"ev.cada": "A cada 1 segundo, a fome sobe 1.",
	"ev.receber": "Ao receber \"comer\", a fome baixa 30.",
	"ev.mudou": "Ao mudar \"vida\", se ficou 0, morrer.",
	"ev.novo_dia": "A cada novo dia, a plantação cresce uma fase.",
	"ev.interagir": "Quando o jogador interage com o baú, ele abre.",
	"ctl.se": "Se a fome passar de 80, mostrar \"estou com fome\".",
	"ctl.esperar": "Plantou → esperar 60 segundos → a planta cresce.",
	"ctl.chance": "Com chance de 10%, a galinha bota um ovo.",
	"ctl.repetir": "Repetir 3 vezes: criar uma árvore.",
	"ctl.para_cada": "Para cada lobo perto: emitir \"susto\" para ele.",
	"ctl.mudar_estado": "Mudar estado para \"dormindo\" quando anoitece.",
	"dado.ler": "Ler a \"fome\" para comparar com 80.",
	"dado.mudar": "Mudar \"aceso\" para sim quando acende a tocha.",
	"dado.somar": "Somar -10 à \"vida\" quando leva um golpe.",
	"ent.criar": "Criar \"Ovo\" na posição da galinha.",
	"ent.destruir": "Destruir a árvore quando a vida dela chega a 0.",
	"ent.todas": "Todas do modelo \"Vila\" para contar quantas há.",
	"com.emitir": "Emitir \"revolta\" para todos quando o povo se irrita.",
	"com.registrar": "Mostrar \"a galinha comeu\" no registro, para conferir.",
	"log.comparar": "fome > 80 dá sim ou não.",
	"mat.aleatorio": "Sortear de 1 a 6, como um dado.",
	"mat.formula": "a * 2 + b para calcular o dano.",
	"esp.mais_perto": "A comida mais perto da galinha, até 10 metros.",
	"esp.ir_para": "A cada quadro, ir em direção à comida.",
	"tmp.calendario": "Que estação é agora, para mudar o clima.",
}

var _busca: LineEdit
var _arvore: Tree
var _desc: Label
var _itens: Array = []  ## [{"op", "nome", "cat", "desc"}]
var _filtro: Callable
var _sugeridas: Array = []
var _titulo: Label
var _favoritas: Array = []
var _recentes: Array = []
var _b_fav: Button


func _ready() -> void:
	min_size = Vector2i(460, 520)
	var vb := VBoxContainer.new()
	add_child(vb)
	_titulo = CowTema.rotulo("O que você quer fazer?", 17)
	vb.add_child(_titulo)
	_busca = LineEdit.new()
	_busca.placeholder_text = "Procure: somar, a cada, se, criar, evento…"
	_busca.clear_button_enabled = true
	_busca.text_changed.connect(func(_t: String) -> void: _preencher())
	_busca.text_submitted.connect(func(_t: String) -> void: _escolher_primeiro())
	_busca.gui_input.connect(_teclas_da_busca)
	vb.add_child(_busca)
	_arvore = Tree.new()
	_arvore.hide_root = true
	_arvore.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arvore.item_selected.connect(_mostrar_desc)
	_arvore.item_activated.connect(func() -> void: _escolher(_arvore.get_selected()))
	vb.add_child(_arvore)
	_desc = CowTema.explica("Passe pelas caixinhas para ver o que cada uma faz. Clique duas vezes (ou Enter) para pôr no quadro.")
	_desc.custom_minimum_size = Vector2(0, 80)
	vb.add_child(_desc)
	_b_fav = CowTema.botao("☆ Favoritar", "Guarda esta caixinha no topo da lista, em ★ Favoritas")
	_b_fav.pressed.connect(_alternar_favorita)
	vb.add_child(_b_fav)
	var d: Variant = _ler_json("user://busca.json")
	if d is Dictionary:
		_favoritas = d.get("favoritas", [])
		_recentes = d.get("recentes", [])


## itens_extra: caixinhas personalizadas e, dentro de uma caixinha, Entrada e Saída.
## filtro: recebe a descrição das portas e diz se a caixinha serve (para ligar num fio puxado).
func abrir(onde: Vector2, itens_extra: Array, filtro: Callable = Callable(), sugeridas: Array = []) -> void:
	_sugeridas = sugeridas
	_titulo.text = "O que você quer fazer?" if not filtro.is_valid() else "O que vem aqui? (só as que encaixam)"
	_itens.clear()
	var lista := CowOps.lista()
	for op: String in lista:
		var d: Dictionary = lista[op]
		_itens.append({"op": op, "nome": d["nome"], "cat": d["cat"], "desc": d["desc"]})
	_itens.append_array(itens_extra)
	_filtro = filtro
	_busca.text = ""
	_preencher()
	popup(Rect2i(Vector2i(onde), min_size))
	_busca.grab_focus()


static func sem_acento(t: String) -> String:
	var r := t.to_lower()
	for par in [["á", "a"], ["à", "a"], ["â", "a"], ["ã", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"]]:
		r = r.replace(par[0], par[1])
	return r


func _preencher() -> void:
	_arvore.clear()
	var raiz := _arvore.create_item()
	var q := sem_acento(_busca.text.strip_edges())
	var por_op := {}
	for it: Dictionary in _itens:
		if _filtro.is_valid() and not _filtro.call(it["op"]):
			continue
		por_op[it["op"]] = it
	var grupos := []  # [titulo, dica, [itens], aberto]
	if q != "":
		var por_intencao := {}
		var frase := " " + q + " "
		for chave: String in INTENCOES:
			if frase.contains(chave):
				for op in INTENCOES[chave]:
					por_intencao[op] = true
		var pela_intencao := []
		var pelo_nome := []
		for op in por_op:
			var it: Dictionary = por_op[op]
			if sem_acento(it["nome"]).contains(q) or sem_acento(it["desc"]).contains(q):
				pelo_nome.append(it)
			elif por_intencao.has(op):
				pela_intencao.append(it)
		grupos.append(["Pelo nome", "", pelo_nome, true])
		grupos.append(["Pelo que você escreveu", "Caixinhas ligadas às palavras que você usou", pela_intencao, true])
	else:
		var sug := []
		for op in _sugeridas:
			if por_op.has(op):
				sug.append(por_op[op])
		grupos.append(["Sugeridas para aqui", "O que costuma vir depois. Todas as outras continuam abaixo.", sug, true])
		var fav := []
		var rec := []
		for op in _favoritas:
			if por_op.has(op):
				fav.append(por_op[op])
		for op in _recentes:
			if por_op.has(op):
				rec.append(por_op[op])
		grupos.append(["★ Favoritas", "", fav, true])
		grupos.append(["Usadas há pouco", "", rec, _filtro.is_valid() or sug.is_empty()])
		var usados := {}
		for gr: Array in GRUPOS:
			var lista := []
			for op in gr[2]:
				if por_op.has(op):
					lista.append(por_op[op])
					usados[op] = true
			grupos.append([gr[0], gr[1], lista, _filtro.is_valid()])
		var minhas := []
		var outras := []
		for op in por_op:
			if usados.has(op):
				continue
			if str(op).begins_with("cx"):
				minhas.append(por_op[op])
			else:
				outras.append(por_op[op])
		grupos.append(["Usar minhas caixinhas", "As caixinhas que você fez", minhas, true])
		grupos.append(["Outras", "", outras, false])
	var primeiro: TreeItem = null
	var total := 0
	for gr: Array in grupos:
		if gr[2].is_empty():
			continue
		var pai := _arvore.create_item(raiz)
		pai.set_text(0, "%s  (%d)" % [gr[0], gr[2].size()])
		pai.set_selectable(0, false)
		pai.set_custom_color(0, CowTema.AMBAR if gr[0] in ["Sugeridas para aqui", "Pelo nome", "Pelo que você escreveu"] else CowTema.APAGADO)
		pai.set_tooltip_text(0, gr[1])
		pai.collapsed = not gr[3]
		for it: Dictionary in gr[2]:
			var x := _arvore.create_item(pai)
			x.set_text(0, it["nome"])
			x.set_tooltip_text(0, it["desc"])
			x.set_metadata(0, it)
			total += 1
			if primeiro == null and not pai.collapsed:
				primeiro = x
	if primeiro:
		primeiro.select(0)
		_mostrar_desc()
	elif total == 0:
		_desc.text = "Nenhuma caixinha com essas palavras. Tente outra (ex.: \"somar\", \"se\", \"a cada\", \"perto\", \"machucar\")."
	else:
		_desc.text = "Abra um grupo para ver as caixinhas. Passe o mouse para ver o que cada uma faz."


func _mostrar_desc() -> void:
	var it := _arvore.get_selected()
	if it and it.get_metadata(0) is Dictionary:
		var d: Dictionary = it.get_metadata(0)
		_desc.text = "%s — %s" % [d["nome"], d["desc"] if d["desc"] != "" else "(sem descrição)"]
		if EXEMPLOS.has(d["op"]):
			_desc.text += "\nExemplo: " + EXEMPLOS[d["op"]]
		_b_fav.text = "★ Tirar das favoritas" if _favoritas.has(d["op"]) else "☆ Favoritar"


func _escolher_primeiro() -> void:
	var it := _arvore.get_selected()
	if it:
		_escolher(it)


func _escolher(it: TreeItem) -> void:
	if it and it.get_metadata(0) is Dictionary:
		var op: String = it.get_metadata(0)["op"]
		_recentes.erase(op)
		_recentes.push_front(op)
		_recentes = _recentes.slice(0, 8)
		_gravar()
		escolheu.emit(op)
		hide()


func _alternar_favorita() -> void:
	var it := _arvore.get_selected()
	if it == null or not (it.get_metadata(0) is Dictionary):
		return
	var op: String = it.get_metadata(0)["op"]
	if _favoritas.has(op):
		_favoritas.erase(op)
	else:
		_favoritas.append(op)
	_gravar()
	_preencher()


func _gravar() -> void:
	var f := FileAccess.open("user://busca.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"favoritas": _favoritas, "recentes": _recentes}))
		f.close()


static func _ler_json(caminho: String) -> Variant:
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null:
		return null
	var v: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return v


func _teclas_da_busca(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed):
		return
	var it := _arvore.get_selected()
	if ev.keycode == KEY_DOWN or ev.keycode == KEY_UP:
		var prox: TreeItem = null
		if it:
			prox = it.get_next_visible() if ev.keycode == KEY_DOWN else it.get_prev_visible()
		while prox and not (prox.get_metadata(0) is Dictionary):
			prox = prox.get_next_visible() if ev.keycode == KEY_DOWN else prox.get_prev_visible()
		if prox:
			prox.select(0)
			_arvore.scroll_to_item(prox)
		_busca.accept_event()
