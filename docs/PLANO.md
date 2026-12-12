# Cow Studio — análise do estado atual e plano por etapas

Feito a partir da [diretriz](DIRETRIZ.md), seção 20. Data: 10/12/2026. Versão analisada: 0.1.0.
Atualizar este arquivo quando uma etapa terminar ou uma decisão for aprovada.

## 1. O que existe hoje

Código lido: `scripts/principal.gd`, `scripts/vista.gd`, `scripts/modelo.gd`, `scripts/catalogo.gd`,
`shaders/dado.gdshader`, `shaders/letras.gdshader` (cerca de 1.600 linhas no total).

Existe **um** estúdio, e só em parte: o editor de cubinhos, que é o começo do Estúdio de Arte.

| O que | Estado |
|---|---|
| Pôr, tirar, pintar, pegar cor, balde, pincel redondo de 1 a 8, espelho em X | Funciona (testado por script) |
| Desfazer e refazer (200 passos), salvar e abrir modelo | Funciona (testado por script) |
| Vista em letras, vista em formas, câmeras frente/lado/cima/livre | Funciona (testado por script) |
| Palco (modelo girando com fogo e lua) | Demonstração: luz fixa, não configurável |
| Foto de referência | Funciona, mas presa na tela (não gira com o modelo) |
| Mouse (girar, aproximar, arrastar) | Não testado por uma pessoa |
| Cena da clareira em 3D e os esboços do Cow Studio | Fora do repositório, só demonstração |

Dependências: `principal` usa `vista`; `vista` usa `modelo`, `catalogo` e os dois shaders.
Os shaders dependem do código de cores do passo de dados (material e tinta escritos no vermelho e no azul).

## 2. Comparação com a diretriz

| Estúdio | Hoje |
|---|---|
| Lógica (caixinhas) | Caixinhas, regras como frases, caixinhas personalizadas e laboratório (0.2.0–0.4.0); poder rápido por formulário (0.29.0); ferramentas de itens (0.39.0) |
| Arte | Cubinhos; materiais e tintas; partes, hierarquia e encaixes (0.10.0, 0.13.0); formas, simetria em volta, transformar, deformar, cortar, juntar e variações (0.21.0) |
| Animação | Esqueleto por peça, linha do tempo, camadas, marcas e movimentos automáticos (0.10.0); faixas que calculam (fórmula ou caixinha) (0.30.0) |
| Som e música | Síntese por camadas, sequenciador, trilha dinâmica e som no jogo (0.11.0); sons e músicas gravados, som abafado atrás de paredes, notas e pistas pelas regras (0.28.0) |
| Efeitos visuais | Emissores de letras em camadas (0.5.1) |
| Mundos | Edição manual, pincéis, carimbos, construção, geração por caixinhas e regiões, mundos grandes (0.5.2–0.12.0); mundo aberto maior que a memória (0.27.0); viajar entre mundos (0.31.0); biomas (0.33.0); vistas do editor (0.34.0); luz e ar por bioma (0.35.0); climas (0.37.0) |
| Entidades | Modelos com propriedades, herança, estados e regras (0.2.0) |
| Interfaces | HUD, menus, inventários, telas no mundo e arrastar itens (0.8.0, 0.13.0); componentes reutilizáveis (0.26.0); camadas e problemas da tela (0.32.0); recortes, efeitos e deslocar (0.36.0); interações, atalhos, dicas, foco e rolagem (0.40.0) |
| Inteligência artificial | Mentes: necessidades, traços, emoções, percepção, decisão por pontuação, memória, relações, grupos, bando, aprendizado (0.16.0) |
| Narrativas e cinemáticas | Conversas ramificadas (0.8.0), cenas com linha do tempo (0.15.0) e missões que se conferem sozinhas (0.19.0) |
| Física e controles | Ações com nome em teclas, controle de videogame e mouse; analógicos, mira, vibração; corpos com massa, atrito, quica, pulo, força, corda e encostar (0.17.0) |
| Dados e salvamento | Saves em espaços com o jogo inteiro, configurações, histórico, contagens e bancos de dados (0.18.0) |
| Laboratório de testes | Laboratório de regras, arena de habilidades (0.3.0, 0.7.1) e painel de teste do jogo rodando: tempo, desempenho, inspecionar, estresse, eventos, problemas (0.23.0) |
| Integração e biblioteca | Projeto com recursos; biblioteca que leva qualquer recurso com as dependências (0.14.0) |

## 3. Limitações reais da arquitetura atual

1. **Materiais e tintas estão escritos no código** (`catalogo.gd`). Precisam virar recursos do projeto, criados pelo usuário.
2. **Teto de 28 materiais e 31 tintas**, porque cada um ocupa um canal de 8 bits no passo de dados. Resolvido na 0.49.0: 59 materiais seus e 64 cores (passo de dados de 16 bits).
3. **O modelo é uma peça só**, sem partes nem hierarquia. Animação de esqueleto exige partes.
4. **Não existe "projeto"**: cada modelo é um arquivo solto. Sem projeto não há biblioteca, nem referência entre estúdios.
5. **A malha do modelo é refeita inteira a cada traço.** Serve para peças (até dezenas de milhares de cubinhos); um mundo vai precisar de pedaços (chunks).
6. **O desenho em letras está preso ao editor** (`vista.gd`). Engine e Studio precisam usar o mesmo desenhador, separado.

Nada disso impede começar: o que existe é pequeno e pode ser preservado.

## 4. Soluções escolhidas (simples e reaproveitáveis)

- **Projeto** = uma pasta com `projeto.cow.json` e uma subpasta por tipo de recurso.
- **Recurso** = um arquivo JSON com `id`, `tipo`, `nome`, `versao` e o conteúdo. Todo estúdio lê e grava recursos; é isso que integra os estúdios.
- **Entidade** = um saco de propriedades livres (nenhuma obrigatória) mais as regras ligadas a ela. Modelos de entidade com herança.
- **Propriedade** = nome, tipo (número, texto, sim/não, lista, referência a entidade, coordenada, opção de uma lista), valor inicial, limites, e um evento quando muda.
- **Evento** = nome mais dados. Pode ser local (para uma entidade), global, ou agendado. Fila única, com limite de encadeamento para não travar em ciclo, e registro para o laboratório.
- **Regra** = um grafo de caixinhas guardado em JSON e executado por um interpretador pequeno.
- **Caixinha personalizada** = um grafo com entradas, saídas e parâmetros, salvo como recurso. Pode conter outras caixinhas personalizadas.
- **Por baixo continua o Godot**: o jogo exportado é um programa Godot, que roda sem internet e sem o Studio.

## 5. Etapas

Cada etapa entrega algo que funciona de ponta a ponta, com teste automático. Nada de telas vazias.

**Etapa 1 — Núcleo de lógica (sem telas novas)**
Projeto e recursos; entidades com propriedades livres; eventos; interpretador com as operações
fundamentais (eventos, condições, matemática, dados, entidades, controle, comunicação, tempo,
coleções e espaço básico); caixinhas personalizadas.
*Pronto quando:* fome e sede, e o exemplo da seca que vira crise política (transformado na caixinha
"Crise climática" e usado em duas vilas), rodam em teste automático sem nenhum código específico
dessas mecânicas na engine; o projeto salva e reabre igual; fica medido quantas entidades e
eventos por segundo o interpretador aguenta nesta máquina.

**Etapa 2 — Estúdio de Lógica (a tela)**
Arrastar e ligar caixinhas, pesquisa, descrição de cada caixinha, validação, sugestão de ligação,
agrupar em caixinha personalizada, rodar passo a passo e ver os valores mudando.
*Pronto quando:* fome e sede é montado do zero pela tela, sem editar arquivo.

**Etapa 3 — Entidades e mundo mínimo**
Peça do editor de cubinhos vira aparência de entidade; mundo fixo com carimbar; câmera isométrica; botão Testar.
*Pronto quando:* um personagem anda, corta uma árvore (regra feita na tela) e a árvore cresce de novo.

**Depois, nesta ordem:** Arte ampliada (materiais e tintas do usuário, partes e hierarquia) →
Animação → Efeitos visuais → Interfaces → Som → Mundo procedural, chunks e níveis de simulação →
Inteligência artificial → Narrativa e cinemática → Exportar e laboratório completo.

## Andamento

### Etapa 1 — feita (versão 0.2.0)

- `motor/`: projeto e recursos (`projeto.gd`), entidades (`entidade.gd`), grafos (`grafo.gd`), as 109 caixinhas
  fundamentais em 11 categorias (`ops.gd`), o interpretador com eventos, agenda e índice de espaço (`sim.gd`).
- Caixinhas personalizadas de ação (com várias saídas de fluxo) e de cálculo; caixinha dentro de caixinha;
  propriedade calculada por uma caixinha; herança de modelos; estados; esperar; eventos locais, globais,
  para uma lista, com atraso; calendário com hora, dia e estação; salvar e carregar a partida.
- Exportar e importar caixinhas com as dependências; versão de cada caixinha; quem usa cada caixinha.
- Checagem em português: tipo errado no fio, caixinha que nunca acontece, regra sem evento, caixinha que usa a si mesma.
- Proteções: evento que dispara a si mesmo (para em 64 gerações), repetição sem fim (para em 200.000 caixinhas
  ou 10.000 voltas), caixinhas aninhadas demais.
- `projetos/exemplo`: fome e sede, e a Crise climática usada por duas vilas (uma com seca, outra com chuva).
- `testes/rodar.gd`: 63 verificações passando.

Medida nesta máquina de nuvem, sem placa de vídeo (`COW_MEDIR=1`): cerca de 100 mil caixinhas por segundo.
2.000 pessoas com fome e sede a cada segundo gastam cerca de 160 ms por segundo de jogo; 8.000 gastam 610 ms.
Precisa ser medido no Ryzen 7 7735HS. Para passar disso, o caminho previsto é transformar cada grafo em
código GDScript na hora de abrir o projeto (etapa de Escala).

### Etapa 2 — feita (versão 0.3.0)

O Cow Studio abre direto (`studio.tscn`), com dois espaços: **Peças** (o editor de cubinhos) e **Lógica**.

- Estúdio de Lógica: lista do projeto (modelos, regras, caixinhas, começo do jogo), quadro de caixinhas,
  painel de detalhes e laboratório embaixo.
- Quadro: pôr caixinha com Espaço, botão direito ou "+ Pôr caixinha"; puxar um fio até o vazio mostra só
  as caixinhas que encaixam e liga sozinho; fios que não encaixam são recusados com explicação; campos para
  escrever valores direto na caixinha, com lista ▾ de propriedades, modelos e eventos do projeto;
  desfazer e refazer; duplicar (Ctrl + D); organizar sozinho; abrir caixinha por dentro (dois cliques) e voltar.
- Busca de caixinhas: por nome, por descrição e por intenção com palavras comuns ("quando acontecer",
  "sorte", "aumentar", "perto"…); exemplo de uso nas mais comuns; ★ favoritas; usadas há pouco; categorias
  recolhidas, com as mais usadas abertas.
- Fábrica: escolher caixinhas e "Fazer caixinha"; editar entradas, saídas e caminhos de uma caixinha sua,
  com os fios renomeados em todo lugar que a usa; categoria, cor, versão, quem usa, guardar na biblioteca.
- Modelos: nome, herança, propriedades (tipo, valor inicial; mínimo, máximo, opções e cálculo ficam em
  "mais"), regras marcadas; começo do jogo.
- Problemas em português no painel da direita, com a caixinha marcada em vermelho e clique para achar;
  nomes errados ("Fome" em vez de "fome") com sugestão.
- Laboratório: rodar, pausar, velocidade, recomeçar, emitir evento, entidades com valores mudando (e
  editáveis), registro, problemas, caixinhas acendendo quando rodam, e o passo a passo com o valor lido e
  devolvido por cada caixinha.
- Primeiros passos: tutorial de 8 passos que só avança quando a pessoa faz de verdade.
- Sem medo de errar: salva sozinho a cada 20 s, cópia de segurança a cada 5 min (as 15 últimas), voltar
  para uma cópia, duplicar modelos, regras e caixinhas.

Conferido com fotos da tela numa tela virtual, com roteiros que chamam as mesmas funções dos botões.
O mouse de verdade (arrastar fios, clicar) não foi testado por uma pessoa.

### Etapa 3 — feita (versão 0.4.0)

- Espaço **Mundo**: chão em grade de alturas com 7 tipos (grama, terra, areia, pedra, água, grama escura, neve),
  pintar, subir, descer e alisar, carimbar entidades, escolher e mover, girar (R), apagar, desfazer,
  vários mundos por projeto ("Começa aqui" marca onde o jogo começa), tamanho do chão, hora do dia e
  letras ou formas.
- Espaço **Jogar** (botão ▶ Testar): o mundo rodando em letras, isométrico, com o dia andando, luzes de
  fogo, sombras, a câmera seguindo quem a regra mandar, teclado e a dica "E · Pinheiro" perto do que se usa.
- Modelos ganharam **Aparência** (uma peça do espaço Peças). Propriedades especiais que o mundo entende:
  `posicao` (y é a altura acima do chão), `giro`, `tamanho`, `luz` e `aparencia`.
- Caixinhas novas da categoria Jogador: Tecla apertada, Direção do teclado, Câmera seguir, Mudar aparência.
  "Mover" e "Ir em direção a" viram a entidade para onde ela anda.
- Exemplo "Clareira": herói que anda com W A S D, árvores e pinheiros (que herdam de Árvore) que viram toco
  em 3 golpes de E, dão madeira e crescem de novo depois de 30 segundos; fogueira, casa e pedras. Tudo isso
  são regras de caixinhas no projeto, nada escrito no motor.

### Descoberta e criação guiada (também na 0.4.0, pela diretriz de descoberta)

- A busca abre com "O que você quer fazer?" e 13 grupos por intenção; pela busca, "Pelo nome" e "Pelo que
  você escreveu" (palavras como machucar, crescer, ovo, perto, sorte).
- Sugestões pelo contexto: ao puxar um fio, aparecem primeiro as caixinhas que costumam vir depois daquela.
- "Em palavras": a regra lida como frases (QUANDO, SE, SENÃO), feita do próprio grafo; clicar numa frase
  mostra a caixinha. Só leitura por enquanto: editar pelas frases fica para depois.
- Fábrica guiada em 5 passos (nome, o que dá para configurar, o que devolve, categoria/cor/ícone, pronto):
  valores escritos lá dentro podem virar entradas configuráveis.
- Primeiros passos virou uma lista de 5 desafios: galinha com fome, procura comida, bota ovos, ovos chocam,
  árvore que cresce. Cada passo confere o que a pessoa fez.

Os grupos por intenção de gerar cenário, forma, efeito, som, animação e interface entram quando esses
estúdios existirem (não há tela vazia para eles).

### Zoom dinâmico das letras (0.4.1)

- A grade de letras ficou presa ao mundo: andar com a câmera não faz mais as letras "escorregarem"
  e o capim mexe sempre do mesmo jeito no mesmo lugar.
- O tamanho das letras acompanha o zoom ("letras por metro"). Passando da maior letra, cada letra se
  divide em 4; abaixo da menor, 4 viram 1. Perto desses limites as duas grades se misturam, então não há
  pulo (teste automático confere: o tamanho anda sem saltos e fica sempre entre a menor e a maior).
- Filtro contra cintilação: as letras ficam numa pilha com versões menores prontas; letra miúda vira a
  média dela mesma. De longe o fundo de cada célula acende um pouco, para o conjunto parecer uma imagem.
- Cores, luz, sombras, dia e noite e o capim mexendo vêm do mesmo passo de dados de antes: nada se perde.
- Zoom suave (pela escala), mirando no mouse no editor. "Letras e zoom…" no espaço Mundo: letras por
  metro, menor e maior letra, mais perto e mais longe, e em "Mais": suavidade, roda do mouse no jogo, filtro.
  Tudo muda na hora, na vista atrás do painel, e fica salvo no projeto.
- Caixinhas "Zoom da câmera" (ver tantos metros, aproximar, afastar) e "Zoom agora". Respeitam os limites.
- Medido aqui, sem placa de vídeo (renderização por software, vista de 1049×792): o passo das letras custa
  cerca de 14 ms de 118 ms por quadro (só formas: 104 ms); o filtro custa uns 8 ms a mais no software. Em
  placa de vídeo isso costuma ser bem menor, mas precisa ser medido no Ryzen 7 7735HS / Radeon 680M.
- Jogos exportados: o Exportar ainda não existe. O jogo exportado vai usar esta mesma vista, então o zoom vai junto.

### Análise do renderizador (pela diretriz de renderização, dez/2026)

Referências que ele mandou (capturas de um MMORPG em ASCII de outra pessoa; não ficam no repositório).
O que elas mostram: modelos 3D lisos e bem detalhados (armadura, capuz, capa); letras escolhidas pela luz,
pelo material e pela direção da superfície (`/ \ | ( ) ~`); água que reflete o personagem e a lua, com
traços que seguem as ondas; capim denso feito de traços; fundo preto, só as letras com cor.

