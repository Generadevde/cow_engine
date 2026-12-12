# Espaço Materiais
> Materiais (quais letras e como reagem à luz) e cores do projeto.
@grupo Ferramentas
@ordem 2
@espaco Materiais
@palavras fios, pelo, cabelo, barba, juba, crina, pelagem, cabelo de traços, pelo de traços, capim de traços, capim alto, folhas de capim, grama em pé, materiais, material, letras, cor, cores, tinta, paleta, metal, brilho, transparente, unicode, híbrido, gráfico, densidade, saturação, contraste, silhueta, chão, grama, terra, jeitos, biblioteca, exportar, importar, segunda cor, musgo, ferrugem, ondulação, cintilar, agitação, correnteza, lava, laboratório, flores

**Material = quais letras e como reage à luz. A cor vem da tinta.**

## Materiais
- **+ Material novo** (até 59 materiais seus, além dos prontos) ou mude um pronto (**Voltar ao original** desfaz a mudança).
- **Comparar com o de antes**: segure apertado para ver o material como estava quando você o abriu. **Padrão** volta o jeito das letras ao padrão deste material.
- **Jeitos prontos e biblioteca**: um clique aplica um jeito (Folhagem viva, Pedra com musgo, Blocos, Metal polido, Ferrugem, Tecido macio, Pano ao vento, Brasa, Energia mágica, Lava, Água caindo, Cristal, Desenho a traço, Fantasma, Híbrido, Gráfico). **Guardar este jeito…** põe o jeito na sua biblioteca (Documentos/Cow Studio/biblioteca), para outros materiais e projetos. **Exportar material** guarda um pacote; **Importar…** abre a biblioteca.
- **Prévia**: em bola, cubo e coluna; no chão; ou numa **peça do projeto** (com o material escolhido no lugar dos dela).
- **Laboratório** (embaixo da prévia): uma cena de teste com todos os materiais, árvores, pedras, uma casa, um lago com cachoeira, capim com caminho, fogo, luzes, névoa e folhas, e um personagem do projeto (**Andar** faz ele andar; **Girar a câmera** dá a volta). Compara **Como está**, **ASCII simples**, **Híbrido**, **Gráfico (convencional)** e **Formas**, e mostra o tempo por quadro, chamadas, objetos, triângulos, vídeo e memória. Não muda o projeto.
- A prévia mostra bola, cubo e coluna em letras, com a **Hora** mudando a luz.

O inspetor tem seções (as que você fechar ficam fechadas):
- **Representação**: **ASCII** (letras do teclado), **Unicode** (pontos, curvas, traços, blocos), **Híbrido** (a superfície com luz e as letras juntas) ou **Gráfico** (só a superfície). "Letras ↔ superfície" é o meio-termo exato. **Destaque** deixa o material mais forte ou mais calmo que o resto da cena.
- **Caracteres**: as 7 letras da sombra para a luz (com conjuntos prontos e **Escolher letras**, com as 128 por grupo), espessura, tamanho, largura, **direção** (fixa, seguindo a forma, ou sorteada) e giro.
- **Distribuição**: densidade (letras menores e mais juntas neste material), deslocamento, variação de tamanho, fundo da casa e semente (outro sorteio, sempre o mesmo).
- **Aparência**: saturação, contraste, luminosidade, **segunda cor** (em manchas, sorteada, na luz ou na sombra: musgo, ferrugem, folhas amarelas), **silhueta** (o traço na beira quando há um degrau atrás) e força das letras.
- **Movimento**: cintilar, **ondulação** (folhas, pano; mais com o vento), **agitação** (a letra troca: fogo, energia) e **correnteza** com a direção (lava, energia, cachoeira).
- **Iluminação**: **influência da luz** (0 = chapado, sem sombra: placa, runa), liso ↔ áspero, metálico, **brilha sozinho**, transparente.

**Chão de terra** e **Chão de grama** (no fim da lista de materiais) são as letras soltas do terreno: cobertura (quantas casas têm letra), **em grupos** (tufos e clareiras), balanço no vento, **flores** (no meio do capim), a segunda cor em manchas (grama seca), destaque e o resto. Chão calmo = o que está em cima dele aparece. Quem anda no capim amassa os traços em volta.

