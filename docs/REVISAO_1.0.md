# Cow Studio 1.0 — revisão geral das diretrizes

Revisão pedida no documento "Cow Studio 1.0 — Consolidação e independência criativa" (dez/2026).
Cada item das diretrizes (`docs/DIRETRIZ*.md`) aparece como:

- **✓ completo**: existe, funciona e foi conferido aqui (teste automático e/ou foto da tela);
- **◐ parcial**: dá para fazer, mas com um jeito menos direto ou com um pedaço faltando (dito qual);
- **✗ falta**: não existe.

No fim: o que é usável de verdade e o que só foi conferido por números, as limitações de propósito e
as que mexem na independência.

Como foi conferido: 715 verificações automáticas (`testes/rodar.gd`) e roteiros com fotos da tela nos
dois modos de desenho (OpenGL e Forward+ com Vulkan por software), nesta máquina de nuvem sem placa de
vídeo, sem placa de som e sem controle de videogame.

---

## Resumo

| Área | Situação |
|---|---|
| 1. Lógica | ✓ |
| 2. Arte (Peças, Materiais) | ✓ (grupos de peças ◐) |
| 3. Animação | ✓ |
| 4. Som e música | ✓ (som com altura desde 1.1.0; não ouvido aqui) |
| 5. Efeitos visuais | ✓ (partículas que batem e distorção de tela desde 1.1.0) |
| 6. Mundos | ✓ |
| 7. Entidades | ✓ ("componentes" ◐) |
| 8. Interfaces | ✓ (mapa e tabela desde 1.1.0; criação de personagem ◐) |
| 9. IA | ✓ (árvore de comportamento gráfica ◐ de propósito) |
| 10. Narrativas e cinemáticas | ✓ (narrativa procedural ◐) |
| 11. Física e controles | ✓ (corpos que giram, rolam e se empilham desde 1.1.0) |
| 12. Dados e persistência | ✓ |
| 13. Laboratório de testes | ✓ |
| 14. Integração | ✓ |
| 15. Biblioteca | ✓ |
| 16. Simplicidade | ✓ (interface reorganizada em 1.2.0: cinco regiões, explorador, inspetor por seções, pesquisa por intenção) |
| 17. Desempenho | ◐ (medido só aqui; falta medir no notebook) |
| 18. Independência e offline | ✓ (desde a 0.52.0 o jogo exportado roda sozinho) |
| 19–21. Extensibilidade, teste definitivo | ◐ (os 8 tipos de jogo não foram montados de verdade) |
| Construção | ✓ (mobília pronta ✗ de propósito) |
| Descoberta | ✓ |
| Diálogos | ✓ |
| Experiência | ✓ |
| Interfaces (diretriz própria) | ✓ |
| Mundos (diretriz própria) | ✓ |
| Poderes e combate | ✓ (por turnos ◐) |
| Renderização | ✓ (qualidade final e desempenho a conferir no notebook) |
| Simplicidade (diretriz própria) | ✓ |
| Documento 1.0: liberdade 3D | ✓ (túnel dentro do morro do terreno ✗ de propósito) |
| Documento 1.0: manual | ✓ |
| Documento 1.0: teste de independência | ✓ |
| Documento 1.0: estabilidade | ✓ |

---

## Diretriz principal (`DIRETRIZ.md`)

### 1. Estúdio de Lógica — ✓
Caixinhas (283 no motor), matemática e lógica, propriedades suas, eventos seus (Emitir / Ao receber),
condições, repetições, temporizadores (A cada, Esperar), listas e tabelas, estados, comunicação, criar e
destruir, consultas espaciais (perto, mais perto, na área, distância, caminho), IA, Fábrica (guiada em
5 passos), caixinhas suas e biblioteca, depuração (laboratório, caixinhas que acendem, valores lidos e
devolvidos, "Em palavras" com edição, problemas em português).

