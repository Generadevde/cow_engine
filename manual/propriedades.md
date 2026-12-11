# Propriedades especiais
> Os nomes de propriedade que o motor entende sozinho (posição, giro, física, luz, colisão...).
@grupo Referência
@ordem 1
@palavras propriedade, propriedades, especiais, posicao, giro, tamanho, luz, efeito, som, gravidade, massa, atrito, solido, forma_solida, altura_corpo

As propriedades são suas: `vida`, `fome`, `ouro` não significam nada para o motor até uma regra usar. Mas alguns nomes o motor lê sozinho. Use estes nomes (sem acento, como aqui) quando quiser o efeito.

## Lugar e forma
- `posicao`: onde a coisa está (x, altura, z). A altura é **acima do chão do terreno** naquele ponto (em cima de uma ponte, é a altura da ponte).
- `giro`: para onde ela olha, em graus. "Mover" e "Ir até" mudam sozinhos.
- `tamanho`: 1 é o tamanho da peça; 2 é o dobro.
- `aparencia`: a peça que desenha a coisa (muda com {caixinha:jog.aparencia}).
- `camada`: a camada do editor de mundo (Vegetação, Criaturas...).

## Luz, efeito e som
- `luz`: a coisa ilumina em volta (força; a fogueira do exemplo tem 2,6).
- `efeito`: um efeito do espaço Efeitos preso na coisa.
- `som`: um som do espaço Som tocando sem parar na coisa.
- `troca_material`: materiais trocados na aparência ({caixinha:jog.material}).
- `equipar`: as peças presas nos encaixes ({caixinha:fx.equipar}).

## Física (no modelo, "Dar corpo físico")
- `velocidade`: para onde e quão rápido está indo (metros por segundo).
- `gravidade`: o quanto puxa para baixo (sem ela não cai; 0 para voar).
- `massa`: impulsos e empurrões dividem por ela.
- `atrito`: freia no chão. `arrasto`: freia no ar.
- `quica`: 0 não quica; 1 quica tudo. Vale também quando um corpo bate no outro.
- `giro_vel`: quanto está girando (graus por segundo); o atrito freia. {caixinha:fis.girar} dá um giro.
- `rola`: rola pelo chão quando anda (o barril); a coisa vai tombando, guardado em `tombo` (graus).
- `raio`: o tamanho do corpo para encostar e acertar.

## Colisão (no modelo, "Colisão")
- `solido`: segura quem anda (um cilindro). As paredes e portas fechadas já são.
- `raio_solido`: o raio desse cilindro (0,5 se não tiver).
- `forma_solida`: colisão pela forma dos cubinhos: sobe em cima, passa por baixo, entra. Veja [[cavernas_pontes]]. Com `massa` e `gravidade`, as coisas se empilham (caixas umas sobre as outras), a pilha desmorona quando tiram a de baixo e um corpo empurra o outro.
- `altura_corpo`: a altura de quem anda (1,7 se não tiver): passa debaixo do que for mais alto que isso.

## Projéteis (o "Lançar" põe sozinho)
- `acerta`, `atravessa`, `alcance`, `dono`.

## Construção (as partes da ferramenta Construir)
- `comprimento`, `altura`, `espessura`, `largura`, `fundo`, `inclinacao`, `aberturas`, `aberta` (a porta).

## Outros
- `estado`: o estado de agora ({caixinha:ctl.mudar_estado}, e o comportamento da mente).
- O nome da coisa (o "nome" no mundo) é usado por "A entidade com o nome...", conversas e missões.
