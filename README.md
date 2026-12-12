# Cow Engine — Cow Studio 1.0

Programa para criar jogos 3D em que tudo na tela é desenhado com letras, sem escrever código, sem
internet e sem inteligência artificial. Versão 2.4.0.

## Instalar no Linux (Linux Mint, Ubuntu)

Abra o Terminal, cole e aperte Enter:

```
wget -qO- https://raw.githubusercontent.com/Generadevde/cow_engine/main/instalar_linux.sh | bash
```

Ele baixa o Godot 4.7.2 e o Cow Studio para `~/.local/share/cow-studio` (sem pedir senha) e cria o
atalho no menu, na área de trabalho e o comando `cow-studio`. Os seus projetos ficam em
`Documentos/Cow Studio`.

**Atualizar**: no Studio, o menu do projeto (em cima, à esquerda) › **Atualizar o Cow Studio** procura a versão nova, mostra o que mudou, troca
os arquivos do Studio (os projetos não mudam) e guarda a versão anterior para voltar.

## Abrir pelo Godot (sem instalar)

1. Instale o Godot 4.7 (versão comum, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5**: abre o Cow Studio.

Pelo terminal, dentro desta pasta: `godot --path .`

## Como aprender

- **Ajuda** (na barra da esquerda) ou **F1**: o Manual dentro do Studio, por objetivo (primeiro mundo, personagem,
  casa, cavernas, NPC, diálogos, poderes, combate, inventário, missões...), uma página por espaço e todas
  as caixinhas. F1 abre a página do espaço aberto.
- **Primeiros passos** (no começo do Manual): desafios curtos que ensinam criando.
- **Demonstrações** (no Manual): projetos à parte para abrir, jogar e mexer (caverna e ponte, combate,
  conversa que dá missão).

## Documentos

- `docs/PLANO.md`: o que foi feito em cada versão, com as escolhas e os limites.
- `docs/REVISAO_1.0.md`: a revisão de todas as diretrizes (completo, parcial, falta) e o que ainda
  precisa ser conferido no seu computador.
- `docs/DIRETRIZ*.md`: as diretrizes.

## Peças (o editor de cubinhos): atalhos

| O que fazer | Como |
| --- | --- |
| Pôr cubinho | Ferramenta **Pôr** (tecla 1) e clique. Arrastar espalha na mesma camada. |
| Tirar cubinho | Ferramenta **Tirar** (tecla 2). |
| Trocar material e tinta | Ferramenta **Pintar** (tecla 3). |
| Pegar material e tinta de um cubinho | Ferramenta **Pegar** (tecla 4), ou Alt + clique com qualquer ferramenta. |
| Trocar uma área inteira | Ferramenta **Balde** (tecla 5): muda todos os cubinhos iguais e encostados. |
| Girar a vista | Botão direito do mouse. |
| Aproximar e afastar | Roda do mouse. |
| Arrastar a vista | Botão do meio do mouse. |
| Tamanho do pincel | Barra **Tamanho**, ou as teclas `[` e `]`. |
| Espelho | Caixa **Espelho**, ou tecla M. A faixa dourada no chão é o meio. |
| Letras ou formas | Botões **Letras** e **Formas**, ou tecla Tab. |
| Palco | Botão **Palco**, ou tecla P: o modelo gira com luz de fogo e de lua. |
| Começar no ar | **Altura do chão de trabalho** (PgUp e PgDn). |
| Desfazer e refazer | Ctrl + Z e Ctrl + Y. |
| Salvar | Dê um nome e clique **Salvar** (Ctrl + S). Vai para a pasta `pecas` do projeto aberto. |
| Montar por cima de uma foto | **Carregar foto** e use as vistas **Frente** ou **Lado**. |

Material escolhe **quais letras** o cubinho vira. Tinta escolhe **a cor**.

Em `modelos/exemplo_guerreiro.cow.json` há um guerreiro pronto para abrir e ver.

## Cow Studio (2.4.0)

Abra o projeto no Godot 4.7 e rode (F5): abre o Cow Studio. A tela tem cinco regiões, iguais em todos os
estúdios: a barra da esquerda (os estúdios), o cabeçalho (menu do projeto, onde você está, a pesquisa
"O que você quer fazer?", Testar), o explorador do projeto (esquerda), a área de trabalho e o inspetor
(direita), e o painel de baixo (o laboratório). Dá para esconder, mostrar e arrastar cada painel; os
Ajustes mudam o tamanho da interface e do texto e os atalhos. Os espaços: **Peças** (cubinhos),
**Materiais** (quais letras, em ASCII, Unicode, híbrido ou gráfico, com densidade, direção, segunda cor, movimento e silhueta próprias, jeitos prontos e um laboratório de qualidade visual; e as cores), **Efeitos** (fogo, fumaça, magia, chuva, neve, cachoeira em camadas de letras), **Animação** (esqueleto das peças e animações com linha do tempo), **Som** (sons por síntese e músicas num sequenciador), **Mundo** (chão, chão por regras, rocha escavável, construção, pincéis, carimbos ligados, regiões e geração, câmeras, a lista do que tem no mundo; estilos, luz e cor da cena), **Lógica** (regras com caixinhas e laboratório), **IA** (mentes: o que cada um precisa, sente, percebe, lembra e como decide: pontuação, árvore de comportamento, máquina de estados ou plano) e **Telas** (HUD, menus, inventários, conversas, cenas e missões); Peças, Materiais, Efeitos e Animação ficam juntos em **Arte**. **Testar**
joga o mundo aberto em letras, isométrico (W A S D andam, E interage, Esc para; F4 abre o painel de teste:
pausar, acelerar, desempenho, inspecionar e mudar coisas, estresse, eventos e problemas). Na primeira vez ele copia o projeto de exemplo para
`Documentos/Cow Studio/projetos/exemplo`. Aperte **Ajuda** (ou F1) para o Manual e os Primeiros passos (o tutorial).

**Exportar o jogo** (no menu do projeto) faz uma pasta com o jogo, o motor, o programa do Godot e os atalhos
`jogar.sh` / `jogar.bat`: copie a pasta para outro computador do mesmo sistema e jogue, sem instalar nada.
Com os modelos de exportação do Godot instalados, gera também o jogo num arquivo só. Para abrir só o jogo à mão:
`godot --path . -- --jogo=<pasta do projeto>`.

A roda do mouse aproxima e afasta: de longe as letras ficam miúdas e o mundo parece um desenho; de perto
elas crescem. **Letras e zoom…** (no espaço Mundo) regula quantas letras por metro, a menor e a maior
letra, até onde dá para aproximar e afastar, e a qualidade da luz (Simples, Média, Alta). Vale igual no jogo; a caixinha **Zoom da câmera** mexe no zoom pelas regras.

O motor das caixinhas fica em `motor/`, a tela do Studio em `estudio/`. Para conferir o motor, rode os testes:

```
godot --headless --path . -s testes/rodar.gd
```

E para medir quanto as mentes pesam com centenas e milhares de entidades: `godot --headless --path . -s testes/ia_desempenho.gd`.

No espaço **Animação**, "Esqueleto" separa uma peça em partes que se mexem (pintando os cubinhos de cada
parte e marcando onde ela gira) e "Movimento" cria animações com quadros-chave, curvas, ondas, camadas e
marcas que viram eventos. "Tocar sozinho no jogo" liga uma animação a um modelo (andando, parado, no ar...);
as caixinhas do grupo Animação tocam, param e mexem partes pelas regras.

No espaço **Som**, um som é feito de camadas de ondas e ruídos, com envelope, filtro, eco e reverberação;
uma música tem pistas que tocam sons como instrumentos, e uma pista pode subir e descer com uma
propriedade do jogo. No jogo: caixinhas do grupo Som, a propriedade "som" de um modelo (fica repetindo),
marcas de animação e botões de tela com som.

Mundos grandes: o chão é desenhado em pedaços, coisas iguais e paradas vão em lotes, de longe as peças
usam menos cubinhos, e no jogo só o que mudou é redesenhado. Num modelo, "Longe do jogador" deixa as regras
rodarem mais devagar (ou pararem) longe. A geração do mundo roda sem travar e dá para cancelar.

No esqueleto, encaixes guardam onde outras peças podem ser presas (caixinha "Equipar"). Uma tela pode
ficar em cima das entidades de um modelo (vida dos inimigos), e uma grade pode deixar arrastar itens para
outra grade (evento "item arrastado").

**Biblioteca** (no menu do projeto) leva qualquer coisa do projeto (com tudo de que ela depende) para a
sua biblioteca pessoal, e traz de lá ou de outro projeto seu.

Em **Telas › Cenas**, uma cena (cinemática) é uma linha do tempo: a câmera se move ou segue alguém,
personagens andam, viram, falam e tocam animações, entram sons, música, legendas e a tela escurece; um
evento muda o mundo e uma conversa faz a cena esperar a escolha. A prévia mostra cada instante; no jogo,
a caixinha "Tocar cena" e o evento "Ao terminar a cena".

No espaço **IA**, uma mente dá a um modelo necessidades que sobem com o tempo, traços de personalidade,
emoções, percepção (ver e ouvir) e comportamentos com o que pesa em cada um. O de nota maior vira o
estado da entidade, e as regras dizem o que fazer nele. O laboratório da mente mostra quem ganha; no jogo,
F3 mostra o que cada um pensa. Caixinhas do grupo IA: memória, boatos, relações, grupos, bando, fugir e aprender.
Em vez da nota, a mente pode decidir por **árvore de comportamento**, **máquina de estados** ou **plano**
(objetivos e ações: ela acha a sequência mais barata e planeja de novo quando algo dá errado), ou juntando
os três; as ações viram estados, podem andar sozinhas e terminam por tempo, condição ou "Terminar ação".
F4 › Inspecionar mostra por que cada uma fez o que fez. A demonstração "Mentes de exemplo" tem coelhos,
lobo, comerciante, fazendeiro, guarda, guerreiro e goblin.

Na Lógica, "Em palavras" mostra a regra em frases, e o ✎ de cada frase muda os valores, põe um passo
depois ou apaga o passo (é o mesmo quadro).

Na Lógica, **Controles e física** liga ações com nome (pular, atacar) a teclas, botões do controle de
videogame e do mouse; as regras usam o nome da ação. O analógico anda e mira. Com "Dar corpo físico" num
modelo, as caixinhas do grupo Física (pular, impulso, força, corda) mexem nele com massa, atrito e quique.

O jogo salva e carrega em espaços pelas caixinhas "Salvar o jogo" e "Carregar o jogo" (o jogo inteiro volta
igual), guarda configurações, anota um histórico e conta coisas. Na Lógica, **DADOS** tem os bancos de
dados (tabelas de itens, inimigos, receitas, que dá até para colar de uma planilha) e os saves feitos testando.

Em **Telas › Missões**, uma missão é uma lista de objetivos que o jogo confere sozinho (uma contagem, um
evento, uma propriedade, chegar num lugar, terminar uma conversa). Conversas começam missões, e as telas
mostram `{missão}` e `{objetivo}`.

A caixa das conversas pode ser uma tela sua: `{falante}` e `{fala}` (que pode aparecer letra por letra,
com som), o elemento "Respostas da conversa" e "Quem está falando" para o retrato.

No espaço Animação, uma faixa também pode ser uma fórmula (`sin(t * 6) * 20`) ou uma caixinha sua: o
movimento é calculado a cada quadro.

Na Lógica, **⚡ Poder** monta um poder (área, cone, linha, projétil, em si mesmo, investida) a partir de um
formulário: recarga, custo, dano, alcance, empurrão, efeitos, sons e tecla. O resultado são caixinhas
comuns, que dá para abrir e mudar.

No espaço Som, **Trazer arquivo** traz sons e músicas gravados (WAV, OGG, MP3). No jogo, um som atrás de
uma parede sai abafado.

A caixinha **Ir para o mundo** leva o jogador para outro mundo do projeto (uma casa por dentro, uma
masmorra, outra dimensão); o mundo que fica é guardado como está.

No espaço Mundo, **Biomas** são os seus tipos de lugar: chão, clima, relevo, vegetação, criaturas que
aparecem perto do jogador (de dia ou de noite), som de fundo e propriedades suas. "Gerar o mundo com os
biomas" faz o mundo todo.

No espaço Mundo, **Fazer este mundo aberto** divide o mundo em regiões. Só as que estão perto do jogador
ficam na memória; as outras dormem no disco com o que mudou, e as que ninguém fez nascem das regras
"Ao gerar o mundo" quando o jogador chega.

Em **Telas › Componentes**, um conjunto de elementos (uma casa de inventário, uma barra com nome) é feito
uma vez e usado em muitas telas, com parâmetros (`[título]`, `[atributo]`). Shift + clique escolhe vários
elementos para virar um componente; uma grade pode usar um componente como casa. **Camadas** (HUD, menus,
cinemática...) organizam as telas, e as regras mostram ou escondem uma camada inteira. O painel da tela
lista os problemas dela em português.

No editor de cubinhos, **Formas e mudanças…**:

- põe formas (bola, cilindro, cone, pirâmide, anel, cheias ou ocas);
- gira, espelha, dobra, torce, afina, curva e deixa irregular a peça toda ou só uma cor;
- corta, junta outra peça e faz variações.

Simetria de frente e em volta (3 a 12 cópias).

## Direção do projeto

- `docs/DIRETRIZ.md`: a visão do Cow Studio. Consultar antes de qualquer decisão grande.
- `docs/DIRETRIZ_EXPERIENCIA.md`: como cada estúdio deve ser fácil de aprender e de usar.
- `docs/DIRETRIZ_SIMPLICIDADE.md`: potência sem complexidade: simples na superfície, profundo na criação.
- `docs/DIRETRIZ_DESCOBERTA.md`: criação intuitiva e descoberta de possibilidades (buscar pela intenção, regra como frase, desafios).
- `docs/DIRETRIZ_MUNDOS.md`: Estúdio de Mundos com liberdade total (manual, procedural e misto; fábrica de pincéis; carimbos; biomas; camadas; regiões).
- `docs/DIRETRIZ_INTERFACES.md`: Estúdio de Interfaces e sistemas de jogo (HUD, inventários, itens, crafting, menus, ligação visual com a lógica).
- `docs/DIRETRIZ_CONSTRUCAO.md`: construção arquitetônica (livre, modular e procedural).
- `docs/DIRETRIZ_DIALOGOS.md`: diálogos personalizados com ramificações, sem IA.
- `docs/DIRETRIZ_PODERES.md`: poderes, habilidades, combate e efeitos visuais feitos com ferramentas fundamentais.
- `docs/DIRETRIZ_RENDERIZACAO.md`: renderização ASCII 3D de alta fidelidade (materiais, água, iluminação, qualidade e desempenho).
- `docs/PLANO.md`: o que existe hoje, o que falta e a ordem das etapas.

## O que tem em cada pasta

- `scripts/principal.gd`: a tela (painéis, botões, atalhos).
- `scripts/vista.gd`: a janela do meio, a câmera e o mouse nos cubinhos.
- `scripts/modelo.gd`: os cubinhos, desfazer, salvar e abrir.
- `scripts/catalogo.gd`: a lista de materiais e de tintas.
- `shaders/dado.gdshader` e `shaders/letras.gdshader`: transformam o 3D em letras.
- `arte/glifos_sdf.png`: a folha com as 128 letras (64 do teclado + 64 Unicode), em "campo de distância": cada letra guarda a distância até a borda, então fica nítida em qualquer tamanho, gira e engrossa sem serrilhar. `ferramentas/glifos_sdf.py` gera ela de novo.
- `modelos/`: onde os modelos são salvos.

## Limites desta versão

- Espaço de montagem: 128 cubinhos de largura, 128 de fundo e 128 de altura.
- 27 materiais e 28 tintas prontos; materiais e cores novos são criados no espaço Materiais.
- A peça é uma só no espaço Peças; as partes que se mexem são separadas no espaço Animação (Esqueleto).
- A foto de referência fica presa na tela; ela não gira junto com o modelo.
- O programa separado do jogo só sai se o Godot tiver os modelos de exportação instalados.
