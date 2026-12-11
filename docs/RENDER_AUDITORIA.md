# Renderização ASCII 3D — auditoria (etapa 1)

Pedido: "Cow Studio — Projeto de evolução visual e renderização ASCII 3D de alta fidelidade" (dez/2026).
Esta é a etapa 1 do próprio pedido: entender o renderizador de hoje, medir, comparar com as referências
e dizer de onde vêm as limitações, antes de mudar. As etapas seguintes estão no fim.

## 1. Como o renderizador funciona hoje

Três passos sobre o mesmo mundo 3D (`estudio/vista_mundo.gd`):

1. **Passo de dados** (`shaders/mundo_dado.gdshader`, sem luz do Godot): cada pixel escreve *o que é*
   (material 0–63, tinta 0–63) e *quanta luz recebe* numa luz simples feita à mão (sol, ambiente, até 8
   luzes, até 64 "sombras" redondas). Tela de 16 bits, sem conversão de cor. Com a luz de verdade ligada,
   o canal verde passa a guardar a **altura** do ponto (−8 a 24 m) em vez da luz.
2. **Passo de luz** (`shaders/mundo_luz.gdshader`, só no Forward+): o mesmo mundo com a luz do Godot
   (sol/lua com sombras em 2 cascatas, até 8 luzes pontuais, oclusão SSAO, reflexos SSR, brilho/bloom,
   tonemap Filmic), rugosidade, metal, emissão e transparência por material. No modo de compatibilidade
   (OpenGL) este passo fica desligado.
