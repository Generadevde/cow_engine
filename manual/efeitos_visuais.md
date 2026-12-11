# Efeitos visuais
> Fogo, fumaça, magia, chuva, explosão: camadas de letras que nascem, mudam e somem.
@grupo Objetivos
@ordem 14
@palavras efeito, partícula, particula, fogo, fumaça, fumaca, magia, faísca, explosão, chuva, neve, aura, brilho, luz

## Fazer um efeito
1. {abrir:Efeitos} › **+ Efeito novo**. Comece de um pronto (fogo, fumaça, faíscas, magia, chuva, explosão) e mude.
2. Um efeito tem **camadas** (+ Camada). Em cada uma:
  - **Onde nascem**: ponto, disco, anel, bola, área;
  - **Quantas e quanto vivem**;
  - **Aparência ao longo da vida**: letras e cores do começo ao fim, tamanho e brilho;
  - **Movimento**: sobe, vento, espalha, peso, gira, puxa ao meio;
  - **Quando**: começa, para, cresce (linha do tempo).
3. A prévia mostra na hora; **↻ De novo** recomeça.

## Usar no jogo
- Sempre numa coisa: a propriedade `efeito` do modelo (a fogueira do exemplo tem fogo).
- Por regra: {caixinha:fx.mostrar} (uma vez, num ponto ou numa coisa, podendo seguir) e {caixinha:fx.prender}.
- No poder ([[habilidade]]): efeito ao usar e no acerto.
- Numa tela: o elemento **Efeito (partículas)**.
- No ar em volta da câmera (folhas, neve, vaga-lumes): em "Luz e ar" do bioma ou do clima ([[geracao]]).

O efeito ilumina em volta (com a luz de verdade) e é desenhado em letras, como o resto.

## Outras coisas que parecem efeito
- {caixinha:jog.material}: a pedra que esquenta, a armadura que brilha (um material desenhado como outro).
- {caixinha:fx.luz_ar}: a cor da luz e a névoa por um tempo (o céu fica vermelho no chefe).
- {caixinha:jog.tremer}: tremer a câmera.

## Avançado: limites
No máximo 2500 letras por efeito e 200 efeitos soltos ao mesmo tempo; o painel avisa quando um efeito passa de 1500 letras. Muitos efeitos grandes juntos pesam.