Como era: um passo 3D escrevia dados (material, tinta e uma luz feita à mão) e outro passo trocava por
letras. A luz feita à mão não tinha sombras de verdade (só manchas redondas), reflexo nem oclusão.

Caminhos possíveis:
1. Cena 3D convertida em letras na tela (o que já existia). Custo fixo por pixel, aproveita tudo que a
   placa de vídeo faz.
2. Letras como objetos soltos no espaço 3D. Milhões de objetos, pisca ao girar, não cresce bem. Descartado.
3. Híbrido: cena 3D com luz de verdade, um passo de dados para material e bordas, e a grade de letras
   presa ao mundo. **Escolhido**: guarda o que já funciona e tira o limite da luz feita à mão.

Feito agora (0.4.2):
- Passo de luz de verdade sobre o mesmo mundo: sol e lua com sombras, luzes das coisas (a fogueira vira
  luz de verdade), oclusão nos cantos, reflexos na água, brilho em volta do que emite luz.
- As letras pegam a cor e a força da luz desse passo; o material e as bordas continuam do passo de dados.
  No escuro as letras guardam um pouco da cor do material, para não sumirem.
- Qualidade Simples (a luz antiga, leve), Média (sombras) e Alta (sombras suaves, oclusão, reflexos), em
  "Letras e zoom… › Mais".
- O projeto passou a usar o Forward+ (Vulkan), com volta automática para OpenGL se faltar Vulkan.
- Aqui só há Vulkan por software: cerca de 0,6 s por quadro, número que não diz nada sobre a Radeon 680M.
  Precisa medir lá.

Limites fundamentais encontrados:
- O detalhe vem da peça. Personagem como o da referência precisa de peças bem mais finas ou de formas lisas
  (Arte ampliada).
- As bordas só aparecem entre materiais; falta a direção da superfície.

Feito depois (0.4.3):
- Contornos: onde a luz muda de repente entre células vizinhas, a letra segue a borda (`| / - \ ( )`).
- Água: reflete o que está acima dela usando a altura guardada no passo de dados (no isométrico o reflexo
  de uma coisa a "a" metros de altura aparece 2a abaixo do pé dela). O reflexo usa as letras do próprio
  material refletido, mais escuras e azuladas; ondas tremem o reflexo e trocam letras; espuma na beira.

Estúdio de Materiais (0.5.0):
- Espaço novo "Materiais": criar materiais (até 27 por projeto) e cores (até 31), ou mudar os prontos.
  (Desde a 0.49.0: até 59 materiais e 64 cores.)
  Cada material tem nome, 7 letras da sombra para a luz (com conjuntos prontos para começar), liso ↔ áspero,
  metálico, brilha sozinho, transparente e força das letras. Prévia na hora (bola, cubo e coluna em letras).
- Tudo vale nas peças (os botões de material e tinta do espaço Peças leem o catálogo do projeto), no mundo e no jogo.
- Transparente: no passo de luz a cor mistura com o que está atrás; no passo de dados uma parte dos pontos some
  e as letras de trás aparecem no meio.
- Caixinha "Trocar material": na aparência de uma entidade, um material passa a ser desenhado como outro
  (pedra que esquenta, armadura que brilha). Guarda na propriedade "troca_material" da entidade.
- Salvo no projeto (projeto.cow.json: "materiais" e "cores").

Próximos passos do renderizador, nesta ordem:
2. Capim e vegetação densa em traços.
3. Peças mais finas e personagens com partes e equipamentos (Arte ampliada).
4. Medir no Ryzen 7 7735HS / Radeon 680M e acertar as três qualidades.

Depois disso volta o Estúdio de Mundos, na ordem de prioridade da diretriz de Mundos.

### Efeitos visuais (0.5.1)

- Espaço "Efeitos": efeitos feitos de camadas. Cada camada: onde nascem (ponto, disco, anel, bola, área),
  quantas por segundo e quanto vivem, letras e cores ao longo da vida, tamanho e brilho do começo ao fim,
  movimento (sobe, vento, espalha, peso, gira, puxa ao meio) e quando começa, para e cresce. Linha do tempo
  com as camadas, prévia ao vivo, modelos para começar (fogo, fogo pegando, fumaça, faíscas, magia, chuva,
  explosão) que depois se muda à vontade.
- No mundo: a propriedade "efeito" de um modelo prende o efeito na entidade (a fogueira do exemplo tem fogo);
  caixinhas "Mostrar efeito" (uma vez, num ponto ou numa entidade, podendo seguir) e "Prender efeito".
- O efeito ilumina em volta (luz de verdade) e as letras dele são desenhadas pelo passo das letras.
- Proteções: no máximo 2500 letras por efeito e 200 efeitos soltos ao mesmo tempo; aviso no painel quando
  um efeito passa de 1500 letras.

### Mundos — edição manual (0.5.2)

- Ferramentas agrupadas pelo que se quer fazer: Escolher (escolher e mover, selecionar área), Esculpir,
  Pintar, Pôr coisas, Apagar. O painel mostra só o que serve para a ferramenta escolhida.
- Esculpir com modos: subir, descer, alisar, nivelar (até a altura de onde começou), ruído e erosão.
  Pincel com tamanho, força, formato (redondo ou quadrado) e beira suave (em "Mais"). Botão direito faz o
  contrário; Shift alisa. O pincel aparece desenhado no chão, seguindo o relevo.
- Pintar o chão com o mesmo pincel (formato e beira que mistura com o chão de antes).
- Selecionar área: arrastar marca um retângulo; filtro por tipo de coisa; copiar coisas (ou coisas e chão),
  colar, mover (recortar), apagar, tirar 1 de cada 4, girar ao acaso, trocar o modelo de tudo, subir ou
  descer o chão da área e pintar o chão da área.
- Coisa escolhida: giro, tamanho, altura e camada.
- Camadas: Terreno, Vegetação, Construções, Objetos, Criaturas, Efeitos, Regiões e as que você criar.
  Cada uma pode ser escondida ou travada (travada: nada nela é escolhido, mexido ou apagado sem querer;
  Terreno travado não deixa esculpir nem pintar). A camada vem da coisa, do modelo ("camada") ou é Objetos.
- Limite que continua: o chão é um mapa de alturas (sem cavernas nem saliências). Cavernas, túneis e
  pontes entram pela construção modular (peças de cubinhos encaixadas), não pelo chão. Desde a 0.46.0 as
  formas do espaço Peças têm Rocha, Ilha flutuante e Túnel (arco) para isso.

### Mundos — fábrica de pincéis e carimbos (0.6.0)

- Ferramenta "Pincel de coisas": cada pincel é seu. Diz o que espalha (vários elementos, cada um com chance,
  tamanho menor e maior e giro ao acaso), quanto (densidade por m²) e com que distância mínima, onde pode
  (inclinação máxima, altura mínima e máxima, só em certos chãos, na água ou não), se pinta o chão junto, e
  uma semente para sortear outro arranjo. Botão direito tira as coisas do pincel.
- Os pontos vêm de uma grade presa ao mundo com sorteio fixo por casa: passar duas vezes não empilha, e a
  prévia (pontinhos verdes) mostra exatamente onde as coisas vão cair.
- Pincel ligado à lógica: uma caixinha de cálculo sua pode decidir ponto por ponto. Ela recebe ponto, altura,
  inclinação e chão e devolve colocar (sim/não), modelo, tamanho e giro.
- Carimbos: Selecionar área › "Virar carimbo" guarda as coisas (e o chão) da área. A ferramenta "Carimbos"
  põe com giro, tamanho, com ou sem o chão, e variações (girar todo ao acaso, coisas que faltam, tamanhos
  diferentes) para cada carimbada sair diferente. Contorno e prévia antes de clicar.
- Pincéis e carimbos ficam no projeto. A biblioteca pessoal para levar a outros projetos fica para depois.

### Construção (0.6.1)

- Ferramenta "Construir" no espaço Mundo: Sala (arraste: piso e quatro paredes), Parede (de uma ponta à
  outra), Piso, Telhado (duas águas em cima das paredes do andar), Porta e Janela (clique na parede: abre o
  buraco e põe a porta ou a janela), Escada (até o próximo andar, R gira). Andar (térreo, de cima, subsolo),
  "ver só até este andar", pé-direito, espessura, inclinação do telhado, grade de encaixe, nivelar o chão
  embaixo, e material e cor de paredes, piso e telhado (os materiais do projeto).
- Cada parte é uma entidade comum com a aparência especial "@parede", "@piso"...: a forma vem das
  propriedades (comprimento, altura, espessura, aberturas...), então dá para mudar valores, copiar, apagar,
  virar carimbo e pôr regras (estruturas que quebram, porta trancada). Os modelos de construção são criados
  no projeto na primeira vez que se constrói.
- Porta funciona: abre e fecha com E (regra "Porta abre e fecha", que você pode mudar).
- Colisão: paredes, portas fechadas e coisas com a propriedade "solido" seguram quem anda pelas caixinhas
  "Mover" e "Ir até" (escorrega ao longo da parede). Caixinha "Cabe aqui?" para regras.
- No jogo, quando quem a câmera segue entra numa construção, o telhado e os andares de cima somem.
- Caixinhas do grupo Construção (Construir parede, piso, telhado, Abrir porta ou janela) para geradores de
  casas e para o jogador construir nos jogos, com os custos e regras que você inventar.
- Construção modular: em "Pôr uma coisa", "Encaixar" usa grade, gira de 90 em 90 (R), escolhe a altura (para
  empilhar) e encosta a peça na vizinha, face com face e alinhada.
- NPCs acham caminho (0.8.1): caixinha "Ir até (contornando)" usa A* numa grade de meio metro em volta
  de paredes, portas fechadas e coisas sólidas (olha até 10 m além do caminho reto), anda pelo caminho e
  refaz se travar. Segue por "andando", "chegou" ou "sem caminho".
- Falta: mobília pronta (é só pôr coisas do projeto dentro). A luz de dentro separada da de fora veio na 0.22.0.

### Mundos — geração por caixinhas e regiões (0.7.0)

- Evento "Ao gerar o mundo" (regra do Mundo) e caixinhas de Terreno: Para cada casa do chão, Ruído (0 a 1,
  com escala, semente e camadas: a base de morros, ilhas, biomas, temperatura e umidade), Altura do chão,
  Mudar altura (definir, somar, no mínimo, no máximo), Pintar o chão, Tipo de chão, Inclinação, Tamanho do
  mundo, Usar pincel e Usar carimbo (os pincéis e carimbos que você criou viram parte do gerador).
- Ferramenta "Gerar": semente (a mesma semente dá o mesmo mundo), gerar o mundo todo ou só a área marcada,
  tirar as coisas antes ou não; Ctrl+Z desfaz. Sem regra de geração ainda, um botão cria uma regra simples
  (morros, lagos, pedras e árvores) para começar e mudar à vontade.
- As coisas criadas pela geração não rodam as regras delas durante a geração. Limite de caixinhas maior na
  geração (5 milhões), com aviso se passar.
- Regiões: ferramenta "Regiões" desenha retângulos e círculos com nome, prioridade, "protegida" e valores
  inventados (temperatura, dono, perigo...). A geração não mexe nas regiões protegidas (chão e coisas).
- Regras: "Ao entrar na região" e "Ao sair da região" (na entidade, ou no Mundo para qualquer uma, com
  "quem"), "Está na região?", "Regiões no ponto" e "Valor da região".
- O chão também é do jogo: as caixinhas de Terreno funcionam ao jogar (cavar, aterrar, pintar) e a tela
  refaz o chão quando ele muda.
- Feito depois: progresso e cancelar durante uma geração longa e chão em pedaços (0.12.0); mundos
  maiores que a memória (0.27.0).

### Poderes e combate (0.7.1)

Análise pela diretriz de poderes: já existiam propriedades livres (vida, mana, fúria, qualquer uma), eventos,
estados (para combos, bloqueio, esquiva, atordoado), esperar e "a cada" (golpes com tempo, veneno), sorte,
fórmulas, perto e mais perto, mover, efeitos visuais, trocar material e emitir eventos. Faltava o que não dá
para montar só com isso: coisas que voam e acertam, áreas de impacto com forma, empurrão com física,
mudar por um tempo e voltar, recarga, interromper, tremer a tela e um jeito de ver o que acontece.

Feito (nada de atributo, fórmula de dano ou tipo de poder fixo):
- "Lançar": cria um projétil de qualquer modelo (com efeito, se o modelo tiver), com velocidade, gravidade
  (arco), alcance, raio e "atravessa". Ele acerta coisas, bate em paredes e no chão. Eventos "Ao acertar"
  (no projétil), "Ao ser acertado" (no alvo, com o dono) e "Ao bater" (com a parede, se foi nela; a parede
  também recebe "Ao ser acertado", para estruturas que quebram).
- "Quem está na área": círculo, cone, linha ou quadrado, com filtro de modelo; devolve a lista.
- "Empurrar": força numa direção (e para cima); desliza, para aos poucos pelo atrito e não atravessa paredes.
- "Mudar por um tempo": soma e depois tira (lentidão, força extra, veneno com "A cada").
- "Recarga pronta?": habilidade de tantos em tantos segundos (segue por "pode" ou "ainda não").
- "Interromper": cancela o que a entidade estava esperando para fazer.
- "Para onde olha" e "Tremer a câmera".
- Testar: no jogo, F3 mostra as áreas de impacto, as trajetórias dos projéteis e os números que mudam
  (vida −25) subindo em cima de quem mudou. Um mundo "arena" com alvos serve de laboratório de habilidades.
- Uma habilidade inteira (custo, recarga, golpe, efeito, tremor) vira caixinha reutilizável pela Fábrica.
- Animações e sons sincronizados vieram com os estúdios de Animação e Som (0.10.0, 0.11.0).
  A tela de configuração rápida de poderes veio na 0.29.0 (Lógica › ⚡ Poder).

### Telas, interfaces e conversas (0.8.0)

- Espaço novo "Telas" (Estúdio de Interfaces). Uma tela é uma lista de elementos: Texto, Barra, Botão,
  Painel, Grade (slots) e Letras (ASCII). Arrastar para mover, quadradinho do canto para o tamanho,
  alinhamento automático (encosta nas bordas, no meio e nas outras peças, com linhas-guia), Delete, Ctrl+Z.
- Âncoras (nove cantos e meios) e escala automática: desenhado para 1920×1080, funciona em qualquer janela;
  prévia em 16:9, 16:10, 4:3, 21:9 e celular deitado.
- "O que ele mostra?": de quem (o jogador, o Mundo, uma entidade pelo nome, a primeira de um modelo), qual
  propriedade e o máximo (número ou outra propriedade). Textos com {propriedade}: "Vida: {vida}/{vida_max}".
- "Quando aparece": sempre, quando a propriedade muda (por X segundos; a barra de vida que aparece ao levar
  dano) ou quando ela compara com um valor.
- "Ao clicar": avisar um evento (na grade vem o item e a posição: inventário, hotbar), abrir, fechar ou
  alternar uma tela. Telas têm camada (ordem), "começa aberta" e "segura os cliques" (menus).
- Laboratório: um jogador de teste de qualquer modelo, com os valores em controles deslizantes, e listas
  enchidas com itens de teste; "▶ Testar" faz as condições e os cliques funcionarem ali mesmo.
- Caixinhas (grupo Interface): Abrir, Fechar, Abrir ou fechar tela, Tela aberta?, Aviso na tela, Balão de fala.
- Conversas (aba no espaço Telas): falas em cartões, quem fala, textos que variam ao acaso ("Olá!|Oi!"),
  respostas que levam a outras falas, condição (só aparece se...), consequência (soma numa propriedade do
  jogador) e evento avisado. Testar a conversa no painel. Caixinhas "Começar conversa" e "Em conversa?".
  No jogo: caixa de conversa embaixo, números escolhem, Enter continua; avisa "fim da conversa".
- Inventários, itens, equipamentos e crafting: não há sistema fixo. Itens são entidades ou tabelas numa lista
  (propriedade), equipamentos são propriedades que você inventa (seis braços = seis propriedades), e a grade
  mostra qualquer lista; as regras decidem peso, empilhar, receitas e o que acontece ao clicar (com as
  caixinhas do grupo Itens, desde a 0.39.0).
- O que faltava aqui foi feito depois: arrastar itens entre grades e telas no mundo (0.13.0), movimentos
  e entrada das telas (0.13.0), caixa da conversa feita como tela (0.20.0) e componentes reutilizáveis (0.26.0).

### Exportar e modo jogo (0.9.0)

- O jogo abre sozinho, sem o Studio: cena "jogo.tscn", com "--jogo=<pasta do projeto>" na linha de comando
  ou o projeto dentro de res://jogo (jogo exportado). Começa no mundo inicial, com as telas, o zoom, a luz e
  tudo o mais; Esc duas vezes sai.
- Botão "Exportar": faz Documentos/Cow Studio/exportados/<jogo>/ com a pasta do jogo e os atalhos
  jogar.sh e jogar.bat. Se o Godot tiver os modelos de exportação instalados, também gera o programa do
  jogo (Linux ou Windows) nessa pasta, pelos modelos "Jogo Linux" e "Jogo Windows" de export_presets.cfg.