3. **Passo das letras** (`shaders/mundo_letras.gdshader`, 2D por cima da tela inteira): divide a tela em
   **uma grade só**, de células com proporção 1:2, presa a um ponto do mundo. Em cada célula lê o passo de
   dados **no meio da célula**, escolhe **uma letra** da "rampa" do material (7 letras, da sombra para a
   luz) pela claridade, troca por um traço (`| - / \`) na beira do material, desenha a letra de uma folha de
   64 letras (12 × 24 pixels cada) e pinta com a cor da luz. Chão de terra e grama têm letras sorteadas
   próprias; a água reflete marchando para cima na tela.

As peças são de cubinhos (`motor/malhas.gd`): duas faces por lado livre de cada cubinho, normais
suavizadas olhando os vizinhos (para a luz contornar a forma) e um "quanto do céu vê" por face.
Peças repetidas vão em lotes (MultiMesh) com 3 níveis de detalhe pelo zoom.

As partículas são quadradinhos virados para a câmera que escrevem "material 60" com a letra pronta no
passo de dados: viram letras da mesma grade, mas não entram no passo de luz.

## 2. Medidas (mundo de exemplo, janela 1366 × 768, vista do Mundo 450 × 681)

Medido aqui com **renderização por software** (lavapipe, sem placa de vídeo): os milissegundos não valem
para a Radeon 680M; o que vale é a comparação entre as linhas e as contagens.

| Qualidade | Zoom | ms/quadro letras · formas | Chamadas | Objetos | Triângulos |
| --- | --- | --- | --- | --- | --- |
| simples (só dados) | 70 m | 97 · 96 | 216 | 903 | 81 mil |
| simples | 30 m | 190 · 195 | 216 | 903 | 391 mil |
| simples | 12 m | 123 · 111 | 214 | 901 | 318 mil |
| média (dados + luz) | 30 m | 360 · 366 | 234 | 921 | 774 mil |
| alta (+ sombras suaves, SSAO, SSR) | 30 m | 429 · 403 | 234 | 921 | 774 mil |

Memória de vídeo: 151 MB (85 MB de texturas). Memória do programa: 203 MB.

O que as medidas dizem:
- **O passo das letras custa pouco** (letras ≈ formas em todas as linhas). O peso está na **geometria**,
  desenhada 2 a 3 vezes (dados, luz e sombra) — 774 mil triângulos no zoom de 30 m.
- Malhas sem juntar faces (duas por lado de cubinho): muitos triângulos para formas lisas.
- O passo de luz quase dobra o custo (mais uma vez a geometria, sombras, SSAO, SSR).
- O passo das letras refaz por **pixel** o trabalho da célula (o mesmo ler-e-decidir para cada pixel
  de uma célula; até ~20 leituras de textura por pixel, e até 32 passos na água). Barato hoje; vai
  pesar se cada material ganhar mais trabalho. Cabe numa placa como a 680M.

## 3. As referências

As imagens e vídeos do ansenjeo (o MMORPG em ASCII) são a referência. Não sabemos como ele faz por
dentro e não vamos presumir. Publicamente se sabe só que é feito em JavaScript, que o ambiente é uma
grade de símbolos e que os personagens 3D usam um shader próprio. Um projeto de outra pessoa inspirado
nele (ABYSS, em three.js) descreve o que fez para chegar perto — não é o método do ansenjeo, mas mostra
um caminho possível: **cada classe de coisa desenhada de um jeito** (grama em traços presos ao mundo,
pedra em grade própria com contorno, folhagem e criaturas com letras que seguem o fluxo da forma,
personagens com letras bem menores), **fundo quase preto e as falhas escuras**, letras que **só trocam
quando a claridade muda de faixa** (sem "ferver"), uma luz principal fixa e o fogo como única luz quente.

O que se vê nas referências e falta aqui:
1. **Densidades diferentes na mesma cena**: personagem com muitas letras miúdas; cenário com letras
   maiores. Aqui a grade é uma só para tudo: um herói de 1,8 m tem uns 6 letras de altura em qualquer
   zoom (3,5 letras por metro), igual ao chão.
2. **Forma primeiro**: silhuetas nítidas, partes iluminada e sombreada bem separadas, falhas escuras
   entre as letras. Aqui o chão é tão claro e cheio quanto os objetos, a grama sorteia letras em quase
   toda célula, e a árvore fica com a mesma cor e o mesmo tipo de letra do chão em volta.
3. **Letras nítidas de perto**: aqui a folha de letras tem 12 × 24 pixels e é ampliada até 44 pixels
   (borrada).
4. **Letras que acompanham a forma** (orientação, traços curvos na folhagem): aqui só há 4 traços de
   beira e 64 letras, quase todas de texto.
5. **Hierarquia**: o personagem e o que se usa se destacam; o fundo recua. Aqui não há controle disso.

## 4. De onde vêm as limitações

| Limitação | Renderizador | Materiais | Geometria | Direção artística |
| --- | --- | --- | --- | --- |
| Ruído no chão | grama/terra sorteiam letras em ~60% das células, mesmo brilho | sem controle de densidade do chão | — | chão claro demais |
| Árvore não parece árvore | uma grade e uma rampa por material; sem silhueta pela profundidade | folha e chão com letras e cores parecidas | copa de cubinhos sem volume suave | — |
| Personagem sem detalhe | grade global (3,5/m) | sem densidade por material | peças pequenas | sem destaque |
| Borrado de perto | folha de 12 × 24 px ampliada | — | — | — |
| Letras "fervem" no movimento | grade presa ao mundo, não à coisa que anda | — | — | — |
| Luz pouco legível | passo de luz só no Forward+; no modo simples a luz é feita à mão | brilho por material sem contraste | normais suavizadas ajudam | luz plana de dia |
| Partículas sem luz | escrevem só no passo de dados | — | — | — |
| Água "pintada de azul" | reflexo e espuma existem, mas tudo sai na mesma grade de letras | sem modo gráfico | — | — |

Conclusão: é **a combinação** — principalmente o renderizador (uma grade e um jeito só para tudo, folha
de letras pequena) e a direção artística padrão (chão claro e cheio, sem hierarquia). A geometria de
cubinhos com normais suaves serve; o custo dela é o que mais pesa no desempenho.

## 5. Caminhos possíveis

1. **Grade de tela com parâmetros por material** (evolução do que existe): cada material escolhe a sua
   densidade, tamanho, proporção, rotação, orientação, espessura, preenchimento e quanto é letra ou
   superfície. Barato, sem refazer a geometria, muda em tempo real. **Escolhido para a etapa 2.**
2. **Letras na superfície** (no passo de luz, em espaço do objeto): grade presa à coisa — estável no
   movimento e na animação, orientada pela geometria, densidade por objeto. Mais caro e mais difícil;
   **etapa futura** (personagens e câmera).
3. **Letras como instâncias no mundo** (MultiMesh de quadradinhos, como a grama do ABYSS): para grama,
   folhas e respingos que precisam ser presos ao mundo e mexer com o vento. **Etapa de vegetação.**
4. **Modo gráfico**: a superfície com luz, sem letras, misturável com as letras (intensidade ASCII de 0 a
   100%). Entra já na etapa 2 por material; partículas convencionais na etapa de efeitos.

## 6. Plano em etapas

1. **Auditoria** (este documento).
2. **Fundamentos dos caracteres**: folha de letras nítida e maior (com traços, curvas e Unicode); tabela
   de materiais na placa de vídeo; por material: densidade da grade, tamanho, proporção, rotação,
   orientação (fixa, pela forma, sorteada), deslocamento, espessura, preenchimento, intensidade ASCII
   (ASCII, Unicode, gráfico e híbrido), saturação, contraste, luminosidade, destaque e silhueta;
   sementes fixas; o chão com menos ruído e controlável; Estúdio de Materiais com as seções novas e
   o antes/depois.
3. **Materiais avançados**: paletas e cores secundárias, movimento (ondulação, vento, água), reação a
   estações, temperatura e condições, tudo pelas caixinhas; biblioteca de materiais e de estilos;
   importar e exportar.
4. **Vegetação**: grama em instâncias presas ao mundo (traços, vento, passagem), árvores por partes
   (tronco, galhos, copa com volume), distribuição por máscaras.
5. **Terreno**: máscaras por altitude, inclinação, umidade, distância da água, regiões e biomas;
   caminhos, manchas, transições.
6. **Água e fenômenos**: modos da água por material (reflexo, profundidade, espuma, correnteza),
   cachoeiras e chuva com as ferramentas de efeitos (partículas convencionais e híbridas, com luz).
7. **Iluminação e atmosfera**: luz que ajuda a forma (lado iluminado × sombreado), sombras de contato,
   névoa por altura, exposição, temperatura, vinheta, paletas — por região, hora e acontecimento.
8. **Personagens e câmera**: letras presas à superfície (estáveis na animação), densidade por objeto,
   níveis de detalhe suaves, distância da câmera separada da grade.
9. **Hierarquia, presets e laboratório**: importância visual por classe, estilos prontos (ASCII clássico,
   cinematográfico, Unicode, híbrido, sombrio, minimalista, gráfico), a cena de laboratório para comparar
   técnicas com medidas de desempenho, e as qualidades baixa, média, alta e personalizada revistas.

O texto do pedido chegou cortado no item 23 ("3. Mat…"); a ordem acima segue o que veio e o resto do
documento.

## 7. Etapa 2 — feito (1.3.0)

- **Folha de letras nova** (`arte/glifos_sdf.png`, gerada por `ferramentas/glifos_sdf.py`): 128 letras
  (as 64 de antes no mesmo lugar + 64 Unicode: traços, curvas, pontos, símbolos e blocos), 64 × 128 cada,
  em campo de distância (SDF). A letra fica nítida em qualquer tamanho, gira, estica e engrossa sem
  serrilhar; de longe ela vira a média dela mesma (as versões menores já calculadas).
- **Tabela de materiais na placa de vídeo** (`Catalogo.tabela_representacao()`, 64 × 5): os 18 campos de
  `Catalogo.REPRESENTACAO` por material. O valor vem das regras durante o jogo (`Catalogo.por_cima`),
  senão do projeto, senão do pronto do material, senão do padrão.
- **Grade por material**: cada pixel usa a grade do seu próprio material (densidade); a letra é cortada
  pela silhueta verdadeira da coisa, não pela casa da grade.
- Por material: intensidade (ASCII, Unicode, híbrido, gráfico), densidade, tamanho, proporção, giro,
  direção (fixa, pela forma, sorteada), deslocamento e variação com semente fixa, espessura,
  preenchimento, saturação, contraste, luminosidade, destaque, silhueta; nos chãos, cobertura e vento.
- **Leitura da cena**: silhueta onde há um degrau de altura atrás (com luz real), o chão escurece em volta
  das coisas em pé (**Chão em volta**), um contorno escuro em volta de cada letra (**Contorno da letra**),
  o chão com menos letras e mais calmo, a grama que balança girando o traço (a letra não troca, então não
  pisca).
- **Estúdio de Materiais** com as seções Representação, Caracteres, Distribuição, Aparência, Iluminação e
  Avançado; comparar com o de antes (segurando); voltar ao padrão; os dois chãos editáveis.
- **Caixinha** "Mudar o jeito de um material" (`fx.jeito_material`): muda um campo durante o jogo; volta
  quando o jogo para.
- Conferido: fotos antes e depois (longe, meio, perto, herói, noite) em Forward+ e no modo de
  compatibilidade; os cenários seis e efeitos sem erro; 774 testes.
