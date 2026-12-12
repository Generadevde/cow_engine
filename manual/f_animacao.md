# Espaço Animação
> Esqueleto (partes, pontos de giro, encaixes) e Movimento (linha do tempo, quadros-chave, faixas, marcas, tocar sozinho).
@grupo Ferramentas
@ordem 4
@espaco Animação
@palavras animação, animacao, esqueleto, osso, parte, quadro-chave, keyframe, linha do tempo, encaixe, marca

## Esqueleto
- Escolha a **Peça** e **Criar esqueleto**. **+ Parte nova** (nome, **Presa a**, **Ponto de giro**), **Apagar parte**.
- Pinte os cubinhos de cada parte na prévia; o resto fica no corpo. Ctrl + Z desfaz.
- **Espelhar para o outro lado**.
- **◇ Encaixe**: um lugar numa parte para prender outra peça (espada na mão). Encaixes chamados "conexão..." são pontos de conexão para a construção modular.

## Movimento
- **+ Animação nova**, **Duplicar**, **Apagar**. Velocidade, camada e transição.
- **Faixas** por parte e canal (giro, posição, tamanho, material, cor, visível) ou por **Propriedades da entidade** (luz, tamanho...). **+ Faixa**.
- Quadros-chave (◆): mexer na parte marca no tempo atual. **Curva até a próxima** (suave, linear, entrada, saída, salto, elástico, quique). **Apagar chave**.
- Faixas em onda, **fórmula** ou **caixinha** (+ Caixinha de animação nova).
- **+ Marca aqui**: vira o evento {caixinha:ev.marca}.
- **Copiar pose**, **Colar pose**. **Junto com**: outra animação ao mesmo tempo na prévia. **Velocidade da prévia**.

## Tocar sozinho no jogo
Escolha um modelo e diga quando cada animação toca (andando, parado, no ar, no chão, uma propriedade compara). Vale a primeira regra que bater; uma animação pedida pela lógica na mesma camada tem a vez até acabar.

Caixinhas: {caixinha:anim.tocar}, {caixinha:anim.parar}, {caixinha:anim.tocando}, {caixinha:anim.velocidade}, {caixinha:anim.tempo}, {caixinha:anim.mexer}, {caixinha:anim.soltar}, {caixinha:ev.fim_animacao}. Veja [[personagem]].

**Câmera da prévia** (Animação, Efeitos e Materiais): botão direito gira em volta, para os lados e por cima ou por baixo; botão do meio ou Shift + direito arrasta; a roda aproxima. Na Animação, **⟲ Câmera** (ou F) volta a ver a peça inteira.