- Teste novo: todos os scripts do Studio compilam (a 0.8.1 tinha uma chave repetida na busca que impedia
  o Studio de abrir; corrigido aqui).

### Animação (0.10.0)

Espaço novo **Animação**, com duas partes:

- **Esqueleto** de uma peça: as partes que se mexem (braço, perna, cabeça, cauda, roda, tampa...), cada
  uma com nome, pai e ponto de giro. Os cubinhos de cada parte são pintados na prévia (pincel em bola ou
  "ligados da mesma cor"); o ponto de giro é marcado clicando na peça (vai para o meio da parte ali);
  "Espelhar para o outro lado" copia uma parte (braço direito para o esquerdo). Os cubinhos sem parte
  ficam no "corpo". O esqueleto fica no projeto, por peça (`esqueletos`), e o espaço Peças continua igual.
- **Movimento**: linha do tempo com quadros-chave por parte e canal (giro, posição, tamanho, material,
  cor, visível) e por propriedade da entidade; 7 curvas (suave, linear, entrada, saída, salto, elástico,
  quique); faixas em "onda" para movimentos repetitivos (cauda, respiração, hélice); marcas que viram o
  evento "Ao chegar na marca"; repetir ou ficar no fim; velocidade; camadas (andar na 0 e acenar na 1);
  modo somar; transição entre animações; copiar e colar pose; arrastar uma parte na prévia para girar.
  "Junto com" toca outra animação ao mesmo tempo na prévia, para ver as camadas.
- **Tocar sozinho**: num modelo de entidade, regras como "andando → Andar", "parado → Parado",
  "no ar", "no chão" ou "propriedade compara". Uma animação pedida pela lógica na mesma camada (um
  golpe) tem a vez até acabar.
- Caixinhas novas (grupo Animação): Tocar animação, Parar animação, Tocando animação?, Velocidade da
  animação, Tempo da animação, Mexer parte (por cima da animação: olhar, apontar), Soltar parte, e os
  eventos Ao chegar na marca e Ao terminar a animação.
- Uma animação vale para qualquer peça com partes do mesmo nome.
- O desenho do mundo agora monta cada peça com esqueleto como juntas (uma por parte), nos dois passos
  (dados e luz). Peças sem esqueleto ficam como antes.
- Interfaces: elementos com movimento (pulsar, piscar, tremer, flutuar, balançar), sempre, quando um
  valor muda ou quando uma propriedade compara (a habilidade pronta pulsando); telas com entrada ao abrir
  (surgir, deslizar, crescer).
- Desafio novo nos Primeiros passos: "Um personagem que anda".
- A partida salva não guarda as animações que estavam tocando (como as esperas): os movimentos automáticos
  voltam sozinhos.
- Cinemáticas com várias entidades e câmera vieram nas Cenas (0.15.0), e o som nas marcas com o Estúdio de
  Som (0.11.0). A animação procedural dentro da própria faixa (fórmula ou caixinha) veio na 0.30.0.

### Som e música (0.11.0)

Espaço novo **Som**, sem precisar de arquivo nenhum:

- **Sons por síntese**: camadas misturadas, cada uma com onda (seno, quadrada, serra, triângulo,
  pulso), ruído (branco, grave, com tom), frequência que sobe ou desce, vibrato, envelope (ataque,
  queda, sustentação, soltura), filtro (passa-baixa, passa-alta, passa-faixa, com o corte mudando
  durante o som), distorção e volume. No som inteiro: eco, reverberação, tom e velocidade separados
  (o som é refeito com outras frequências ou outros tempos), repetir (laço sem emenda, para ambientes e
  motores) e variação sorteada de tom e volume a cada vez que toca (passos e golpes não ficam iguais).
  Começa do zero ou de um ponto de partida (Impacto, Explosão, Tiro, Magia, Rugido, Passo, Moeda,
  Motor, Vento, Nota). A prévia desenha a onda e o envelope da camada escolhida.
- **Músicas num sequenciador**: pistas, cada uma tocando um som do projeto como instrumento (a nota
  muda o tom dele), numa grade de passos (compassos, batidas, passos, batidas por minuto). Cada pista
  pode ter o volume ligado a uma propriedade do jogador ou do mundo: a trilha dinâmica (tambores que
  entram conforme o perigo sobe).
- **No jogo**: caixinhas Tocar som (no lugar de uma entidade ou ponto: mais alto perto, do lado certo),
  Parar som, Prender som (fica repetindo na entidade; também pela propriedade "som" do modelo), Tocar
  música (misturando com a anterior), Parar música e Música tocando. As marcas das animações e os botões
  das telas podem tocar um som sozinhos.
- O som espacial usa a posição na tela (o som 2D do Godot), que combina com a câmera isométrica.
- Testes medem a síntese de verdade: a frequência (contando cruzamentos do zero), tom e velocidade
  separados, envelope, filtro, eco, limite de volume, notas da música no lugar certo e o volume ligado.
- Não deu para ouvir aqui (a máquina de nuvem não tem placa de som): os números estão certos nos testes,
  mas o gosto do som só ele pode julgar.
- Acordes funcionam (várias notas no mesmo passo). Sons gravados, som abafado atrás de paredes e música
  mexida pelas regras vieram na 0.28.0.

### Mundos grandes (0.12.0)

- **Chão em pedaços** de 32 × 32 casas: ao esculpir ou pintar, só os pedaços que mudaram são refeitos
  (cada pedaço tem uma impressão digital, com uma casa de margem por causa das normais).
- **Coisas iguais em lotes**: árvores, pedras e tudo o que é igual e está parado vira uma malha desenhada
  muitas vezes, separada por pedaços de 32 m do mundo (o que está fora da tela não é desenhado).
  Personagens com esqueleto, animados, escolhidos no editor ou com material trocado continuam separados.
- **Nível de detalhe**: de longe (zoom acima de 45 m e de 100 m) as peças dos lotes usam versões com
  menos cubinhos (2 × 2 × 2 e 4 × 4 × 4 viram um). As letras ficam miúdas de longe, então não se nota.
- **Só o que mudou é redesenhado no jogo**: o sim avisa quais entidades mudaram; as paradas não custam nada.
- **Simulação por distância** (no modelo, "Longe do jogador"): longe, as regras "A cada" e "A cada quadro"
  rodam mais devagar (uma vez a cada N) ou param. "A cada" ganhou a saída "passou" (os segundos desde a
  última vez), para a conta continuar certa.
- **Gerar noutra linha**: a geração do mundo não trava o Studio; uma janela mostra o andamento e tem
  Cancelar (o mundo fica como estava).
- Medido nesta máquina (processador, sem placa de vídeo): chão de 256 × 256 inteiro 239 ms → 70 ms, e
  mudar um pedaço 2 ms; 3000 árvores no editor 133 ms → 33 ms; no jogo, 3000 coisas paradas 133 ms →
  0,2 ms por quadro, e com 50 andando 1,4 ms. As chamadas de desenho caem de 6000 para 128 (lotes).
  Precisa medir no Ryzen 7 7735HS com a Radeon 680M.
- Corrigido: o gerador de exemplo ("Criar um gerador para começar") punha árvore em metade das casas
  (a chance estava num campo com nome errado); agora são 2%.
- Mundos maiores que a memória e regiões que dormem inteiras vieram na 0.27.0 (mundo aberto).

### Equipamentos, telas no mundo e arrastar itens (0.13.0)

- **Encaixes** no esqueleto (espaço Animação › Esqueleto, ferramenta "◇ Encaixe"): um lugar numa parte
  onde outra peça pode ser presa, com posição e giro, e uma peça de prévia só para ver ali.
- **Equipar**: caixinhas Equipar, Desequipar e Equipado em (grupo Visual). A peça presa acompanha a
  parte quando o corpo anima (espada na mão, elmo na cabeça, mochila nas costas). Fica na propriedade
  "equipar" da entidade (encaixe → peça).
- **Telas no mundo**: uma tela pode ficar em cima de cada entidade de um modelo (a vida em cima da cabeça
  dos inimigos, o nome dos NPCs), numa caixa do tamanho escolhido, a uma altura e até uma distância.
  Nos elementos, "De quem" ganhou "A entidade onde a tela está". O editor mostra a caixa no meio, com o
  lugar da entidade marcado.
- **Arrastar itens**: uma grade pode deixar arrastar os itens para outra casa ou outra grade (outro
  inventário, um baú): numa casa vazia o item passa, numa ocupada eles trocam. Depois acontece o evento
  "item arrastado" (com o item, de onde, para onde e as posições); soltar fora dá "item solto fora".
  Um clique sem arrastar continua fazendo a ação de clique da grade.
- Corrigido: uma tela no mundo perto da borda desenhava por cima da barra do Studio.

### Biblioteca (0.14.0)

- Botão **Biblioteca** na barra de cima. "Levar para a biblioteca": escolha modelos, peças, animações,
  sons, músicas, efeitos, telas, conversas, pincéis, carimbos, caixinhas, regras ou materiais; vai junto
  tudo de que eles dependem (um modelo leva o modelo de quem herda, as regras, as caixinhas, a peça com
  o esqueleto, as animações que tocam sozinhas, os efeitos e sons das propriedades e os recursos que as
  caixinhas citam, como os modelos que as regras criam). Fica um pacote na pasta da biblioteca.
- "Trazer": de um pacote da biblioteca ou direto de outro projeto seu. O que já existe igual fica; o que
  existe diferente fica como está, a não ser com "Trocar os que já existem aqui e estão diferentes".
- Assim um sistema inteiro (combate, sobrevivência, clima, vila) passa de um jogo para outro, e cada
  projeto deixa o próximo mais fácil. Testado: a árvore do exemplo, levada para um projeto vazio, leva
  a regra, as duas peças, e a regra roda lá.
- Trazer com outro nome veio na 0.25.0 (ficam as duas versões).

### Cenas (0.15.0)

- No espaço Telas, a aba **Cenas**: uma cinemática é uma linha do tempo com ações em linhas (Câmera, cada
  personagem, Som e música, Tela, Lógica). Ações: câmera (olhar para um lugar ou seguir alguém, zoom, giro,
  quanto tempo leva e com que curva), andar até, pôr em, virar, tocar animação, falar (balão), som,
  música, efeito, legenda, escurecer/clarear, evento e conversa.
- A prévia mostra o mundo no instante escolhido: quem anda já aparece no caminho, a câmera onde a cena
  manda, balões, legenda, transição e as faixas de cinema. "Marcar no mundo" escolhe um lugar clicando
  na prévia. Os blocos se arrastam no tempo; botão direito apaga; ações que se cruzam ficam em faixas.
- No jogo: caixinhas **Tocar cena**, **Parar cena**, **Em cena?** e o evento **Ao terminar a cena**.
  A cena pode segurar o jogador, Enter pula (quem ia andar chega direto ao lugar final) e uma conversa
  no meio faz a cena esperar a escolha. "Ver no jogo" joga e toca a cena.
- Conserto: desde a 0.13.0 os balões, avisos e a caixa de conversa do jogo só apareciam quando havia uma
  tela no mundo (e repetiam uma vez por entidade). Voltaram ao lugar certo.

### Inteligência artificial (0.16.0)

- Espaço **IA** (aba nova). Uma **mente** é um recurso do projeto, dado a um modelo (os filhos herdam);
  nada vem pronto, ele inventa tudo:
  - **Necessidades** que sobem ou descem por hora do jogo (fome, sono, tédio...), com mínimo e máximo.
  - **Personalidade**: traços sorteados no nascimento entre "de" e "até" (o escrito na entidade vale mais).
  - **Emoções** que as regras sobem e que voltam sozinhas ao repouso.
  - **Percepção**: vê na frente (distância, ângulo, paredes tapam ou não), ouve perto de qualquer lado,
    e escolhe quais modelos percebe (nenhum marcado = quem tem mente e o jogador).
  - **Comportamentos** com **considerações**: uma medida (propriedade, distância até um modelo, quantos
    há por perto, quantos ela percebe, hora do dia, relação, lembrança, tempo no comportamento, uma
    caixinha de cálculo dele, sorte) levada para 0..1 por uma curva (sobe, desce, devagar, rápido,
    meio, pontas, degrau, dentro, fora). A nota é o produto (com compensação para quem tem muitas)
    vezes o peso; "teimosia" dá vantagem ao comportamento atual e "sorte" varia a escolha.
- O comportamento que ganha vira o **estado** da entidade: as regras dizem o que cada um faz com
  "Ao entrar no estado". Assim tudo continua na Lógica (diretriz: tudo integrado ao Estúdio de Lógica).
- **Laboratório da mente** (à direita): sliders para cada medida e as notas em barras, com quem ganha e
  o que mais pesou. No jogo, **F3** mostra em cima de cada um o que está fazendo e as três maiores notas.
- Caixinhas (grupo IA): Decidir agora, O que está fazendo, Nota de um comportamento, Ligar ou desligar a
  mente, Percebe?, Quem percebe, Lembrar, Lembrança, Esquecer, Contar para quem está perto, Relação,
  Mudar relação (mútua), Quem mais (ou menos) sente, Entrar e sair do grupo, Membros, Está no grupo?,
  Andar em bando, Fugir de, Aprender e O que aprendeu. Eventos: Ao perceber alguém, Ao perder de vista
  e Ao ficar sabendo.
- No modelo (Lógica), a escolha "Mente (IA)". A biblioteca leva a mente junto com o modelo (e as
  caixinhas que as considerações usam), e agora também leva **cenas** (com conversas, animações, sons,
  músicas e efeitos delas), que tinham ficado de fora na 0.15.0.
- O que mapeia para a diretriz: objetivos e prioridades = comportamentos e pesos; rotinas = hora do dia
  numa consideração; máquinas de estados = os estados; árvores de comportamento = as regras de cada
  estado (sequência, condição, escolher); navegação = "Ir até (contornando)", "Fugir de", "Andar em
  bando"; comunicação = "Contar" e eventos; aprendizado por regras = "Aprender". Não existe um editor
  gráfico de árvore de comportamento separado.
- Desempenho (medido aqui, `testes/medir_ia.gd`; cada mente pensa a cada 0,5 s, 4 comportamentos com
  distância, percepção de 12 m com paredes): 200 mentes 1,2 ms por quadro, 1000 mentes 7,4 ms, 3000
  mentes 24 ms. Para muitas, "Pensa a cada" maior ou "Longe do jogador" (longe e parado, a mente não
  roda). Para chegar nisso: as medidas iguais usadas por vários comportamentos são medidas uma vez por
  decisão, e os sólidos (paredes, portas, coisas "solido") ganharam um índice de espaço só deles, que
  também deixa mais rápido todo andar que não atravessa paredes. Antes: 6,0 ms com 200 mentes.
- Escolhas feitas por Claude: os atores de uma cena tocando não decidem sozinhos (a cena manda neles);
  a mente desligada continua sentindo e percebendo; o F3 não mostra os "+0" das necessidades subindo.

### Controles e física (0.17.0)

- Na Lógica, "Começo do jogo › Controles e física":
  - **Ações** com nome (pular, atacar...) ligadas a teclas, botões do controle de videogame e do mouse.
    O "+ entrada" espera a próxima tecla ou botão.
  - **Teclas de andar** trocáveis (o direcional do controle já vem junto) e a folga do analógico.
  - **Gravidade do mundo**.
- Uma ação vale como tecla: "Ao apertar tecla" e "Tecla apertada" aceitam PULAR, e também CONTROLE A ou
  MOUSE ESQUERDO direto. Trocar a tecla não mexe nas regras.
- No jogo: o analógico esquerdo anda (com força de 0 a 1 em "Direção do teclado"); o direito mira
  (caixinha "Mira"; sem controle, a mira vai do personagem até o mouse). Gatilhos LT e RT viram botões. A
  conversa continua com A, a cena pula com START ou A, e "Vibrar o controle" faz o controle tremer.
  Caixinhas "Mouse" (ponto no chão, quem está ali, botões) e "Girar a câmera".
- **Corpos**: a física de cada coisa vem das propriedades dela (massa, atrito no chão, arrasto no ar,
  quica, gravidade, raio). No modelo, o botão "Dar corpo físico" põe as que faltam.
- Caixinhas do grupo **Física**: Impulso (divide pela massa; "Empurrar" também), Força contínua (vento,
  correnteza, nadar), Pular (até tantos metros), Está no chão?, Velocidade, Parar o movimento e Corda
  (coleira, corrente, balanço; pode puxar os dois). Eventos: "Ao bater" agora vale também para um corpo
  que bate na parede ou cai forte no chão, e "Ao encostar" vale para as duas coisas que se encontram.
- Andar, nadar, voar e escalar são regras dele: força contínua, gravidade 0 para voar, "O chão em" para
  saber se está na água.
- Escolhas feitas por Claude:
  - no ar o atrito não freia (só o "arrasto"), mas quem não tem gravidade continua parando pelo atrito,
    como antes;
  - uma força dura só o quadro em que foi dada.

