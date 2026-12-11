# Espaço Materiais
> Materiais (quais letras e como reagem à luz) e cores do projeto.
@grupo Ferramentas
@ordem 2
@espaco Materiais
@palavras materiais, material, letras, cor, cores, tinta, paleta, metal, brilho, transparente, unicode, híbrido, gráfico, densidade, saturação, contraste, silhueta, chão, grama, terra

**Material = quais letras e como reage à luz. A cor vem da tinta.**

## Materiais
- **+ Material novo** (até 59 materiais seus, além dos prontos) ou mude um pronto (**Voltar ao original** desfaz a mudança).
- **Comparar com o de antes**: segure apertado para ver o material como estava quando você o abriu. **Padrão** volta o jeito das letras ao padrão deste material.
- A prévia mostra bola, cubo e coluna em letras, com a **Hora** mudando a luz.

O inspetor tem seções (as que você fechar ficam fechadas):
- **Representação**: **ASCII** (letras do teclado), **Unicode** (pontos, curvas, traços, blocos), **Híbrido** (a superfície com luz e as letras juntas) ou **Gráfico** (só a superfície). "Letras ↔ superfície" é o meio-termo exato. **Destaque** deixa o material mais forte ou mais calmo que o resto da cena.
- **Caracteres**: as 7 letras da sombra para a luz (com conjuntos prontos e **Escolher letras**, com as 128 por grupo), espessura, tamanho, largura, **direção** (fixa, seguindo a forma, ou sorteada) e giro.
- **Distribuição**: densidade (letras menores e mais juntas neste material), deslocamento, variação de tamanho, fundo da casa e semente (outro sorteio, sempre o mesmo).
- **Aparência**: saturação, contraste, luminosidade, **silhueta** (o traço na beira quando há um degrau atrás) e força das letras.
- **Iluminação**: liso ↔ áspero, metálico, **brilha sozinho**, transparente.

**Chão de terra** e **Chão de grama** (no fim da lista de materiais) são as letras soltas do terreno: cobertura (quantas casas têm letra), vento (a grama balança), destaque e o resto. Chão calmo = o que está em cima dele aparece.

A grade da cena inteira (letras por metro, menor e maior letra, **Chão em volta** e **Contorno da letra**) fica em Mundo › **Letras e zoom…**.

## Cores
**+ Cor nova** (até 64 cores no total). A cor vale em todas as peças pintadas com ela, no mundo e no jogo.

## No jogo
{caixinha:jog.material}: na aparência de uma coisa, um material passa a ser desenhado como outro (pedra que esquenta, armadura que brilha).

{caixinha:fx.jeito_material}: muda o jeito de um material para todo mundo (a floresta amaldiçoada perde a cor, a grama para de balançar). Volta ao normal quando o jogo para.

## Avançado
Os materiais e as cores ficam no `projeto.cow.json`. A biblioteca leva materiais de um projeto para outro (eles não ganham outro nome: ficam ou trocam).