### 2. Estúdio de Arte — ✓
Personagens, criaturas, árvores, armas, móveis, casas, decoração: tudo em cubinhos (Peças). Formas
(caixa, bola, cilindro, cone, pirâmide, anel, rocha, ilha, túnel), cortar, juntar, deformar (torcer,
afinar, curvar, irregular), transformar, simetria (lado, frente e trás, em volta), pintar e balde,
cores e materiais seus (59 materiais, 64 cores), letras de cada material, transparência e brilho,
variações, biblioteca.
- ◐ **Grupos e hierarquias**: as partes do esqueleto e o "mexe só na tinta escolhida" fazem o papel de
  grupos; não há grupos com nome dentro do editor de cubinhos.
- ◐ **Densidade de caracteres**: letras por metro e força das letras; não há um controle por peça.

### 3. Estúdio de Animação — ✓
Esqueleto, partes com pai e ponto de giro, poses (copiar e colar), linha do tempo, quadros-chave, 7
curvas, posição, giro, tamanho, material, cor, visível e propriedades, onda, fórmula e caixinha
(procedural), camadas, transições, velocidade, marcas que viram eventos, tocar sozinho por condição,
prévia no próprio personagem, encaixes e equipamentos.

### 4. Estúdio de Som e Música — ✓
Síntese por camadas (5 ondas, ruídos), frequência, envelope, filtros, distorção, eco, reverberação, tom
e velocidade, variação, repetir, pontos de partida (impacto, explosão, tiro, magia, rugido, passo,
moeda, motor, vento, nota), sons gravados (WAV, OGG, MP3), sequenciador com pistas e instrumentos,
trilha dinâmica, som abafado atrás de paredes, ligar sons a eventos, animações, botões e propriedades.
- ✓ **Áudio espacial 3D** (1.1.0): o som é mais alto perto e sai do lado certo da tela; a altura conta
  (cai pela metade a cada 12 m de diferença) e cada piso no meio (andar de cima, ponte, teto de caverna)
  abafa mais. Opção "Som sente a altura e os andares" no espaço Som.
- Só conferido por números (frequência, envelope, filtro, duração, notas): **ninguém ouviu** aqui.

### 5. Estúdio de Efeitos Visuais — ✓
Emissores em camadas, letras, quantidade, duração, velocidade, tamanho, cor e brilho ao longo da vida,
gravidade e forças (sobe, vento, espalha, peso, gira, puxa), luz em volta, efeitos no ar (biomas e
climas), trocar material, combinar camadas, ligar a propriedades e eventos, efeito dentro de telas.
- ◐ **Trajetórias**: os movimentos prontos e os projéteis (Lançar, com arco); não há curva de caminho
  desenhada à mão para as partículas.
- ✓ **Colisão das partículas** (1.1.0): cada camada escolhe "No chão" (passa, para, quica, some) e pode
  soltar outra camada ao bater (respingo da chuva, faísca). O chão é o terreno ou o alto de uma peça com
  forma sólida (piso, ponte, telhado).
- ◐ **Rastros e ondas de choque**: dá para montar (anel que cresce, camadas que nascem atrás), sem
  ferramenta própria.
- ✓ **Distorção visual da tela** (1.1.0): onda de choque, calor, redemoinho, lente e tremor; num efeito
  ("Distorce a tela") ou pela caixinha "Distorcer a tela". A Explosão pronta já vem com onda de choque.

### 6. Estúdio de Mundos — ✓
Edição manual, geração por caixinhas, as duas juntas, escultura, montanhas, rios e líquidos, cavernas
e pontes (peças com forma sólida, 0.50.0), cidades e construções, interiores, biomas, regras de geração,
recursos e entidades (pincéis, biomas), regiões, clima, luz e ar, dia e noite, calendário e estações,
vários mundos e viagem entre eles, mundo aberto por regiões, alterações salvas.