### Dados e salvamento (0.18.0)

- **Saves em espaços** (1, 2, "automático"...), pelas caixinhas:
  - Salvar o jogo, Carregar o jogo, Save do espaço, Lista de saves, Apagar save, e o evento Ao carregar
    o jogo.
  - Ele monta a tela de salvar do jeito dele.
  - Fica na pasta de dados do jogo (`saves/<projeto>/`), também no jogo exportado.
- **O que um save guarda**: o jogo inteiro.
  - O tempo e a sorte: o sorteio continua igual.
  - Todas as entidades, com o mesmo número: propriedades (as que apontam para outra entidade voltam
    apontando), marcas de "só uma vez", memórias, relações, aprendizado e grupos.
  - O Mundo, o chão se mudou, as telas abertas, a câmera, a música, os eventos com atraso, o histórico
    e as contagens.
- **Carregar** acontece no começo do próximo quadro: uma regra pode pedir no meio dela. Os índices de
  espaço e de sólidos são refeitos, e "Ao nascer" não roda de novo.
- **Versões**:
  - um modelo apagado do projeto fica de fora, com aviso;
  - uma propriedade nova começa com o valor inicial;
  - um save de formato mais novo avisa.
- **Configurações** que valem para todos os saves e continuam depois de fechar o jogo (volume,
  dificuldade): Gravar configuração e Configuração.
- **Histórico** (Anotar no histórico e Histórico, com frases prontas "Dia 3, 14 h: ...") e
  **contagens** com nome (Contar e Contagem), sem precisar criar propriedade.
- **Bancos de dados**: tabelas que ele preenche numa janela (itens, inimigos, receitas, falas,
  tesouros).
  - Tipos de coluna: texto, número, sim ou não.
  - Dá para colar de uma planilha; coluna só de números vira número sozinha.
  - Caixinhas: Valor do banco, Linha do banco, Linhas do banco (com filtro), Sortear do banco (com
    peso) e Coluna do banco.
  - A biblioteca leva bancos de dados.
- Na Lógica, a seção "DADOS": os bancos, "+ Banco de dados" e "Saves deste projeto" (ver e apagar os
  saves feitos testando, ver e limpar as configurações).
- Limites:
  - uma regra parada num "Esperar" não continua depois de carregar;
  - animações no meio recomeçam (as que tocam sozinhas voltam sozinhas);
  - os bancos de dados não mudam durante o jogo (o que muda fica nas entidades e no Mundo).

### Missões (0.19.0)

- Em Telas, a aba **Missões**. Uma missão tem nome, texto para o jogador, **objetivos** que o jogo confere
  sozinho, condições de falha, tempo limite e a próxima missão (correntes de missões).
- **Objetivos** medem coisas genéricas, sem montar caixinhas:
  - uma contagem que sobe tanto desde o começo da missão (caixinha Contar);
  - um evento que acontece N vezes;
  - uma propriedade (de quem a câmera segue, do Mundo ou de alguém pelo nome);
  - chegar numa região ou perto de alguém;
  - terminar uma conversa;
  - uma caixinha de cálculo dele que diz sim;
  - "manual" (uma regra cumpre).
- Pode ser em ordem (um de cada vez) e ter objetivos opcionais. À direita, "Como o jogador vê".
- **Conversas**: uma resposta pode começar, concluir ou falhar uma missão, e pode só aparecer num estado
  da missão (não começou, ativa, concluída, falhou).
- **Telas**: `{missão}`, `{objetivo}` (com "3/5"), `{objetivos}` e `{missões}` nos textos, e
  `{contagem nome}`.
- **Avisos** "Nova missão", "Missão concluída" e "Missão falhou" (pode desligar por missão).
- Caixinhas (grupo Missões): Começar, Concluir, Falhar, Cumprir objetivo, Como está a missão,
  Objetivos da missão e Missões ativas. Evento: "Quando uma missão..." começa, é concluída, falha ou
  cumpre um objetivo; é onde vai a recompensa.
- O save guarda as missões. A biblioteca leva missões; uma conversa leva as missões que as respostas
  usam, e uma missão leva a próxima.
- Escolha feita por Claude: numa condição de falha, uma entidade com o nome dado que sumiu conta como
  falha (quem você escolta morreu).

### Caixa da conversa do jeito dele (0.20.0)

- A caixa das conversas pode ser uma **tela dele**. Em Conversas, "Caixa de todas" vale para o projeto e
  "Caixa desta" para uma conversa. Ela só aparece durante a conversa e entra com a animação de entrada
  da tela.
- Nos textos, **{falante}** e **{fala}**. Um texto com {fala} pode **digitar**: letras por segundo, com
  um som a cada letra. Continuar mostra o texto inteiro primeiro, e as respostas aparecem quando a fala
  termina.
- Elemento novo **Respostas da conversa**:
  - uma linha por resposta, com o modelo "{n}. {resposta}" ou "▸ {resposta}";
  - cor de destaque quando o mouse passa;
  - o texto de continuar;
  - som do clique.
- "De quem" ganhou **Quem está falando**: retrato em letras, barras e textos ligados a quem fala.
- No editor de telas, a prévia mostra uma conversa de exemplo no lugar de {falante}, {fala} e das
  respostas.

### Arte: formas e mudanças das peças (0.21.0)

- No editor de cubinhos (Peças), a janela **Formas e mudanças…**:
  - **Formas**: caixa, bola, cilindro, cone, pirâmide e anel, de qualquer tamanho, cheias ou ocas,
    com a base no chão de trabalho.
  - **Transformar**: mover, girar em pé, deitar de lado ou para a frente (a base volta para o chão),
    espelhar, de cabeça para baixo, dobrar e metade do tamanho.
  - **Deformar**: torcer (parafuso, chifre), afinar ou alargar para cima (cone, taça), curvar (árvore
    torta, rabo) e deixar irregular (pedra, tronco).
  - **Cortar** acima ou abaixo do chão de trabalho, ou separar como peça nova.
  - **Juntar** outra peça (com cubinho de outro tamanho, ela entra no tamanho desta).
  - **Variações**: cores, forma e superfície diferentes, salvas como nome_v1, nome_v2...
- "Mexe em": a peça toda, ou só os cubinhos da tinta escolhida. Pinta-se uma parte de uma cor e
  mexe-se só nela (o braço, a copa).
- **Simetria**: além do espelho de lado, espelho de frente e trás e "em volta" (3 a 12 cópias em volta
  do eixo de pé: flor, estrela, aranha, criatura de seis braços). Vale para pôr, tirar, pintar e balde.
- Tudo desfaz com Ctrl + Z (uma mudança de cada vez). Deformar pergunta "de onde eu vim?" para cada
  casa nova, assim não sobram buracos.

### Luz de dentro separada da de fora (0.22.0)

- Quando o jogador entra numa construção, o telhado e os andares de cima somem para dar para ver dentro.
  Antes o sol entrava cheio. Agora:
  - a pegada de cada teto escondido vai para os shaders. Debaixo dele, a luz simples perde quase todo
    o sol e parte do céu, e no passo de luz (Média e Alta) a cor fica mais escura;
  - as luzes das coisas (lampião, lareira, fogueira) continuam, então dentro fica com a luz de dentro;
  - o teto escondido continua fazendo sombra de verdade no passo de luz (só sombra, sem aparecer): a
    casa faz sombra no chão de fora mesmo com o telhado escondido.
- A pegada começa meio metro para dentro da beira do telhado: o beiral passa das paredes, e o lado de fora
  delas continua no sol.
- Conferido: com o interior forçado a preto, só o de dentro da sala apaga (paredes de fora não). Nesta
  máquina (Vulkan por software) as sombras do sol não aparecem nem nas árvores, então a parte da sombra de
  verdade fica para conferir no notebook dele.

### Painel de teste do jogo (0.23.0)

- No jogo rodando pelo Studio (▶ Testar), **F4** abre o painel de teste. No jogo exportado ele não existe.
- **Tempo**: pausar (o desenho continua e dá para mexer nas coisas), um passo, velocidade de 0,25× a
  8×, pular uma hora ou um dia (as regras rodam no caminho).
- **Desempenho**:
  - quadros por segundo e milissegundos de cada quadro, com o tempo só da simulação e das regras;
  - memória, placa de vídeo, coisas desenhadas, entidades (mentes, se movendo), eventos e caixinhas
    por segundo;
  - um gráfico dos últimos quadros;
  - **o que mais gasta**: as 5 regras mais caras, com "abrir".
  - Uma explicação em português do que fazer: se o gasto é desenho (qualidade, menos coisas), uma regra
    que roda demais ("A cada quadro" que podia ser "A cada 0,2 s", "Longe do jogador") ou mentes demais.
- **Inspecionar**: escolher clicando no mundo (ou o jogador) e ver e mudar as propriedades na hora
  (número, texto, sim ou não, ponto). Também as regras do modelo, o que a mente está fazendo, e os botões
  seguir com a câmera, copiar e destruir.
- **Criar**: entidades de teste de qualquer modelo perto do jogador, e o **teste de estresse** (+500
  espalhadas, e o painel mostra como o jogo aguenta).
- **Eventos**: acompanhar cada evento com nome em português (nasceu, tecla E, evento "porta aberta",
  entrou no estado, missão concluída...) e para quem foi; "A cada quadro" fica de fora.
- **Problemas**: os avisos do jogo, com "Abrir a regra onde aconteceu" (para o jogo e abre na Lógica).

### Mudar a regra pelas frases (0.24.0)

- Em "Em palavras" (Lógica), cada frase de QUANDO, SE ou de um passo tem **✎**. Abre ali mesmo:
  - os valores escritos daquela caixinha (número, texto com as sugestões do projeto, sim ou não,
    opção, ponto); as entradas ligadas por fio dizem "vem de outra caixinha";
  - **+ Depois disso…** (ou **+ Dentro do SE…**): abre a busca "O que você quer fazer?", e a
    caixinha escolhida entra logo depois desta. O que vinha depois continua depois dela, ela vai para
    um lugar livre do quadro e a frase nova já abre para escrever;
  - **Apagar este passo**: tira a caixinha e liga o que vinha antes no que vinha depois.
- É o mesmo quadro (diretriz de descoberta: "não crie dois sistemas de lógica"). A frase muda o valor da
  caixinha, o quadro se redesenha, e tudo desfaz com Ctrl + Z.
- Conferido na regra "Fome e sede" do exemplo: o valor muda pela frase, a caixinha nova entra entre as
  duas e apagar volta a ligação original.

### Biblioteca: trazer com outro nome (0.25.0)

- Em "Trazer", para o que já existe no projeto e está diferente: fica o meu, troca pelo do pacote, ou
  **traz com outro nome** (ficam os dois). "Árvore" do pacote vira "Árvore (2)" (id arvore_2).