**Capim de traços** (no Chão de grama): em vez de letras no chão, folhas de capim **em pé**, desenhadas como traços finos com um quadradinho na ponta, com altura de verdade. Elas cobrem o pé de quem anda no meio, balançam com o vento (rajadas que atravessam o campo) e deitam em volta de quem passa. Ajuste **Capim de traços** (0 desliga; mais = mais folhas), **Altura do capim** (em metros), **Grossura do traço** (em pixels) e **Ponta da folha**. O jeito pronto **Capim de traços** liga tudo de uma vez. A grama escura sai mais alta, o musgo baixinho; terra, areia, pedra, água e caminhos ficam sem capim, e embaixo de casas e pedras grandes ele não cresce. Só aparece perto do que a câmera olha (o resto não pesa).

![Capim de traços no mundo de exemplo](img/capim_tracos.png)

**Capim vivo**: cada pedaço do chão tem a sua altura de capim.
- No Mundo, a ferramenta **Capim** (em Pintar): **Mais alto**, **Mais baixo**, **Cortar** (caminho, clareira, gramado aparado), **Altura certa** (1 = a normal; 2 = o dobro) e **Normal**. Botão direito faz o contrário. Se o capim de traços estiver desligado, ela tem um botão para ligar.
- No jogo, as caixinhas {caixinha:ter.mudar_capim} (crescer, encurtar, cortar, altura exata, queimar, voltar ao normal; com raio grande, o mundo todo) e {caixinha:ter.capim} (a altura num ponto, em metros, e se tem capim). Exemplos:
  - **A cada novo dia** → **Mudar o capim** (Crescer, 0,1, raio 999): o capim cresce sozinho.
  - **Ao apertar tecla** (F, a foice) → **Mudar o capim** (Cortar, em volta do herói, raio 1,5) → **Guardar item** Palha.
  - Fogo: **Mudar o capim** (Queimar) corta e deixa cinzas no lugar da grama.
- O que mudou fica no save.

![Um caminho cortado no capim com a ferramenta Capim](img/capim_vivo.png)

**Fios (pelo, cabelo)**: em qualquer material que não é chão, a seção **Fios** faz nascer fios finos em traços da superfície das peças pintadas com ele: pelo de bicho, cabelo, barba, juba, crina, musgo. Os fios andam junto com a peça e com as partes que a animação mexe (o cabelo vai com a cabeça).
- **Fios**: 0 desliga; mais = mais fios (1 = um a cada 2 x 2 cm).
- **Comprimento dos fios** (metros; cada fio sorteia entre 70% e 130%), **Grossura** (pixels da tela), **Ponta fina** (afinar até a ponta), **Cair** (0 = sai reto, eriçado; 1 = cai como cabelo comprido) e **Bagunça** (cada fio torto para um lado; 0 = penteado).
- Jeitos prontos: **Pelo de traços** (curto) e **Cabelo de traços** (comprido, caindo).
- Para só o cabelo ter fios, pinte o cabelo com um material só dele (Pelo, por exemplo) e ligue os fios nesse material.
- Aparecem no Mundo, na Animação e no jogo (no editor de Peças a peça fica sem fios, para você ver os cubinhos). Peça grande demais fica com fios mais ralos, para não pesar. Mudar os números refaz as peças na hora.

![Fios ligados e desligados no mesmo personagem](img/fios.png)

A grade da cena inteira (letras por metro, menor e maior letra, **Chão em volta** e **Contorno da letra**) fica em Mundo › **Letras e zoom…**.

## Cores
**+ Cor nova** (até 64 cores no total). A cor vale em todas as peças pintadas com ela, no mundo e no jogo.

## No jogo
{caixinha:jog.material}: na aparência de uma coisa, um material passa a ser desenhado como outro (pedra que esquenta, armadura que brilha).

{caixinha:fx.jeito_material}: muda o jeito de um material para todo mundo (a floresta amaldiçoada perde a cor, a grama para de balançar). Volta ao normal quando o jogo para.

## Avançado
Os materiais e as cores ficam no `projeto.cow.json`. A biblioteca leva materiais de um projeto para outro (eles não ganham outro nome: ficam ou trocam).