### 7. Estúdio de Entidades — ✓
Aparência, propriedades, inventários (ferramentas de itens), comportamentos (regras e mente), colisão
(nenhuma, simples, pela forma), física (corpo), animações, sons, efeitos, estados, relações, eventos,
herança, criar e destruir.
- ◐ **Componentes**: não há "componentes" separados de propriedades; o papel deles é feito por herança
  de modelos, caixinhas suas e a biblioteca.

### 8. Estúdio de Interfaces — ✓
Menus, HUD, inventários (grade, arrastar entre grades), barras, janelas, botões, árvores de habilidades
(montáveis), diálogos, comércio e fabricação (montáveis com as ferramentas de itens), indicadores,
cores, tamanhos, âncoras e resoluções, ligar a propriedades e a eventos, movimentos e entradas,
componentes com parâmetros, camadas, recortes, telas no mundo, interações, foco por teclado e controle.
- ✓ **Mapas** (1.1.0): o elemento Mapa se desenha sozinho do chão do mundo, segue quem você escolher,
  pode girar com a câmera, mostrar só o explorado (guardado no save) e marcar modelos com letras.
- ✓ **Listas e tabelas** (1.1.0): o elemento Tabela mostra colunas de uma lista, de todas as entidades de
  um modelo ou de um banco de dados; clicar no título ordena, a roda rola, clicar na linha faz a interação.
- ◐ **Criação de personagem**: botões que mudam aparência, materiais e propriedades funcionam; não há uma
  prévia 3D do personagem dentro da tela.
- ◐ **Fontes**: tamanho, cor e alinhamento; a fonte é a do Studio (sem trazer arquivo de fonte).

### 9. Estúdio de IA — ✓
Objetivos e prioridades (comportamentos e pesos), necessidades, personalidade, emoções, memórias,
rotinas (hora do dia), condições, estados, percepção (vista, audição, paredes e peças tapam),
navegação (caminho entre andares desde a 0.50.0), decisão por nota, relações, grupos e bando,
comunicação, aprendizado por regras, laboratório da mente, F3 no jogo.
- ◐ **Árvores de comportamento**: não há editor gráfico próprio; cada estado tem a sua regra (sequência,
  condição, escolher). Escolha de propósito, para não ter dois sistemas de lógica.

### 10. Narrativas e cinemáticas — ✓
Conversas com ramificações, condições, consequências e variações; missões com objetivos conferidos
sozinhos; cenas com câmera, personagens, animações, falas, sons, músicas, efeitos, legendas,
escurecer; conversa no meio da cena; ligadas ao estado do mundo.
- ◐ **Narrativa procedural**: montável (bancos de dados, sortear, regras), sem gerador próprio.

### 11. Física e controles — ✓
Gravidade, colisão, massa, atrito, arrasto, quique, forças, impulsos, corda, pular, andar, câmeras
(seguir, zoom, girar, perspectiva), teclado, mouse, controle de videogame, ações com nome, combos,
interação (E), nadar e voar por regras, andar em cima e dentro de peças (0.50.0).
- ✓ **Corpos que giram e se empilham** (1.1.0): peças com forma sólida e massa caem umas sobre as outras,
  a pilha desmorona quando tiram a de baixo, um corpo empurra o outro, barris rolam ("rola") e giram
  (caixinha "Fazer girar", "giro_vel"). Não é um simulador de corpo rígido completo: o corpo gira em pé e
  tomba rolando, mas não fica apoiado de quina.
- ◐ **Restrições**: só a corda.

### 12. Dados e persistência — ✓
Tabelas, bancos de dados, propriedades globais (Mundo) e locais, saves em espaços, mundo e progresso
salvos, configurações, histórico, contagens, carregar e descarregar regiões, versão do formato com
migração (0.50.1).

### 13. Laboratório de testes — ✓
Laboratório da Lógica, prévia de animação e efeito, laboratório das telas, laboratório da mente, F3 e
F4 no jogo (pausar, passo, acelerar, pular horas, mudar propriedades, criar entidades, estresse,
eventos, problemas com "abrir a regra", o que mais gasta, FPS, memória, placa de vídeo), explicações
em português.
- ◐ **Testar uma região**: joga-se o mundo; não há um testador só de região.