- Tudo o que veio no pacote passa a apontar para o novo:
  - o modelo para a regra nova, a regra para o modelo novo (até dentro das caixinhas, como "Criar
    entidade");
  - a missão para a próxima, a conversa para a missão;
  - a cena para a animação, o som e a música;
  - a peça leva o esqueleto dela.
- O que já era do projeto não muda. Materiais (números de 0 a 31) não ganham outro nome: ficam ou trocam.

### Componentes de interface (0.26.0)

- Um componente é um conjunto de elementos feito uma vez e usado em muitas telas: uma casa de inventário,
  uma barra com nome, uma carta, uma notificação. Fica na lista à esquerda de Telas, em "Componentes".
- Fazer um:
  - "+ Componente novo" abre a caixa dele no editor, aumentada para dar para mexer;
  - ou Shift + clique escolhe vários elementos numa tela, e "Fazer componente com os escolhidos" junta todos
    (no lugar deles fica um elemento que usa o componente).
- Parâmetros: o que muda de uma tela para outra. "[nome]" em qualquer texto dos elementos (o texto, a
  propriedade, a cor, o nome do evento) vira o valor. Cada uso diz os seus valores; sem valor, vale o padrão.
- "De quem" = "Quem o componente mostra": a barra de dentro lê a entidade que a tela dá ao componente.
- "+ Componente" põe um componente numa tela. Maior fica tudo maior, e as âncoras seguram os cantos.
  "Abrir o componente" muda o componente em todas as telas; "Soltar" volta a ser elementos só naquela tela.
- Uma grade pode usar um componente como casa: cada casa ganha [item], [icone], [qtd] (vazio quando é 1),
  [posição] e [vazio]. Assim a casa do inventário é feita uma vez e aparece em todas as casas.
- "Aparece: Quando o texto não está vazio" esconde, por exemplo, a quantidade de um item que é 1.
- Caixinhas "Mudar parâmetro" (o texto de uma notificação, a cor de um botão) e "Parâmetro do componente".
  Os valores mudados no jogo vão no save.
- Um clique dentro de um componente avisa o evento com "componente" (qual uso) e "elemento" (qual parte).
- A biblioteca leva os componentes junto com as telas que os usam; trazer com outro nome também troca o
  componente usado pelas telas.
- Arrumado junto: o painel da direita de Telas às vezes deixava um campo por baixo do botão seguinte
  (textos que quebram linha); Letras agora seguem o "Alinhar".

### Mundo aberto, maior que a memória (0.27.0)

- No espaço Mundo, "Fazer este mundo aberto": o mundo vira regiões quadradas (32, 64 ou 128 m), e só as que
  estão em volta do jogador ficam carregadas (1 a 4 para cada lado; 2 = 5 × 5 regiões).
- Quando o jogador passa para outra região:
  - as regiões que ficam longe dormem no disco, com o chão e as coisas como estavam;
  - as que chegam perto acordam do disco, vêm do que você fez no editor, ou nascem das regras "Ao gerar
    o mundo";
  - o ruído usa o lugar no mundo, então regiões geradas separadas se encaixam na borda.
- O jogo não espera a geração: as regiões em volta da janela são geradas antes, noutras linhas
  (threads, até 4), primeiro as que estão na frente de quem anda.
- As coisas de uma região que chega entram aos poucos (4 ms por quadro), porque ela fica na beira, longe.
- Quem apontava para uma coisa que dormiu (o dono de um cachorro, uma lista) aponta de novo quando ela
  acorda. Enquanto dorme, a referência é uma coisa "não viva".
- Evento novo "Ao acordar", com "dormiu" (segundos), para pôr em dia o que andaria (crescer, envelhecer).
- Modelos com "Nunca dorme" (painel do modelo, em "Longe do jogador") ficam sempre carregados. Quem a
  câmera segue também nunca dorme. Coisas sem lugar (itens num baú, o Mundo) ficam sempre.
- No editor:
  - setas andam a parte do mundo que aparece (o que sai fica guardado); "Ir para" uma região;
  - "O jogo começa na região do meio daqui";
  - as regiões feitas fora da janela ficam em `mundos/<id>/r_i_j.json`;
  - "Esquecer as regiões guardadas", para quando a semente ou as regras mudam;
  - andar a janela não tem Ctrl+Z.
- Saves: o save leva as regiões que estavam dormindo (`<espaço>.regioes/` ao lado dele), e carregar volta
  tudo. Num jogo novo, as regiões que dormiram no anterior são esquecidas.
- Painel de teste (F4): região do meio, quantas carregadas, quantas acordaram, dormiram e nasceram, e o
  tempo da última troca.
- Medido nesta máquina (2 núcleos, 1 linha gerando), com o gerador de exemplo, `testes/medir_aberto.gd`:
  - gerar uma região de 64 m custa cerca de 0,55 s;
  - andando a 16 m/s, 12 regiões para o leste e de volta: 24 trocas, média de 55 ms;
  - só a primeira troca esperou uma região ficar pronta (0,56 s): o jogador saiu antes de a linha
    terminar;
  - na memória ficaram no máximo 1923 entidades; a memória foi de 46 para 60 MB.
  - Precisa medir no Ryzen 7 7735HS (lá são 4 linhas gerando).
- Mudanças junto:
  - o chão agora tem um canto em qualquer lugar do mundo, e não só no meio;
  - "Para cada casa do chão" passa só pela parte sendo gerada, numa grade presa ao mundo;
  - fórmulas e ruídos ficaram seguros para várias linhas;
  - destruir ou adormecer muitas coisas de uma vez limpa os ouvintes uma vez só.
- Limites:
  - uma regra parada num "Esperar" de uma coisa que dormiu não continua;
  - regras de gerar que usam "tamanho" recebem o tamanho da região;
  - o que elas fazem perto da borda só enxerga 2 m da região vizinha.

### Sons gravados e som abafado (0.28.0)

- No espaço Som, "Trazer arquivo (WAV, OGG, MP3)…": o arquivo é copiado para a pasta do projeto (`sons/`).
  - Em Sons ele vira um som gravado: volume, tom (num gravado muda a rapidez junto), variação a cada vez
    e repetir. Serve em tudo o que toca som: caixinhas, propriedade "som", marcas de animação, botões.
  - Em Músicas ele vira uma música gravada, que toca o arquivo inteiro.
  - Como instrumento numa música feita na grade, só WAV (as notas precisam das amostras).
  - O projeto precisa estar salvo (o arquivo vai para a pasta dele). Salvar em outra pasta leva os sons.
- No jogo, com uma parede (ou outra coisa sólida) entre quem a câmera segue e o som, ele sai abafado
  (filtro que corta o agudo) e mais baixo. Dá para desligar no espaço Som ("Som abafado atrás de paredes").
- Caixinhas novas:
  - "Tocar nota": um som como instrumento numa nota (Dó, Ré, Mi...) e oitava, para música feita pelas
    regras;
  - "Volume da pista": muda o volume de uma pista da música tocando (os tambores entram na luta);
    volume -1 devolve a pista ao normal.
- A biblioteca leva o arquivo junto com o som ou a música (dentro do pacote) e o escreve em `sons/` do
  outro projeto.
- Não deu para ouvir aqui (a máquina não tem placa de som). Os testes conferem o resto: o arquivo abre,
  a duração, as amostras do WAV, o laço, a nota certa, o volume da pista, o filtro escolhido atrás da
  parede.

### Poder rápido (0.29.0)

- Lógica › "⚡ Poder": um formulário que vira caixinhas comuns, prontas para abrir e mudar à mão.
- Tipos: área em volta, golpe na frente (cone), raio em linha, projétil, em si mesmo (melhora ou cura) e
  investida (avança e acerta na frente).
- O formulário:
  - quando pode usar: recarga, e o custo numa propriedade (mana, fúria, munição...) que precisa ter;
  - o que faz: tira (ou soma) de uma propriedade, alcance, ângulo, largura, só acerta um modelo,
    empurrão e uma mudança por um tempo (lentidão, força);
  - como aparece e soa: efeito ao usar e no acerto, sons, animação, tremer a tela;
  - quem usa: um modelo e uma tecla (ou ação dos Controles).
- O que ele monta:
  - a caixinha "Poder: <nome>" (categoria Poderes), com a entrada "quem" e as saídas "usou" e "não deu";
  - no projétil, o modelo "Projétil: <nome>" com a regra do acerto (o efeito escolhido é o projétil);
  - com modelo e tecla, a regra "<nome>: tecla Q" no modelo.
- "Em palavras" diz o que o poder vai fazer. "Atualizar" refaz do formulário (o que foi mudado à mão
  dentro da caixinha se perde); "Apagar" tira tudo o que ele fez. O formulário fica salvo no projeto.
- Nada é fixo: o dano é só "somar menos X" numa propriedade que você escolhe.

### Animação procedural nas faixas (0.30.0)

- Além de quadros-chave e onda, uma faixa pode ser:
  - **fórmula**: uma conta com t (segundos), u (0 a 1 na animação) e p (as propriedades de quem anima),
    como `sin(t * 6) * 20` ou `min(p.velocidade, 5) * 4`. Uma fórmula errada aparece em vermelho e deixa
    o canal normal;
  - **caixinha**: uma caixinha de cálculo sua com as entradas "tempo", "progresso" e "entidade". Ela pode
    ler qualquer coisa do jogo (quem está perto, a hora, o vento). "+ Caixinha de animação nova" cria uma
    para começar.
- Nos canais de três números (giro, posição, tamanho), "Quanto vai em x, y, z" diz para onde vai o número
  do resultado; uma caixinha que devolve um ponto manda os três de uma vez.
- Vale para partes e propriedades, inclusive material, cor e visível.
- A linha do tempo desenha a curva do que a conta dá. Na prévia do espaço Animação, a caixinha recebe
  "entidade" vazia (num jogo de mentira); no jogo, quem anima.

### Viajar entre mundos (0.31.0)

- Caixinha "Ir para o mundo": leva quem (e quem estiver em "levar junto") para outro mundo do projeto:
  entrar numa casa, descer na masmorra, atravessar um portal para outra dimensão.
  - Chega perto de uma entidade de lá pelo nome ("chegada": a Porta, o Portal), ou num ponto.
  - O mundo que fica é guardado como está: voltar encontra tudo igual (o baú aberto, a vila como ficou).
  - Coisas sem lugar (itens numa mochila, o Mundo com as propriedades globais) vão junto sempre.
  - Quem apontava para alguém que ficou noutro mundo aponta de novo quando os dois se encontram.
  - Um mundo aberto que fica para trás dorme inteiro no disco; voltar abre a janela onde estava.
  - Um mundo sem chão desenhado ganha o chão padrão.
- Evento "Ao chegar no mundo" (com "de" e "mundo"), em quem viajou e no Mundo. Caixinha "Mundo atual".
- O save guarda os mundos que ficaram para trás (e as regiões de cada mundo aberto).
- A troca acontece no começo do passo seguinte (as regras que estavam rodando terminam antes).

### Camadas de interface e problemas da tela (0.32.0)

- Telas › Camadas: as suas camadas (fundo, HUD, inventário, menus, diálogos, notificações, cinemática...),
  na ordem (▲ ▼), com "começa aparecendo" (● ○). "Começar com as comuns" cria sete para mudar.
  - Cada tela escolhe a camada dela; dentro da camada, "Ordem na camada" decide quem fica na frente.
  - Caixinha "Camada de interface": mostra, esconde ou deixa transparente uma camada inteira, na hora
    ou aos poucos (o HUD some na cinemática). Camada escondida não recebe clique nem segura cliques.
  - "Ver com as outras telas abertas no começo": a prévia mostra a tela junto com as outras, na ordem.
- Problemas da tela, em português, no painel da tela (clicar escolhe o elemento):
  barra ou grade sem propriedade, propriedade que nenhum modelo tem (também em {texto}), botão que abre
  uma tela que não existe, evento sem nome, componente que não existe, "aparece quando" sem propriedade,
  elemento fora da tela, caixa de conversa sem {fala}.
- Laboratório: "+1 item", "Esvaziar" e "Encher até não caber" nas listas (inventário cheio, vazio,
  receber um item).
- Recortes e efeitos dentro das telas: vieram na 0.36.0 (veja abaixo).

### Biomas (0.33.0)

- Mundo › Biomas: os seus tipos de lugar. Cada bioma tem chão, cor no mapa, clima (temperatura e
  umidade: onde ele nasce), relevo (altura, morros, largura), vegetação e coisas (quantas a cada 100 m²),
  criaturas, som de fundo e propriedades suas. "Começar com 5 biomas de exemplo" (Floresta, Campo,
  Deserto, Montanha, Neve).
- Arrastar pinta o bioma escolhido (e o chão dele). "Gerar o mundo com os biomas" cria a regra
  "Gerar biomas" no Mundo (se falta) e gera:
  - o clima muda devagar pelo mundo (dois ruídos, a cada ~160 m); cada casa fica com o bioma de clima mais
    parecido;
  - o relevo mistura o dos dois biomas mais perto (sem degrau na borda);
  - a vegetação nasce pela chance de cada uma, sorteada pelo lugar no mundo.
  - Num mundo aberto, as regiões geradas separadas se encaixam (mesma borda, mesmas árvores).
  - Medido: 64 × 64 casas em 48 ms (o gerador de exemplo, interpretado, leva ~550 ms); 240 × 240 com
    1783 coisas em 1,5 s.
- Caixinhas: "Gerar biomas" (para pôr nas suas regras de gerar, junto com rios, vilas...), "Bioma em"
  (nome, temperatura, umidade), "Valor do bioma" (uma propriedade sua), "Pintar bioma"; evento
  "Ao entrar num bioma" (bioma e antes).
- No jogo:
  - criaturas do bioma aparecem perto de quem a câmera segue (entre 18 e 35 m, onde o bioma é o mesmo),
    até "quantas", sempre, só de dia ou só de noite; somem quando ficam longe (mais de 70 m) ou fora da
    hora, sem ninguém ver (a mais de 25 m);
  - o som de fundo do bioma toca repetindo e troca devagar quando o jogador muda de bioma.
- O bioma de cada casa vai no chão (arquivo do mundo, regiões do mundo aberto, saves).
- Luz e ar por bioma: veio na 0.35.0 (veja abaixo).

### Vistas do editor de mundo (0.34.0)

- "Vista": isométrica, de cima ou mais de lado (a câmera continua girando com Q e E).
- F vai até a coisa escolhida (ou o meio do chão).
- "Mostrar o que bloqueia": por cima da vista, as coisas sólidas (vermelho; paredes e portas como linhas),
  a água (azul) e o chão muito íngreme (laranja, mais de 45 graus), em volta do meio da tela.
- Já existiam: zoom suave, girar, andar com as setas e o botão do meio, letras ou formas, a hora (luz do
  dia e da noite).
- Vista em perspectiva veio na 0.38.0: "Vista › Perspectiva" (o perto fica maior; a grade de letras
  fica presa a um ponto do mundo perto do que se olha). A prévia do clima veio na 0.37.0.

### Luz e ar (0.35.0)

- Cada bioma tem "Luz e ar": cor da luz e força (tinge tudo), névoa e a cor dela (clareia e encurta a
  vista; de noite clareia menos), e um efeito no ar (um efeito do espaço Efeitos que fica em volta da
  câmera: folhas, neve, poeira, vaga-lumes).
- No jogo, troca devagar (3 s) quando quem a câmera segue muda de bioma.
- Caixinhas (Visual): "Luz e ar" (manda na luz até voltar, em tantos segundos) e "Voltar à luz do bioma".
  O que as regras pediram vai no save.
- No editor: "Ver aqui a luz e o ar deste bioma" (o painel do bioma); some quando troca de ferramenta.
- Fora do mundo continua preto (a névoa não pinta o vazio).

### Recortes, efeitos e deslocar nas telas (0.36.0)

- "Recortado pela caixa de" (Aparência e lugar, em qualquer elemento): o elemento só aparece dentro da
  caixa de outro (lista que rola dentro de uma janela, mapa, retrato). O clique também só vale na parte
  que aparece. Recorte dentro de recorte fica com o que os dois têm. Funciona em telas e componentes.
- No painel: "Recortar o que está em cima dela" liga de uma vez os elementos que vêm depois e encostam.
- Elemento "Efeito (partículas)": um efeito do espaço Efeitos dentro da tela (mesmas camadas, letras e
  cores), com tamanho em pixels por metro; começa de novo quando acaba (se quiser) ou quando o elemento
  aparece de novo.
- Caixinha "Deslocar elemento" (Interface): tira um elemento do lugar, somando ou não, devagar em
  segundos (rolar a lista, andar o mapa). Vai no save. O recorte anda junto com o painel deslocado.
- Problemas novos: recortado por um elemento que não existe; efeito vazio.
- Como é feito: sem recortes as telas desenham direto, como antes. Com recortes, o desenho é gravado
  em partes, na ordem, e cada parte vai para uma folha com a caixa dela (a ordem de cima e de baixo
  continua a mesma).

### Climas (0.37.0)

- Um clima (chuva, neve, neblina, tempestade, os seus) é luz e ar (cor da luz, névoa, efeito no ar), um
  som de fundo e quanto dura (de tantas a tantas horas do jogo). Ficam em Mundo › Biomas › "Climas do
  projeto"; "Começar com 4 climas de exemplo" cria Chuva, Neve caindo, Neblina e Tempestade (e o efeito
  Chuva, se o projeto não tem).
- Cada bioma tem "Climas aqui" (cada um com uma chance; "limpo" = nenhum). Os lugares sem bioma usam a
  lista do Mundo.
- No jogo: quando o clima acaba, o próximo é sorteado pela lista de onde está quem a câmera segue; se ele
  vai para onde o clima de agora não acontece, troca. O tempo limpo dura de 2 a 6 horas. A luz e o ar do
  clima ficam por cima dos do bioma (a cor do clima manda se ele tem força; a névoa maior ganha) e trocam
  devagar (8 s); o som do clima toca por cima do som do bioma.
- Caixinhas: "Mudar clima" (por tantas horas; fica mesmo onde não acontece), "Clima agora" (nome e horas
  que faltam), evento "Ao mudar o clima" (clima e antes). O clima vai no save.
- Prévia: "Clima" na coluna da esquerda (com a hora e a vista) e "Ver" em cada clima.
- A biblioteca leva biomas e climas (o bioma leva os modelos, o som, o efeito e os climas dele).

### Ferramentas de itens (0.39.0)

- Não é um inventário pronto: são caixinhas (grupo Itens) para você montar o de cada jogo. Um item é uma
  tabela {nome, quantidade e o que você quiser: peso, categoria, raridade, valor, ícone} ou uma entidade;
  a lista fica numa propriedade de qualquer entidade (jogador, baú, loja, cidade, carroça).
- "Guardar item" (completa pilhas, abre casas, respeita tamanho da pilha, número de casas e peso máximo;
  diz quanto guardou e quanto sobrou), "Tirar item" (e o que saiu), "Quantos tem", "Peso da lista",
  "Passar item" (de uma entidade para outra, só o que cabe; o resto volta), "Dividir pilha",
  "Ordenar itens" (por qualquer campo; quem não tem o campo vai no fim), "Filtrar itens",
  "Tem os ingredientes?" (receita em texto, "Madeira x2, Pedra", ou linhas de banco de dados; diz o que
  falta) e "Gastar ingredientes" (sai por "gastou" ou "falta").
- Equipamentos continuam sendo propriedades suas (seis braços = seis propriedades) e "Equipar" no esqueleto.

### Interações das telas (0.40.0)

- Cada elemento tem "Interações" (Telas › elemento): ao clicar, clique duplo, clique direito, apertar e
  segurar (tantos segundos) e passar o mouse; cada uma faz o mesmo que o clique já fazia (avisar um evento,
  abrir, fechar, abrir ou fechar uma tela) com o som dela. Uma bolinha mostra quais estão ligadas.
- "Tecla de atalho": uma tecla faz o mesmo que clicar, enquanto o elemento aparece.
- "Dica": o texto que aparece perto do mouse quando ele para em cima (pode ter {propriedade}).
- Menus pelo teclado e pelo controle: com uma tela que bloqueia aberta, setas ou direcional mudam o foco
  (contorno âmbar), Enter, Espaço ou A confirmam, Backspace ou B cancelam: avisa o evento "cancelar" (com
  o nome da tela) e fecha a tela, se ela estiver marcada "Cancelar fecha esta tela".
- A rodinha do mouse sobre um painel que recorta rola o que está dentro, sem passar do começo nem do fim.
- Arrastar e soltar já existia (0.13.0): "item arrastado" e "item solto fora".
- Vários escolhidos (Shift + clique): "Alinhar" (esquerda, meio, direita, em cima, no meio, embaixo) e
  "Distribuir" (espaço igual na horizontal ou na vertical, mesmo tamanho); cada um continua com a âncora
  dele (0.40.1).

### Combos (0.41.0)

- Caixinha "Combo" (Jogador): se a sequência de teclas ou ações ("ataque, ataque, especial") acabou de ser
  feita, com no máximo tantos segundos entre uma e outra. Outras teclas no meio (andar) não atrapalham;
  "consumir" faz não valer de novo. Use depois de "Ao apertar tecla" da última da sequência.
- Poder rápido: na "Tecla", várias separadas por vírgula viram um combo (a regra escuta a última e
  confere a sequência com "Combo" e "Se").
- Esquiva, bloqueio e invulnerabilidade continuam com "Mudar por um tempo" numa propriedade sua (as suas
  regras de dano olham para ela); interromper com "Interromper".

### Conversa entre NPCs (0.42.0)

- Caixinha "Conversa entre NPCs" (Interface): duas entidades conversam sozinhas com uma conversa de
  Telas › Conversas, em balões em cima de quem fala ("npc" nas falas é a primeira, "jogador" é a segunda).
  O tempo de cada balão vem do tamanho do texto (e da "rapidez"). Onde há respostas, a segunda escolhe uma
  ao acaso entre as que passam na condição; eventos das falas e das respostas são avisados. No fim avisa
  "fim da conversa" para as duas. Várias conversas assim podem acontecer ao mesmo tempo.

### Pontos de conexão na construção modular (0.43.0)

- No Esqueleto de uma peça (espaço Animação), encaixes com nome começando por "conexão" ("conexão a",
  "conexão norte"...) são pontos de conexão. Em Mundo › Pôr uma coisa com "Encaixar", um ponto da peça
  nova gruda no ponto mais perto de uma vizinha (até 2 m do mouse), com o giro escolhido (R): muros ponta
  com ponta, canos, trilhos, cantos em L. Sem pontos de conexão continua o encaixe de antes (grade e face
  com face).
- Uma peça com esqueleto só com a raiz (só pontos de conexão ou encaixes) e nada preso é desenhada no lote,
  como peça parada (mais leve).

### Construção pelo jogador (0.44.0)

- Para modos de construção nos jogos (grupo Construção): "Prévia de construção" (a peça que o jogador vai
  pôr aparece como fantasma realçado, com um círculo verde se pode ou vermelho se não pode; modelo vazio
  tira), "Ponto na grade" (arredonda o ponto do mouse para a grade) e "Ponto de conexão" (onde a peça fica
  para grudar pelos pontos de conexão numa vizinha; diz se achou). Custos, materiais e regras de onde pode
  continuam nas suas regras ("Cabe aqui?", "Tem os ingredientes?", "Gastar ingredientes").
