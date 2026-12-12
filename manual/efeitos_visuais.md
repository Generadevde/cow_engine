# Efeitos visuais
> Fogo, fumaça, magia, chuva, explosão: camadas de letras que nascem, mudam e somem.
@grupo Objetivos
@ordem 14
@palavras efeito, partícula, particula, fogo, fumaça, fumaca, magia, faísca, explosão, chuva, neve, cachoeira, névoa, vagalume, folhas, poeira, vento, cor da cena, aura, brilho, luz, respingo, quicar, bater no chão, traço, traços, riscos, chuva em traços, distorção, distorcao, onda de choque, calor, portal, lente, tremor

## Fazer um efeito
1. {abrir:Efeitos} › **+ Efeito novo**. Comece do **Vazio** (uma camada simples, para fazer do zero) ou de um pronto (fogo, fumaça, faíscas, magia, chuva, explosão, cachoeira, neve, névoa rasteira, folhas ao vento, vagalumes, poeira) e mude.
2. Um efeito tem **camadas** (+ Camada). Em cada uma:
  - **Onde nascem**: ponto, disco, anel, bola, área;
  - **Quantas e quanto vivem**;
  - **Aparência ao longo da vida**: letras e cores do começo ao fim, tamanho e brilho;
  - **Movimento**: sobe, vento, espalha, peso, gira, puxa ao meio;
  - **Quando**: começa, para, cresce (linha do tempo);
  - **No chão**: passa direto, para (fica no chão), quica (com **Quique**) ou some. **Ao bater, solta** outra camada do mesmo efeito, **Quantas** por letra: o respingo da chuva, a faísca da bala, o sangue que espirra.
3. A prévia mostra na hora; **↻ De novo** recomeça.

## Traços em vez de letras
Em **Aparência ao longo da vida**, **Desenho: traços (riscos)** troca as letras da camada por riscos finos que seguem o caminho de cada partícula: chuva de verdade, faísca riscando, estrela cadente.
- **Comprimento**: quantos segundos do caminho o risco mostra (quem anda mais rápido fica com risco mais comprido).
- **Grossura**: em pixels da tela, igual de perto e de longe.
- As **cores** continuam as da camada; o **brilho** deixa o risco mais forte ou mais apagado. O rabo do risco é mais fino e mais apagado que a ponta.
- O pronto **Chuva em traços** já vem assim (com respingo de letras no chão). Para o clima chover com ele: Mundo › Céu e clima › **Chuva** › **Efeito**.
- Funciona em letras e em formas (o risco não ganha sombra nem luz das lâmpadas: tem a cor que você deu).

![Chuva em traços](img/chuva_tracos.png)

O chão de quem bate é o terreno ou o alto de uma peça com forma sólida (piso, ponte, telhado de cubinhos): a chuva para no telhado e não entra na casa.

## Distorcer a tela
Ondula o que está atrás: **onda de choque** (anel que cresce), **calor** (o ar tremendo em cima do fogo), **redemoinho** (portal), **lente** (aumenta no meio) e **tremor**.
- No efeito: **Distorce a tela**, com **Raio (m)** e **Força**. Fica junto do efeito e acaba com ele (a **Explosão** pronta já vem com onda de choque).
- Por regra: {caixinha:fx.distorcer} (num ponto ou seguindo uma coisa, por X segundos) e {caixinha:fx.parar_distorcao}.
- No máximo 8 ao mesmo tempo.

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

## O ar, o vento e a cor da cena
- {caixinha:fx.vento} e {caixinha:fx.vento_lugar}: o vento balança o capim (com rajadas que atravessam o campo), as folhas e os panos. Biomas e climas também têm vento.
- {caixinha:fx.cor_cena} e {caixinha:fx.cor_cena_lugar}: a cor da cena como num filme (exposição, temperatura, saturação, contraste, vinheta, névoa baixa), aos poucos.
- {caixinha:fx.jeito_material} e {caixinha:fx.voltar_material}: muda o jeito de um material para todo mundo, na hora ou aos poucos (a floresta perde a cor, a pedra esquenta e brilha).