### 14. Integração — ✓
Tudo se encontra na Lógica (eventos, estados, propriedades), e cada estúdio usa os recursos dos outros
pelo nome (peças, sons, efeitos, telas, conversas, missões, mentes, cenas).

### 15. Biblioteca — ✓
Leva e traz modelos, peças, materiais, animações, sons, músicas, efeitos, telas, componentes,
conversas, pincéis, carimbos, caixinhas, regras, mentes, cenas, missões, biomas, climas, líquidos e
bancos, com tudo de que dependem, e traz com outro nome quando já existe.

### 16. Simplicidade — ✓
Português, arrastar e soltar, prévia na hora, busca por intenção, desfazer e refazer em todos os
espaços (0.50.1), salvar sozinho, explicações (dicas, Manual com F1), exemplos (exemplo, Primeiros
passos, 3 demonstrações), avisos em português, atalhos, pontos de partida, "mais" e seções dobráveis.
- ✓ **Descoberta progressiva** (1.2.0): em todo o Studio, as partes avançadas do inspetor começam
  fechadas (e o Studio lembra o que você abriu), as explicações ficam numa linha que abre com um clique
  (ou inteiras, ou escondidas: Ajustes), os painéis que não são necessários ficam recolhidos e a pesquisa
  "O que você quer fazer?" leva ao lugar certo pelas suas palavras.

### 17. Desempenho — ◐
Lotes, níveis de detalhe, redesenhar só o que muda, simulação por distância, mundo aberto, geração em
outra linha, qualidade da luz personalizável. **Medido só nesta máquina de nuvem** (processador, sem
placa de vídeo): os números não dizem como fica no Ryzen 7 7735HS com a Radeon 680M.

### 18. Independência e offline — ✓
Nada usa internet, assinatura, IA, APIs, programas de fora ou código. Desde a 0.52.0, **Exportar** faz
uma pasta que roda sozinha em outro computador do mesmo sistema. O teste de independência (0.52.0)
fez um jogo inteiro num projeto vazio só pelo que os botões fazem, salvou, exportou e rodou a pasta
copiada para outro lugar.

### 19–21. Extensibilidade e teste definitivo — ◐
Os sistemas são feitos para variações (nada de vida, dano ou missão fixos). O "teste definitivo" (RPG
de ação, sobrevivência, civilizações, agricultura, estratégia, terror, sandbox, mecânica inédita) **não
foi feito como jogo de verdade**: o exemplo e as demonstrações cobrem pedaços (combate, conversa,
missão, sobrevivência com fome e sede, crise de vilas, construção, cavernas). Só montando esses jogos
saberemos o que falta.

---

## Diretrizes complementares

- **Construção** — ✓ andares e subsolos (porão cavado e coberto), paredes configuráveis, interiores,
  telhados que somem, portas e janelas, colisão e caminho de NPCs entre andares, luz de dentro, materiais,
  estruturas destrutíveis por regra, carimbos. ✗ mobília pronta (de propósito: são peças suas).
- **Descoberta** — ✓ caixinhas por intenção, busca offline, sugestões pelo contexto, frases editáveis,
  fábrica guiada, tutoriais que conferem o que se fez, proteções contra travar, teste de independência.
- **Diálogos** — ✓ conversas, escolhas, ramificações, condições, consequências, variações, entre NPCs,
  balões, ligadas a missões; caixa do jeito do usuário; sem montar caixinhas para um diálogo simples.
- **Experiência** — ✓ português simples, dicas no mouse, prévia, valores iniciais, avançado dobrado,
  sem medo de perder, tutoriais, erros explicados, Manual para descobrir sem documentação de fora.
- **Interfaces** — ✓ (o mesmo do item 8, com camadas, itens e equipamentos, crafting por ferramentas,
  componentes, menus, telas no mundo, resoluções, laboratório).