- Os pontos de conexão passaram para o motor (o editor e o jogo usam o mesmo cálculo).

### Líquidos (0.45.0)

- Tipos de água seus: em Mundo › Pintar o chão, com "Água" escolhida, o painel "Água e líquidos" mostra a
  água comum e os seus líquidos ("Começar com 4 líquidos de exemplo": Rio com correnteza, Pântano, Lava
  que brilha e tem a propriedade dano, Mar agitado). Cada um: nome, cor (uma cor do projeto; cada líquido
  com uma cor sua), ondas, rapidez, correnteza (para onde corre, em metros por segundo), reflexo (0 a 1),
  brilho próprio (ilumina e acende com as ondas), espuma na beira e propriedades suas.
- O líquido fica numa camada do chão (como o bioma): vai no arquivo do mundo, nos pedaços, nas regiões do
  mundo aberto e nos saves. A água pintada sem líquido continua a água comum.
- Caixinhas (Terreno): "Líquido em" (o nome; "Água" na comum), "Valor do líquido" (o dano da lava) e
  "Pintar líquido". A biblioteca leva líquidos.
- Como funciona: os shaders recebem os parâmetros pela cor da água (32 de cada), então só a água do chão
  muda; peças com o material Água usam os parâmetros da cor delas.
- Quem anda na água faz anéis que se abrem em volta (até 16 ao mesmo tempo, 2,5 s cada) (0.45.1).
- Com a luz de verdade (Forward+, Média e Alta), os líquidos também mudam as ondas, a rapidez e a
  correnteza do reflexo, e a lava brilha e ilumina em volta (0.49.1). Conferido aqui com Vulkan por software.
  Os anéis de quem anda na água também aparecem na luz de verdade (0.49.2).

### Favoritos, usados há pouco e busca (0.45.2)

- Mundo › Pôr uma coisa: "Procurar…" filtra os modelos; ☆ marca favorito (fica em cima, salvo no
  projeto); os usados há pouco vêm logo depois; o resto embaixo.

### Formas para cavernas e ilhas (0.46.0)

- Peças › Formas e mudanças: "Rocha" (bola irregular, sempre igual), "Ilha flutuante" (quase plana em
  cima, ponta de rocha embaixo) e "Túnel (arco)" (bloco com um arco aberto de um lado ao outro: túnel,
  entrada de caverna, ponte, porta de muralha). Com "Deformar" e "Irregular" ficam do jeito que quiser;
  no Mundo entram com "Pôr uma coisa" (altura para flutuar) e "Encaixar".

### "O que você quer fazer?" com as caixinhas novas (0.46.1)

- As caixinhas novas entraram nos grupos por intenção: "Itens e inventários", "Biomas, líquidos e clima"
  e "Mundos" (grupos novos), e as outras nos grupos delas (Combo em Combate, Prévia de construção em
  Construir, Conversa entre NPCs em Telas e conversas...). Palavras do dia a dia levam a elas (item,
  mochila, baú, loja, receita, chuva, neblina, lava, rio, masmorra, portal, rolar, fantasma...).

### Números que sobem e telas no mundo que seguem a câmera (0.47.0)

- Caixinha "Número que sobe" (Interface): um texto curto que sobe e some em cima de uma entidade (quem
  roda a regra, se nada ligado) ou de um ponto: dano, cura, ouro ganho, "Crítico!". Cor, tamanho e
  segundos. Cresce um pouco no começo e some no fim.
- Telas no mundo: "Some aos poucos perto da distância máxima" (ligado) e "Fica menor quando a câmera se
  afasta" (para placas e nomes presos no mundo).
- Uma interação só com som (Faz: Nada, Som: tic) toca o som: passar o mouse num botão faz barulho (0.47.1).

### Qualidade personalizada (0.48.0)

- Letras e zoom… › Mais › Qualidade: além de Simples, Média e Alta, "Personalizada": ligar e desligar as
  sombras do sol e da lua, sombras suaves, sombras das fogueiras e luzes, oclusão nos cantos, reflexos de
  verdade e brilho em volta das luzes, e a "Resolução da luz" (o passo de luz feito menor que a tela, de
  35% a 100%: mais leve; as letras continuam do tamanho certo).
- Vale com Vulkan (no modo de compatibilidade a luz é sempre a Simples). Precisa ser medido no Ryzen 7
  7735HS / Radeon 680M para achar a melhor combinação.
- Conferido aqui no Forward+ (Vulkan por software): com a luz em metade da resolução e sem sombras a cena
  fica quase igual à Alta (cena de teste "qualidade").

### Desafio "Uma cesta de ovos" (0.48.1)

- Primeiros passos ganhou um desafio de itens: a galinha guarda ovos numa cesta (propriedade), com
  "Guardar item" (pilha 2, casas 3), roda no laboratório e mostra a cesta numa grade de uma tela.

### Mais materiais e mais cores (0.49.0)

- Antes cabiam só 27 materiais (17 prontos + 10 seus) e 31 cores (28 prontas + 3 suas). Agora: até 59
  materiais (42 novos além dos prontos) e 64 cores (36 novas). "+ Material" e "+ Cor" no espaço Materiais.
- Como: a tela de dados (o passo que escreve material, tinta e luz de cada ponto) passou a ser de 16 bits
  e sem conversão de cor, então os números chegam exatos e cabem mais deles: R = 64 + material × 3 + 1,
  B = tinta × 4 + fogo. As listas dos shaders foram de 32 para 64. Os lugares especiais mudaram de 28, 29
  e 30 para 60 (partícula de efeito), 61 (terra) e 62 (grama); nas Peças, 61 (plano), 62 (chão) e
  63 (cursor). Nada salvo usava esses números, então os projetos antigos abrem iguais.
- Conferido aqui nos dois modos: compatibilidade (OpenGL) e Forward+ (Vulkan por software, com a luz de
  verdade): o material 45 e a cor 50 aparecem certos numa peça e numa parede do mundo, e a clareira fica
  igual à de antes da mudança.

### Andar em cima e dentro: pontes, cavernas, ilhas, andares, porões (0.50.0)

Pedido do documento "Cow Studio 1.0": cavernas, túneis, ilhas flutuantes, pontes, vários andares,
subsolos, interiores, peças de formato livre, com colisão, luz, caminho e tudo ligado.

- **Colisão pela forma.** No modelo, "Colisão" tem três escolhas: nenhuma, simples (um cilindro) ou
  **pela forma** (propriedade `forma_solida`). Pela forma, os cubinhos da peça viram colunas cheias:
  quem anda sobe em cima (um degrau de até 45 cm por vez, rampas e escadas de cubinhos de até 45 graus),
  passa por baixo dos vãos, entra nos buracos e bate nas paredes. Pisos e escadas da construção também
  são para andar em cima (antes o piso não segurava ninguém e a escada não subia).
- **Física.** Quem tem gravidade cai da beirada da ponte e para em cima do que estiver embaixo; pulando
  dentro da caverna bate a cabeça no teto. A altura do mundo é mantida quando o chão do terreno muda
  embaixo: dá para cavar um buraco (Esculpir) e cobrir com um piso no nível do chão (porão).
- **Caminho.** "Ir até (contornando)" acha caminho de um andar para outro: cada casa da grade pode ter
  mais de uma altura (o chão e o piso de cima), e se anda subindo um degrau por vez ou descendo até 3 m.
- **Visão.** A parede da caverna tapa a vista das mentes (IA); pela boca dá para ver dentro.
- **Luz.** Peças grandes (mais de 1,5 m de altura e 2,5 m de largura) guardam em cada face quanto do céu
  ela vê (caverna por dentro, debaixo da ponte, tronco debaixo da copa): no modo simples tira o sol e boa
  parte do céu; com luz de verdade, tira a luz ambiente (as sombras já são de verdade).
- **Ver por dentro.** Quando quem o jogador controla está debaixo de um teto de peça, o que está acima
  da cintura dele some num círculo de 7 m (as peças com forma sólida e o chão; árvores e o resto, não).
  Com luz de verdade, o que some continua fazendo sombra, então a caverna fica escura por dentro.
  No editor, "ver um andar por vez" corta também as peças com forma sólida no teto do andar.
- **Editor e mouse.** "Pôr uma coisa" (carimbar) põe em cima da ponte, do piso, da ilha ou no chão da
  caverna onde o mouse toca. No jogo, o ponto do mouse também é o alto da coisa em que ele toca.
- **Caixinhas novas.** "Onde pisa" (a altura em que se fica de pé num ponto, e se é em cima de algo) e
  "Tem teto em cima?" (para chuva que não molha, escuro de caverna, eco).
- Limite que fica: o chão do terreno continua um mapa de alturas, então não dá para cavar um túnel por
  dentro de um morro do terreno. Caverna e túnel são peças (ocas) postas no chão, ou um buraco cavado e
  coberto; masmorras grandes ficam melhor num mundo à parte (viagem entre mundos).
- Conferido nos dois modos (compatibilidade e Forward+): ponte, caverna cortada com o herói dentro e
  escura em volta, ilha no alto e plataforma com escada. Testes: escada e piso do andar de cima, ponte
  (em cima, embaixo, cair da ponta, cair do alto em cima dela), caverna (parede, teto, pulo, boca, visão),
  escada de cubinhos de 45 graus, porão coberto, caminho de um andar ao outro, as duas caixinhas.

### Estabilidade: desfazer em todo lugar, formato congelado, gravar sem estragar (0.50.1)

- **Desfazer e refazer** (Ctrl + Z, Ctrl + Y ou Ctrl + Shift + Z) agora também em Materiais, Efeitos,
  Som, IA, Conversas, Cenas e Missões (antes só Peças, Animação, Mundo, Lógica e Telas tinham). Cada
  espaço guarda até 60 passos; mexer seguido num controle (arrastar) vira um passo só. Em Telas, o
  desfazer das telas vale só no modo Telas (antes ele desfazia a tela mesmo estando em Cenas).
- **Formato do projeto congelado em 1** (`CowProjeto.FORMATO`). O que o arquivo tiver e este Studio não
  conhecer volta igual ao salvar (um Studio mais velho não apaga o que um mais novo escreveu). Projeto de
  formato mais novo não abre, com aviso (salvar nele perderia coisas). Há um lugar para migrações
  (`_MIGRACOES`): um formato antigo passa por elas ao abrir.
- **Gravar sem estragar.** Projeto, modelos, regras, mundos, regiões, peças e saves do jogo são escritos
  ao lado (.tmp), conferidos e só então trocam o arquivo de antes. Se faltar luz no meio, fica o de antes.
- **Fechou mal?** Se da última vez o Studio não fechou pela janela (travou, faltou luz), ele avisa ao
  abrir: o projeto se salva sozinho a cada 20 s e "Cópias" guarda uma cópia a cada 5 minutos.
- O que já existia e continua: salvar sozinho (20 s), cópias (5 min, as últimas guardadas), limite de
  passos por regra (uma regra em laço infinito para com aviso em vez de travar), conferência do formato
  dos saves do jogo.

### Manual integrado e demonstrações (0.51.0)

Pedido do documento "Cow Studio 1.0": manual completo, em português, dentro do Studio, sem internet.

- **? Ajuda** (em cima; junta o Manual e os Primeiros passos) e **F1** (abre a página do espaço aberto).
  O Manual fica do lado direito enquanto se trabalha.
- **Páginas por objetivo**: primeiro mundo, personagem, casa, cavernas e pontes, NPC inteligente,
  diálogos, habilidade ou poder, combate, árvore de habilidades, teclas e ações, inventário, crafting,
  missões, efeitos visuais, sons e música, salvar e exportar, gerar mundos, cenas, interface. Mais
  "Comece aqui" (como funciona, do zero ao jogo exportado, atalhos, regras com caixinhas), uma página
  por espaço (Peças, Materiais, Efeitos, Animação, Som, Mundo, Lógica, IA, Telas, Testar, o projeto),
  propriedades especiais, arquivos e formato, e o que ele não faz. As páginas ficam em `manual/*.md`.
- **Referência das caixinhas feita do motor**: cada grupo e cada caixinha (o que recebe, o que devolve,
  por onde segue, exemplo), lidos de `CowOps` na hora: o Manual não fica desatualizado.
  "▸ Pôr no quadro aberto da Lógica" põe a caixinha na regra aberta.
- **Busca** por palavras e intenções ("quero pular", "vida em cima da cabeça", "chuva"): páginas e
  caixinhas, usando as mesmas intenções da busca de caixinhas.
- **Simples e avançado**: as seções "Avançado" só aparecem com "Mostrar o avançado".
- **Botões que abrem a ferramenta** citada (▸ Abrir Mundo...), links entre páginas, e ilustrações.
- **Demonstrações editáveis** (projetos à parte em `projetos/demonstracoes/`, feitos do exemplo): Caverna,
  ponte e andares (com um explorador que sobe a escada sozinho); Combate e barra de vida (bonecos de
  treino, o golpe na tecla F feito pelo Poder rápido, a vida em cima de cada um); Conversa que dá
  missão (a Ana pede 3 de madeira; as respostas mudam com a missão; a missão no canto da tela).
- Testes: nenhum link quebrado (páginas, caixinhas, espaços, demonstrações, imagens), todo espaço com a
  sua página, toda página vira texto, a busca acha o que deve, as propriedades especiais citadas existem
  no motor, e cada demonstração abre e funciona (o golpe acerta, o explorador sobe, a conversa começa).
- Escolhas feitas por Claude: um botão "? Ajuda" no lugar de "? Primeiros passos" (a barra de cima não
  cabia mais um botão em 1600 px; os Primeiros passos estão no começo do Manual); o nome do projeto na
  barra encolhe com "…" quando é comprido.

### Teste de independência e exportar sem nada de fora (0.52.0)

Pedido do documento "Cow Studio 1.0": abrir o Studio, começar um projeto vazio, sem internet e sem IA,
criar, testar, corrigir, salvar e exportar um jogo funcional; o que precisar de código, ferramenta de
fora ou IA é lacuna.

- **O roteiro** (`COW_ESTUDIO_TESTE=independencia`), só pelo que os botões fazem: Novo › Peças (Novo,
  formas, nome, Salvar) › Lógica (+ Modelo, aparência, + Propriedade, + Regra, pôr caixinhas, fios) ›
  Mundo (Pôr uma coisa) › Telas (+ Tela nova, Barra ligada à vida) › Som (+ Som novo) › Efeitos (+ Efeito
  novo) › ▶ Testar (a tecla D de verdade: o personagem andou 2,3 m, sem avisos) › Salvar e reabrir do
  disco (tudo voltou) › Exportar › rodar a pasta exportada copiada para outro lugar (abriu, com o
  personagem e a barra de vida).
- **Lacuna achada e fechada**: o jogo exportado dependia ou dos modelos de exportação do Godot (baixados
  de fora) ou do Godot e do Cow Engine instalados naquele computador (o `jogar.sh` apontava para eles).
  Agora **Exportar** faz uma pasta que roda sozinha em outro computador do mesmo sistema: o jogo, uma
  cópia do motor (só o que o jogo usa: sem testes, documentos, projetos e .git), o programa do Godot ao
  lado e `jogar.sh` / `jogar.bat` com caminhos relativos. Os modelos de exportação viraram opcionais
  (só para um arquivo único ou outro sistema).
- **Lacuna pequena**: um projeto novo começava à meia-noite (o primeiro teste ficava escuro). Agora
  começa às 8 h (dá para mudar no calendário).
- O que não precisou de nada de fora: peças, materiais, efeitos, animação, som (síntese), música,
  mundo, construção, lógica, IA, telas, conversas, cenas, missões, testar, salvar, cópias, exportar.
- Limites que ficam: o som não pôde ser ouvido aqui (os números são conferidos nos testes); um jogo para
  Windows precisa ser exportado de um Studio rodando no Windows (ou com os modelos de exportação).

### Versão 1.0.0 — consolidação e independência criativa

Fecha o documento "Cow Studio 1.0" (dez/2026): liberdade 3D (0.50.0), estabilidade (0.50.1), Manual
e demonstrações (0.51.0), teste de independência e exportar que roda sozinho (0.52.0), e a revisão de
todas as diretrizes em `docs/REVISAO_1.0.md` (completo, parcial e falta; usável de verdade × só
conferido por números; limitações de propósito × as que mexem na independência).

- Junto: refazer (Ctrl + Y ou Ctrl + Shift + Z) também em Telas e Animação, que só desfaziam.
- O formato do projeto fica congelado no 1 (veja 0.50.1).
- O que precisa dele, no notebook: desempenho (F4), sombras e luz na qualidade Alta, ouvir o som,
  o controle de videogame, e montar um jogo pequeno de verdade para achar o que ainda falta.

### Instalar no Linux e botão Atualizar (1.0.1)

- `instalar_linux.sh` (um comando no Terminal): baixa o Godot 4.7.2 e o Cow Studio para
  `~/.local/share/cow-studio`, sem senha, e cria o comando `cow-studio`, o atalho no menu e na área de
  trabalho (ícone novo em `arte/icone.svg`). Rodar de novo reinstala; os projetos ficam em Documentos.
