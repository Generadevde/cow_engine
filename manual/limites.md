# O que ele não faz (e por quê)
> Os limites que ficam de propósito e o que fazer no lugar.
@grupo Limites
@ordem 1
@palavras limite, limitação, não consigo, não dá, impossível, falta, problema, por que não

## Limites de propósito
- **Sem código**: não há editor de script. Tudo é caixinha. Uma conta difícil vai em {caixinha:mat.formula}; uma lógica grande vira caixinha sua.
- **Tudo é desenhado em letras**: não há imagens, texturas ou modelos de fora. As peças são de cubinhos; as telas, de elementos e letras.
- **O chão é um mapa de alturas**: não há túnel dentro de um morro do terreno. Cavernas, pontes, ilhas e andares são peças com forma sólida ([[cavernas_pontes]]); porão é buraco cavado e coberto; masmorra grande é outro mundo.
- **Nada de sistema pronto que você não possa mudar**: vida, inventário, missão e árvore de habilidades são montados com ferramentas, não são caixas fechadas.

## Coisas que dependem do computador
- O jogo exportado é uma **pasta** (o jogo, o motor e o programa do Godot) que roda em outro computador do **mesmo sistema** (exportou no Linux, joga no Linux). Para um arquivo único, ou para outro sistema, precisa dos modelos de exportação do Godot.
- Os números de desempenho deste manual foram medidos numa máquina sem placa de vídeo nem placa de som: no seu computador o jogo deve ser mais rápido, mas meça lá (F4).
- O som não pôde ser ouvido onde ele foi feito: os testes conferem os números, o gosto é seu.

## Limites conhecidos
- Uma regra parada num "Esperar" não continua depois de carregar um save, nem quando a coisa dormiu no mundo aberto.
- Caixinha é interpretada (mais lenta que código): mundos grandes pedem "A cada" em vez de "A cada quadro", "Longe do jogador" e mentes que pensam com menos frequência.
- No mundo aberto, uma regra de gerar só enxerga 2 m da região vizinha.

Achou outra coisa que não dá para fazer? Isso é uma falha do Studio, não sua: anote o que tentou fazer.