- **Mundos** — ✓ edição manual, pincéis seus (ligados à lógica), carimbos, biomas, escultura, camadas,
  regiões, seleção em grande escala, mundos grandes e dimensões, vistas, integração, segurança.
- **Poderes** — ✓ golpes, áreas, projéteis, trajetórias, colisões, forças, dano livre, resistências
  (por fórmula), combos, bloqueio, esquiva, interrupção, custos, recargas, mudanças por um tempo,
  sincronia com animação, som, efeitos, luz, materiais e câmera, Poder rápido, F3 para ver.
  ◐ combate por turnos: montável com estados e eventos, sem ferramenta própria.
- **Renderização** — ✓ letras pela luz, material e borda, zoom com letras que se dividem, materiais,
  água com reflexo, ondas, correnteza e anéis, luz de verdade (sombras, oclusão, reflexos),
  personagens com equipamentos. A qualidade final e o desempenho precisam ser vistos no notebook
  (aqui as sombras do sol do Vulkan por software são fracas).
- **Simplicidade** — ✓ formulários onde caixinha seria demais (Poder rápido, missões, conversas,
  tocar sozinho, telas ligadas, biomas, pincéis, colisão), e caixinhas quando se quer ir além.

---

## Usável de verdade × só conferido por números

Usável e conferido com a tela (fotos) e testes: Peças, Materiais, Efeitos, Animação, Mundo,
Construção, cavernas e pontes, Lógica, IA, Telas, Conversas, Cenas, Missões, Testar com F3 e F4,
salvar, cópias, desfazer, biblioteca, Manual, demonstrações, exportar a pasta.

Conferido só por números ou por funções (não por uma pessoa usando):
- **Som**: nenhuma placa de som aqui; os testes medem frequência, envelope, filtros, notas.
- **Mouse de verdade**: os roteiros chamam as mesmas funções dos botões; arrastar fios, cubinhos e
  elementos com a mão não foi feito por uma pessoa.
- **Controle de videogame**: sem controle aqui; as ações e eixos são testados por código.
- **Desempenho no notebook**: só medido nesta máquina.
- **Luz de verdade**: conferida com Vulkan por software (lento e com sombras fracas).
- **Exportar para Windows**: só o Linux foi exportado aqui.

---

## Limitações de propósito (não comprometem a independência)

- Sem editor de código: tudo é caixinha (com Fórmula para contas).
- Tudo é desenhado em letras; peças em cubinhos.
- O chão é um mapa de alturas: cavernas, túneis, pontes, ilhas e andares são peças com forma sólida;
  porão é buraco cavado e coberto; masmorra grande é outro mundo.
- Nada de sistema fechado: vida, inventário, árvore de habilidades, turnos e narrativa procedural se
  montam com as ferramentas.
- Sem mobília pronta.

## Limitações que mexem na independência

- **Nenhuma que impeça fazer e distribuir um jogo** sem internet, IA ou programa de fora.
- O jogo exportado roda no **mesmo sistema** em que foi exportado. Para Windows, exporte de um Studio
  rodando no Windows (ou instale os modelos de exportação do Godot, que vêm de fora).
- O Studio precisa do **Godot 4.7** para abrir (é o motor por baixo; vem uma vez só).
- O que ainda pede alguém da engine (falta de ferramenta, não de liberdade): grupos com nome no editor
  de cubinhos. (A prévia 3D dentro das telas entrou na 2.2.0, com a Visão de câmera; árvore de
  comportamento, máquina de estados e plano desenhados entraram na 2.3.0.) (Colisão de partículas, distorção de tela, corpos que giram e
  se empilham, mapa automático, tabela e som com altura entraram na 1.1.0.)

## O que precisa dele para fechar de vez

1. Abrir no notebook e conferir: desempenho (F4), sombras e luz na qualidade Alta, o som, o controle.
2. Montar um jogo pequeno de verdade (do jeito do "teste definitivo"): é o que mostra o que falta.