- Botão **Atualizar** (em cima): só usa a internet quando apertado. Procura a versão no GitHub, mostra
  o que mudou (os títulos deste PLANO de versões mais novas, a mais nova primeiro), salva o projeto,
  baixa, troca os arquivos do Studio (as pastas do Studio ficam iguais às da versão nova; `.godot` não é
  tocado; os projetos em Documentos não mudam), refaz o cache do Godot e abre o Studio de novo. A versão
  de antes fica guardada: "Voltar para a ..." desfaz. Numa pasta com git, usa `git pull`.
- Download estragado ou pasta sem permissão de escrita: nada é trocado, com aviso.
- Conferido aqui: o instalador numa pasta de usuário de teste (baixou o Godot e o Studio do GitHub e o
  Studio abriu pelo atalho), e o Atualizar de verdade numa cópia com versão velha (achou a 1.0.0,
  trocou, tirou um arquivo que não existe mais, guardou a anterior). Testes do comparar versões, do que
  mudou, de trocar por um zip, de voltar e de download estragado.

### As seis que faltavam (1.1.0)

As seis ferramentas que a revisão da 1.0 deixou de fora, pedidas por ele:
- **Partículas que batem no chão**: cada camada escolhe "No chão" (passa, para, quica, some) e "Ao bater,
  solta" outra camada (respingo, faísca, sangue). O chão é o terreno ou o alto de uma peça sólida. A
  Chuva pronta já respinga.
- **Distorção da tela**: onda de choque, calor, redemoinho, lente e tremor, no shader do mundo (até 8 ao
  mesmo tempo); num efeito ("Distorce a tela") ou pela caixinha "Distorcer a tela". A Explosão pronta já
  vem com onda de choque.
- **Caixas que giram e se empilham**: peças com forma sólida e massa caem umas sobre as outras, a pilha
  desmorona quando tiram a de baixo, um corpo empurra e quica no outro, `rola` faz o barril tombar
  rolando, `giro_vel` e a caixinha "Fazer girar" giram.
- **Mapa que se desenha sozinho**: elemento Mapa nas telas (metros, gira com a câmera, só o explorado
  com o que foi visto no save, marcas de modelos com letras).
- **Tabelas com colunas**: elemento Tabela (lista, modelo ou banco de dados; ordenar pelo título, rolar,
  clicar na linha).
- **Som com altura**: cai pela metade a cada 12 m de diferença de altura e cada piso no meio abafa mais.
- Conferido aqui: testes de cada um (partículas que param, quicam e somem e o respingo; pilha que
  desmorona; empurrar; rolar; girar; linhas da tabela das três fontes; som no andar de cima, de baixo e
  no céu) e fotos no modo leve e no Forward+ (mapa explorado, tabela, pilha, chuva, lente).

### Interface reorganizada (1.2.0)

Pedido dele ("Cow Studio — Reorganização completa da interface e experiência de uso"), com um exemplo
de tela. Nada foi tirado: o que estava nas listas da esquerda de cada estúdio foi para o explorador, o
inspetor ou a área de trabalho.
- **Cinco regiões em todos os estúdios** (`CowArea`): explorador, área de trabalho, inspetor e o painel
  de baixo (começa recolhido). Arrastar a borda muda o tamanho; esconder e mostrar pelo cabeçalho ou
  Ctrl + B / I / J; o Studio lembra por estúdio (`CowPreferencias`, em `interface.json`). Em telas
  pequenas os painéis dos lados encolhem para o trabalho caber (conferido em 1366 × 768).
- **Barra da esquerda** com ícones: Mundo, Arte (Peças, Materiais, Efeitos e Animação em abas), Lógica,
  IA, Telas, Som; Ajuda e Ajustes embaixo. **Cabeçalho**: menu do projeto (novo, abrir, salvar, cópias,
  biblioteca, exportar, atualizar, ajustes), o caminho (estúdio › o que está aberto), a pesquisa,
  desfazer, refazer, salvar, Testar e os botões dos painéis.
- **Explorador do projeto** (`CowExplorador` + `CowRecursos`): categorias com contagem e ícone, o que é do
  estúdio primeiro e o resto em "Outros recursos do projeto"; pastas, pesquisa, renomear (clique duplo),
  duplicar, favoritar, mover (menu ou arrastando), apagar, criar (+ de cada categoria e "+ Novo
  recurso"). A arrumação fica no projeto (`organizacao`).
- **Inspetor**: título com ×; as partes viram seções que abrem e fecham (as avançadas fechadas, lembradas
  por estúdio); explicações compactas (uma linha; clique abre).
- **Lógica**: as caixinhas como cartões com o papel em cima (QUANDO azul, SE âmbar, FAZER verde, REPETIR
  roxo, DADOS verde-água) e a legenda no canto; abas das regras abertas; ao abrir, enquadra; Enquadrar
  (F), Centralizar, zoom − 100% +; Organizar; procurar na regra; os fios da caixinha escolhida acendem;
  "Próximo passo" no inspetor (um clique põe e liga); grupos com nome que recolhem (Ctrl + G) e
  comentários (guardados na regra); "Em palavras" ao lado, grande ou fechado; minimapa opcional.
  O laboratório fica embaixo, recolhido, com Rodar/⏭/↺ na barrinha (abre sozinho ao rodar) e as abas
  Entidades, Registro, Problemas, Passo a passo e Testes.
- **Pesquisa por intenção** no cabeçalho (`CowIntencoes`): pedidos prontos ("criar um ataque", "fazer um
  NPC andar", "colocar uma condição", "criar uma porta", "mostrar uma barra de vida"…), coisas do
  projeto, caixinhas e páginas do Manual.
- **Ajustes**: escala da interface, tamanho do texto, explicações, atalhos configuráveis, voltar os
  painéis ao padrão.
- **Tema**: menos bordas (regiões separadas pelo tom), botões calmos e um destaque só (verde) para o que
  está escolhido; ações principais cheias; ícones de traço em `arte/icones`.
- Cada estúdio: Mundo com as ferramentas numa coluna ao lado da vista; Peças nas mesmas regiões (com o
  tema do Studio); Animação com a peça no alto; Som com as opções do jogo no inspetor; Telas com as
  camadas no inspetor.
- Manual: página nova "A tela do Studio" e as que falavam da barra de cima e das listas da esquerda.

### Letras por material e folha nova (1.3.0)

Pedido dele ("Cow Studio — Projeto de evolução visual e renderização ASCII 3D de alta fidelidade", que
chegou cortado no item 23). Feito em etapas, como o próprio pedido manda: primeiro a auditoria
(`docs/RENDER_AUDITORIA.md`, com medidas, referências e o plano em 9 etapas), depois a etapa 2.
- **Folha de letras nova**: 128 letras (as 64 de sempre + 64 Unicode) em campo de distância, nítidas em
  qualquer tamanho, que giram e engrossam sem serrilhar.
- **Cada material com o seu jeito**: ASCII, Unicode, híbrido ou gráfico; densidade, tamanho, largura,
  giro, direção, deslocamento, variação, espessura, fundo, saturação, contraste, luminosidade, destaque,
  silhueta e semente. A grade de cada material é dele, e a letra segue a silhueta da coisa.
- **A cena lê melhor**: o chão mais calmo (menos letras, a grama balança sem trocar de letra), silhuetas
  onde há degrau, o chão escurece em volta do que está em pé, contorno escuro em volta das letras.
- **Estúdio de Materiais** em seções (Representação, Caracteres, Distribuição, Aparência, Iluminação,
  Avançado), comparar com o de antes, voltar ao padrão, e os chãos de terra e de grama editáveis.
- Caixinha nova **Mudar o jeito de um material** (durante o jogo; volta quando o jogo para).
- Mundo › Letras e zoom › Mais: **Chão em volta** e **Contorno da letra**.

### Materiais avançados e o sol de verdade (1.4.0)

Etapa 3 do plano de `docs/RENDER_AUDITORIA.md`.
- **Segunda cor** por material: em manchas presas ao mundo (musgo, ferrugem), sorteada, só na luz ou só
  na sombra. Vale também nos chãos (manchas de grama seca).
- **Movimento** por material: ondulação (folhas, pano), cintilar (cristal, brasa), agitação (a letra troca
  por vizinhas da rampa: fogo, energia) e correnteza (as letras escorrem: lava, energia, esteira).
- **Biblioteca de jeitos**: 16 jeitos prontos (Folhagem viva, Pedra com musgo, Blocos, Metal polido,
  Ferrugem, Brasa, Energia mágica, Lava, Cristal, Desenho a traço, Fantasma, Híbrido, Gráfico…), os seus
  guardados em `biblioteca/jeitos.json`, exportar o material como pacote e importar pela biblioteca.
- **Mudar aos poucos**: "Mudar o jeito de um material" ganhou "segundos" (estações, a pedra que
  esquenta); caixinha nova "Voltar o jeito do material".
- **O sol não chegava no passo de luz**: a luz direcional estava numa camada que a câmera da luz não
  via, então tudo era só luz ambiente (plano, sem sombra do sol). Agora o sol desenha a forma e as
  sombras; ambiente e sol foram recalibrados, e a letra passou a seguir a luz que chega (dividida pela
  claridade da tinta): coisa clara e coisa escura usam a rampa inteira.
- Letras cheias (blocos) não estouram de claro; contorno pela luz medido em proporção; a prévia dos
  Materiais tem luz de estúdio (de lado, girando junto com a câmera).

### Vegetação e vento (1.5.0)

Etapa 4.
- **Gerador de árvores** (Peças › Formas e mudanças › Árvore; `scripts/arvore.gd`): redonda, pinheiro
  em andares, alta e fina, chorão (cortinas), arbusto, palmeira e seca; tronco que afina e entorta,
  raízes, galhos, copa em bolhas com o contorno quebrado e duas cores em manchas; semente e "Outra".
- **Capim**: rajadas de vento que atravessam o campo, quem passa amassa (o traço deita, encolhe e
  escurece), flores no meio do capim (na segunda cor do chão).
- **Vento** no ar: bioma e clima têm vento (a tempestade venta forte); caixinhas novas "Vento" e
  "Vento do lugar". O vento balança o capim, as folhas e os panos (ondulação).
- **Pincel de coisas**: em grupos (bosques e clareiras) e perto/longe da água.

### Chão por regras e passagens naturais (1.6.0)

Etapa 5.
- **Pintar por regras** (Mundo › Pintar o chão; `motor/mascaras.gd`): cada regra pinta um chão onde a
  altura, a inclinação, a distância até a água, as manchas (ruído preso ao mundo), o bioma e "só sobre"
  batem, com a borda sorteada. Conjuntos prontos (Natural, Seco, Encostas de pedra). Fica no mundo
  (`chao_regras`); "Aplicar no mundo todo" desfaz com Ctrl + Z; caixinha nova "Pintar o chão pelas
  regras" para a geração.
- **Passagem entre chãos** no desenho: a beira entre terra e grama (e entre duas tintas) vira um recorte
  natural, não a linha dos triângulos do chão (Letras e zoom › Mais › Passagem entre chãos).
- As manchas por material da etapa 3 valem nos chãos (grama seca, terra úmida).

### Água e fenômenos (1.7.0)

Etapa 6.
- **Fundo da água**: o chão guarda nos vértices a distância até a beira; a água fica clara e esverdeada
  no raso e escura no meio (Líquido › "Fundo", 0 a 1; o mar 0,9, o pântano 0,2).
- **Chuva que molha**: o clima tem "Molhado" (a chuva 0,7, a tempestade 1): o chão escurece e a água
  ganha os anéis das gotas. Passa aos poucos, como a luz e o vento.
- **Efeitos prontos novos**: Cachoeira (água caindo, espuma e névoa embaixo), Neve, Névoa rasteira,
  Folhas ao vento, Vagalumes e Poeira. Jeito pronto "Água caindo" para a parede da cachoeira.

### Luz e cor da cena (1.8.0)

Etapa 7.
- **Cor da cena** (como num filme): exposição, temperatura, saturação, contraste, vinheta e névoa baixa
  (perto do chão). Cada bioma e cada clima têm a sua (a tempestade esfria, desbota e fecha os cantos;
  a neblina tem névoa baixa); caixinhas novas "Cor da cena" e "Cor da cena do lugar"; tudo muda aos
  poucos, junto com a luz e o vento.
- **Cor da hora**: quente no nascer e no pôr do sol, fria de noite; o sol baixo é alaranjado.
- **Luz de preenchimento**: uma luz fraca e azulada do lado oposto ao sol (o lado na sombra não some).
- **Sombras coloridas**: o escuro puxa para uma cor (azul por padrão).
- Mundo › Letras e zoom › "Luz e cor da cena": exposição, saturação, contraste, vinheta, cor da hora,
  preenchimento, sombras coloridas e a cor delas, para o mundo todo.

### Personagens e câmera (1.9.0)

Etapa 8.
- **Grade presa a quem anda**: as coisas que andaram há pouco (até 16, as do meio da tela) usam uma
  grade que vai junto com elas; a letra não troca quando a coisa só anda (o resto continua na grade do
  mundo). É por círculo na tela, em volta de cada coisa.
- **Densidade e destaque por coisa**: propriedades novas `letras_densidade` (letras menores só nela) e
  `destaque` (mais forte; o lado na sombra não some). No jogo, quem a câmera segue ganha o "Destaque do
  jogador" (Letras e zoom, 1,2).
- **Câmera separada da grade**: "Letras do mesmo tamanho na tela" (o zoom muda quanto do mundo cabe em
  cada letra, não o tamanho dela) e "Tamanho na tela".
- **Troca de grade mais suave**: as duas grades se misturam numa faixa mais larga do zoom.

### Hierarquia, estilos e laboratório (2.0.0)

Etapa 9, a última do plano de evolução visual (`docs/RENDER_AUDITORIA.md`, seção 8).
- **Classes visuais**: propriedade `classe_visual` (personagem, interativo, cenário, fundo), cada uma com a
  sua densidade de letras e o seu destaque.
- **Estilos prontos da cena** (Letras e zoom › Estilo da cena): ASCII clássico, Cinematográfico, Unicode,
  Híbrido, Sombrio, Minimalista, Gráfico. Mudam as opções de letras, luz e cor e, em alguns, o jeito dos
  materiais prontos (os seus não mudam).
- **Laboratório de qualidade visual** (Materiais › Laboratório): todos os materiais, árvores do gerador,
  um lago, capim com caminho, fogo e um personagem, com o tempo por quadro, as chamadas e os triângulos.
- **Qualidades** Baixa (luz simples), Média (luz de verdade, passo de luz em 3/4), Alta e Personalizada;
  **Escolher para esta máquina** mede e fica com a melhor que segura 60 quadros por segundo.

### O que faltava do documento de evolução visual (2.1.0)

Depois que o documento chegou inteiro (itens 23 a 25), a tabela item a item em `docs/RENDER_AUDITORIA.md`
(seção 9) e o que faltava:
- **Laboratório completo**: casa com janela acesa, pedras, lago com cachoeira, luzes, névoa e folhas, o
  personagem andando, a câmera girando; comparar como está, ASCII simples, híbrido, gráfico e formas;
  vídeo, memória e objetos na medida.
- **Jeitos de material**: Grama natural, Folhagem densa, Folhagem estilizada, Tronco de árvore, Madeira,
  Pedra, Rocha úmida, Couro, Água cristalina, Água escura, Névoa (31 ao todo). **Influência da luz** por
  material (chapado × volume) e chão **em grupos** (tufos e clareiras).
- **Estilos** com os nomes do documento e as atmosferas (fantástico, medieval, futurista,
  pós-apocalíptico, sobrenatural): 13; cada estilo começa do padrão; **guardar os seus estilos**.
  Temperatura e brilho (bloom) da cena nas opções.
- **Câmera do jogo** (inclinação, perspectiva, campo de visão) nas opções e na caixinha "Ângulo da
  câmera"; caixinha "Grade das letras"; **resolução dinâmica** do passo de luz.
- Árvores com **frutos e flores**, **cogumelo** e **junco**; chãos **lama, cinzas, musgo e chão mágico**;
  efeitos **raio, portal, campo de força, sangue, areia soprada, tornado** e o emissor "casca de bola";
  classes visuais vegetação, decorativo e efeito; prévia do material no chão ou numa peça do projeto.
- Partículas mostram o que está atrás delas (antes eram quadradinhos escuros por cima da cena).

### Câmeras e interiores (2.2.0)

Documento "Sistema universal de câmeras e visualização de interiores". **O que já existia** (diagnóstico,
antes de mexer): a câmera do jogo era um dicionário com quem seguir, zoom, giro e tremor; caixinhas
"Câmera seguir", "Zoom da câmera", "Girar a câmera", "Tremer a câmera" e "Ângulo da câmera"; a linha do
tempo de câmera das cenas; regiões no mapa (entrar, sair, valor), só em 2D; outros mundos com o estado
guardado ("Ir para o mundo"); construção com paredes, pisos, telhados, aberturas, escadas e andares; o
telhado e os andares de cima sumiam de uma vez quando o jogador entrava (mantendo a sombra); o corte
redondo para cavernas e volumes; o elemento Mapa nas telas. Faltava: câmera como configuração única,
transições com curva, pilha de câmeras, terceira e primeira pessoa de verdade, limites, mouse, colisão
da câmera, o que tapa a vista, mostrar e esconder qualquer coisa, regiões com altura, outra câmera na
tela, editor de câmeras e exemplos.

Item a item:

| Item | Como ficou |
| --- | --- |
| 1. Estilos de câmera | `motor/camera.gd` (CowCamera): uma configuração só; 9 prontas (isométrica, de cima, terceira pessoa, primeira pessoa, lateral, estratégica, cinematográfica, fixa, livre) e as suas, ortográfica ou perspectiva. |
| 2. Propriedades | posição (fixa/ponto), giro, inclinação, altura do olhar, distância, zoom, campo de visão, projeção, suavidade, velocidade do giro, limites, deslocamento lado/frente, sensibilidade, quem segue; todas mudam no jogo por caixinha. |
| 3. Controle pela lógica | caixinhas Usar câmera, Voltar à câmera anterior, Mudar a câmera, Câmera: valor, Câmera olhar para, Câmera voltar a seguir, Limites da câmera (mais as que já existiam). Botão direito gira, roda dá zoom, quando a câmera deixa. |
| 4. Transições | duração, 5 curvas, posição, giro (pelo caminho mais curto), zoom, campo de visão e distância andam juntos; prioridade; voltar à anterior; uma nova transição começa de onde a outra estava. |
| 5. Interiores no mundo | as peças de construção de sempre (paredes, portas, janelas, pisos, telhados, escadas, andares) e as peças com volume. |
| 6. Esconder com inteligência | telhado e andares de cima somem e voltam aos poucos; parede no meio fica transparente (pontilhado) ou contorno; "Mostrar ou esconder" para qualquer coisa (escondido, transparente, contorno, aos poucos). Só a aparência; a sombra fica. |
| 7. Regiões 3D | altura de/até nas regiões; Enquanto estiver na região (com há quanto tempo); Quantos na região (e de que modelo); Centro da região. |
| 8. Interiores à parte | "Ir para o mundo" (já existia): mundo guardado, chegada, levar junto. |
| 9. Colisão da câmera | opcional: "aproximar" (o chão no meio aproxima a terceira pessoa). Paredes: o que tapa a vista fica transparente ou contorno. |
| 10. Várias câmeras | guardadas no projeto (Mundo › Câmeras, e no explorador); elemento "Visão de câmera" nas telas com quadros por segundo, raio e resolução. |
| 11. Todos os modos | letras, híbrido, gráfico e formas; céu atrás do mundo com a câmera baixa; a grade das letras presa à tela de perto. |
| 12. Editor | Mundo › Câmeras: criar das prontas, deslizantes com o número, ver por ela, testar a troca, câmera do começo, limites e ponto desenhados no mapa. |
| 13. Exemplos | demonstração "Câmeras e interiores" (um projeto à parte em Documentos/Cow Studio/projetos/demonstracoes): teclas 1 a 8, casa com região de altura, arena, mirante, guarda, câmera da porta, fantasma. |
| 14. Reaproveitar | a câmera nova roda sobre o que existia (seguir, zoom, giro, tremor, cenas); "Ângulo da câmera" agora muda a câmera universal. |
| 15. Pilares | tudo por caixinhas e ferramentas; nada de câmera pronta só para um tipo de jogo. |

Limites que ficaram: a colisão da câmera é com o chão (as paredes ficam transparentes em vez de empurrar
a câmera); a primeira pessoa gira com o botão direito (o mouse não fica preso na janela); cada visão de
câmera nas telas é uma vista a mais (pesa como uma).

### Funcionalidades que faltavam e inteligência das entidades (2.3.0)

Dois documentos: "Consolidação das funcionalidades incompletas" e "Inteligência universal de
entidades" (o item 1 do primeiro, comportamentos visuais, foi feito junto com o segundo).

**O que já existia** (diagnóstico, antes de mexer): câmera universal com pilha e transições (2.2.0);
"Visão de câmera" nas telas; regiões; física de empurrões, giro e empilhar; "Ir até (contornando)";
estados ("Mudar estado", "Ao entrar no estado"); as mentes do espaço IA com necessidades, traços,
emoções, percepção (ver, ouvir, paredes), memória simples, relações, grupos, bando, aprender e
decisão só por pontuação; "Longe do jogador" (pensar mais devagar longe); o painel F4. Faltava o
resto da lista abaixo.

Consolidação, item a item:

| Item | Como ficou |
| --- | --- |
| 1. Comportamentos visuais | Ver a tabela da inteligência (árvore, estados, transições, prioridades, seletores, sequências, condições, ações, interrupções, tempos, sub-comportamentos, ver ao vivo o que roda e por quê). |
| 2. Criação de personagem | Telas: elementos Seletor (setas, lista, cores; muda propriedade, aparência, cor só na entidade, equipamento num encaixe, material, poder ou avisa evento), Atributo com pontos e Campo de texto; câmera pronta Retrato, retrato que gira, "Só estes modelos"; caixinha "Trocar cor"; botão "Tela pronta: criação de personagem"; demonstração "Criação de personagem" (humano, anão, gigante, chapéus, cores). Nada obrigatório. |
| 3. Fontes | Telas › Letras e fontes: TTF/OTF copiadas para o projeto, estilos (espaçamento, contorno, sombra, reservas), uma fonte por uso (interface, HUD, inventários, diálogos, títulos, mundo), por tela e por elemento; fonte das letras do mundo (folha gerada); vão junto ao exportar, com aviso de licença. |
| 4. Turnos e controle de execução | Grupo de caixinhas Turnos: filas, iniciativa, rodadas, fases, grupos, todos juntos, pontos de ação, planejar e resolver juntos, entrar e sair, fim; pausa só de algumas entidades. Demonstração "Combate por turnos" feita só com as ferramentas. |
| 5. Testes isolados | Testar só a região, a área, a coisa ou um grupo de modelos, com condições (onde nascer, hora, clima, propriedades, itens, eventos, modelos que entram); o projeto não muda. |
| 6. Ligações físicas | Rígida, dobradiça, eixo, bola, trilho, pistão, mola, corda, corrente, motor, limites, amortecimento, quebra. Mundo › Ligações e caixinhas. Demonstração "Mecanismos e ligações". |
| 7. Caminhos e trajetórias | Mundo › Caminhos: reto, curva, fechado, arco, espiral, órbita; seguir com velocidade ou duração, aceleração, virar, repetir, ir e voltar, relativo, até o alvo; ao bater: parar, desviar, passar, ricochetear, evento; câmeras, efeitos e entidades usam. |
| 8. Colisão da câmera | aproximar, subir, desviar, subir e aproximar, transparente, esconder modelos escolhidos; volta suave. |
| 9. Mouse na primeira pessoa | prender, sensibilidade, inverter, limites, suavidade, tecla; solta com telas que seguram cliques e volta depois; caixinhas. |
| 10. Câmeras secundárias | resolução, quadros, raio, luz leve ou simples, só estes modelos, só refazer quando muda, no máximo 4, custo no F3 e no F4. |
| 11. Critérios | tudo offline, em português, por caixinhas e painéis; os projetos não mudam; exemplos são projetos à parte. |

Inteligência das entidades, item a item:

| Item | Como ficou |
| --- | --- |
| 1. Arquiteturas | `motor/decisao.gd` (CowDecisao): pontuação (já existia), árvore de comportamento, máquina de estados e plano (GOAP com A*), sozinhos ou juntos (estado com árvore, pontuação ou plano dentro; árvore com nós Por nota, Seguir o plano e Sub-comportamento de outra mente). Para qualquer entidade. |
| 2. Percepção | ver (alcance, ângulo, paredes), ouvir, quem percebe, pensar já ao perceber alguém, lembrar onde viu (por quanto tempo); sentidos novos por caixinha (medida "uma caixinha sua") e sinais. |
| 3. Necessidades e ações | necessidades com taxas; considerações com 11 curvas; ações com pré-requisitos, efeitos, custo, risco (com medo do risco), duração, limite; planeja de novo quando falha ou o mundo muda. |
| 4. Memória | lembranças com importância, certeza (o que aconteceu × o que ela acredita) e quem contou; limite e esquecimento por hora; contar passa adiante com menos certeza. |
| 5. Personalidade e relações | traços, emoções, relações por tipo (já existiam); reputação num grupo; família, vila e reino são grupos. |
| 6. IA coletiva | ordens para o grupo (com alvo), ordem que recebeu, líder; bando (já existia). |
| 7. Integração | ações andam sozinhas achando caminho; tudo o mais pelas regras ("Ao entrar no estado", "Terminar ação", "Avisar a mente"); portas e caminhos bloqueados pelo "Ir até (contornando)". |
| 8. Editor visual | Espaço IA: desenho da árvore e da máquina de estados, editor do plano, laboratório que pinta o caminho, mostra o estado e o plano; no jogo F3 (o que cada um faz) e F4 (o porquê, lembranças, sinais, últimas decisões). |
| 9. Desempenho | pensar a cada tanto, espalhado em instantes diferentes, pensar já ao perceber (pode pensar devagar), "Longe do jogador", orçamento por quadro (caixinha "Mentes por quadro"), medidas iguais medidas uma vez, planejador com limites, andar em quadros alternados com muitos, caminho só quando algo tapa a reta; o save guarda estado, plano, sinais, ordens e lembranças. Medidas abaixo. |
| 10. Exemplos | Demonstração "Mentes de exemplo": coelhos (árvore com Por nota: fugir, comer, descansar), lobo (prioridades, recarga, tempo máximo, uivo, lembrança), comerciante (estados pela hora, fugir de qualquer estado), fazendeiro (plano de 7 ações), guarda (estados com árvore de ronda dentro, sinal de barulho), guerreiro (árvore de combate), goblin (plano com risco e medo). |
| 11. Reaproveitar | tudo roda sobre a mente que já existia (percepção, necessidades, pontuação, estados, regras). |

Desempenho medido aqui (`testes/ia_desempenho.gd`: só a simulação, sem desenhar, 2 núcleos sem placa
de vídeo; uma entidade a cada 25 m², todas pensando a cada 0,5 s, 10 s de jogo a 60 quadros):

| Jeito | 100 | 500 | 1000 | 2000 | 5000 |
| --- | --- | --- | --- | --- | --- |
| Pontuação | 0.45 (pior 1.47) | 2.53 (pior 6.47) | 5.55 (pior 14.58) | 11.94 (pior 27.64) | 31.80 (pior 73.04) |
| Árvore | 0.64 (pior 2.11) | 3.49 (pior 5.97) | 7.14 (pior 11.50) | 14.80 (pior 27.01) | 49.17 (pior 79.31) |
| Estados | 0.67 (pior 1.95) | 4.44 (pior 8.18) | 8.33 (pior 12.58) | 17.83 (pior 42.07) | 47.44 (pior 106.15) |
| Plano | 1.00 (pior 2.25) | 6.02 (pior 22.14) | 11.15 (pior 20.94) | 23.08 (pior 42.23) | 63.93 (pior 118.34) |
| Os quatro juntos | 0.75 (pior 2.38) | 4.52 (pior 11.01) | 9.07 (pior 16.52) | 19.02 (pior 35.82) | 51.61 (pior 86.70) |
| Árvore, no máx. 150 decidindo por quadro | | | | | 27.88 (pior 47.17) |
| Os quatro juntos, no máx. 150 por quadro | | | | | 36.38 (pior 73.81) |

Em ms por quadro (média e o pior). Um quadro a 60 por segundo tem 16,7 ms; a 30, 33 ms. Até uns 1000
pensando ao mesmo tempo cabe folgado; 2000 cabe a 30 quadros; 5000 pede orçamento, pensar mais devagar
ou "Longe do jogador". Antes de deixar o andar mais leve (reto quando nada tapa, metade por quadro), a
árvore com 1000 media 14,5 ms e com 5000, 89,6 ms.

Limites que ficaram: a árvore e os estados desenhados não se editam arrastando fios (a ordem é pelos
botões); o plano usa fatos verdadeiro/falso (números entram pelos testes); com milhares andando ao mesmo
tempo, o que pesa é andar (achar caminho e mover), não decidir; os números acima são deste computador.

### Pedidos de quem usa (2.4.0)

Depois de usar o Studio para começar um jogo, pedidos e dúvidas viraram ferramentas:

| Pedido | O que ficou |
|---|---|
| Câmera presa nas prévias | Câmera livre em Animação, Efeitos e Materiais: por baixo, de lado, arrastar e aproximar onde o mouse está |
| Fugir do "gráfico de blocos" | Superfície das peças: Cubinhos, Lisa, Bem lisa (casca que passa entre os cubinhos; colisão continua pelos cubinhos) |
| Ícone dos itens no inventário | A casinha mostra a foto da peça do item, feita uma vez e guardada; na peça, "Ícone no inventário": foto automática (o comprido deita na diagonal), foto do seu jeito ou desenho 32 × 32; "[icone]" num componente |
| Animação saindo ao contrário | Arrastar uma parte gira para onde o mouse puxa, de qualquer lado da câmera |
| Lista do que tem no mundo | "O que tem no mundo": por modelo, com busca; clicar escolhe e vai até a coisa |
| Cena/prefab da Godot e Unity | Carimbo ligado: mandar uma cópia para o carimbo refaz as outras; soltar uma coisa ou a cópia |
| Cavar cavernas no morro | Rocha escavável: o morro vira pedaços de cubinhos de 50 cm com forma sólida; cavar, encher, pintar; sem emenda entre pedaços; desfazer por traço |
| Cavar a rocha durante o jogo | "Cavar a rocha", "Pôr pedra" e "Tem rocha?": mexem só na partida (o projeto não muda), o save guarda; veios pintados (ouro, ferro, carvão, cristal) dizem o que saiu; quem está de pé desce junto |
| Mapa grande, mas com fim | Limite do mundo aberto: largura × comprimento em regiões; depois da beira, mar com praia, montanhas ou chão vazio; ninguém passa (parede que não se vê); o que fica fora é guardado |
| Capim como no vídeo (traços, não letras) | Capim de traços no Chão de grama: folhas 3D em pé, traço fino com ponta, cobre o pé, vento e pisadas; liga em Materiais |
| Capim que cresce e se corta | Capim vivo: altura por casa (no json, no save, nos pedaços do mundo aberto); ferramenta Capim no Mundo; caixinhas Mudar o capim e Altura do capim aqui |
| Chuva em traços | Partículas com Desenho: traços (risco na direção em que andam, comprimento e grossura em pixels); pronto Chuva em traços; material 58 nas letras |
| Pelo e cabelo em fios | Materiais com Fios: traços que nascem da superfície das peças (comprimento, grossura, ponta, cair, bagunça), andam com as partes da animação; jeitos Pelo de traços e Cabelo de traços |

Os tutoriais ganharam sete desafios: o ícone do ovo, a caverna no morro, a picareta, o mapa grande com
fim, o capim alto, a vila de carimbo e a capa que balança (faixa com fórmula). O manual ganhou "Cavar cavernas e túneis", projéteis e coisas que não
estão no mundo no começo, cabelo e capa que balançam, e o que corresponde a cena, prefab e chunk.

### Ordem de trabalho depois das diretrizes de dez/2026

Diretrizes novas: Mundos, Interfaces, Renderização, Construção, Diálogos e Poderes (todas em `docs/`).
Regra dele: Claude faz a engine e o Studio (ferramentas); o jogo é ele quem faz.

1. Efeitos visuais (emissores de letras em camadas), porque poderes, biomas e interfaces usam.
2. Mundos: edição manual (prioridade 1 da diretriz de Mundos).
3. Mundos: fábrica de pincéis e carimbos (prioridades 2 e 3).
4. Construção: pisos, paredes, portas, janelas, telhados, andares; peças modulares com encaixe.
5. Mundos: geração por caixinhas e regiões (prioridades 4 e 5).
6. Poderes e combate: caixinhas fundamentais (projétil, área, força, colisão, alterações temporárias,
   recarga, efeito na hora) e um laboratório para testar habilidades isoladas.
7. Interfaces e diálogos: HUD ligado a propriedades, telas, inventários; conversas ramificadas.
8. Escala: chunks, níveis de detalhe e de simulação.

## 6. Limites que continuam

- Sem código não quer dizer sem raciocínio: montar uma crise política exige pensar a lógica.
- Caixinha interpretada é mais lenta que código. Mundos grandes dependem de eventos, frequências diferentes e simulação simplificada à distância, que o usuário desenha para cada sistema.
- O visual é sempre feito de letras.
- Os números de desempenho medidos aqui (sem placa de vídeo) não valem para o Ryzen 7 7735HS com Radeon 680M; precisam ser medidos lá.
- É um projeto de muitas sessões.
