# Espaço Mundo
> Escolher, esculpir, pintar, pôr coisas, pincéis, carimbos, construir, regiões, gerar, biomas, camadas e vistas.
@grupo Ferramentas
@ordem 6
@espaco Mundo
@palavras prefab, carimbo ligado, cópias, o que tem no mundo, lista do mundo, hierarquia, procurar entidade, mundo, editor de mundo, mapa, terreno, ferramentas, camadas, vista, regras do chão, máscaras, estilo, cor da cena, vento, molhado, qualidade

## Mundos
O seletor em cima à esquerda escolhe o mundo; **+ Mundo** cria outro; **Começa aqui** marca o do começo. Com nada escolhido, à direita: o nome, quantas coisas há, **TAMANHO DO CHÃO** e **Fazer este mundo aberto**.

## Onde fica cada coisa
- **À esquerda**: as ferramentas, **O que tem no mundo** (a lista, por modelo) e **Camadas**.
- **À direita, no Inspetor**: as opções da ferramenta escolhida (tipo de chão, tamanho, força, Mais), **Ver** (dobrável) e o que está escolhido.

## As ferramentas
- **Escolher e mover** (R gira, Delete apaga, F vai até ela) e **Selecionar área** (copiar, mover, apagar, trocar o modelo, mexer no chão da área, **Virar carimbo**).
- **Esculpir**: subir, descer, alisar, nivelar, ruído, erosão (botão direito faz o contrário; Shift alisa). Montanha: Subir, depois Ruído e Erosão. Ravina: Descer com pincel fino (pode ser funda e de paredes retas). O chão tem uma altura em cada ponto: não dobra por cima de si mesmo.
- **Rocha escavável** (em Esculpir): cave cavernas e túneis, encha arcos e paredes, pinte a pedra. Para começar: Selecionar área › **Virar rocha escavável**. Veja [[rocha]].
- **Pintar o chão**: a divisa entre dois chãos fica ondulada (Mais › "Beira ondulada entre chãos" desliga). Os tipos de chão (grama, terra, areia, pedra, água, grama escura, neve, lama, cinzas, musgo e chão mágico) e, com Água, os líquidos (ondas, correnteza, reflexo, brilho, **Fundo**: o raso claro e o meio escuro). À direita, **Pintar por regras**: cada regra pinta um chão onde a altura, a inclinação, a distância até a água, as **manchas**, o bioma e "só sobre" batem, com a borda sorteada; conjuntos prontos (Natural, Seco, Encostas de pedra) e **Aplicar no mundo todo**. Na geração, a caixinha {caixinha:ter.pintar_regras} faz o mesmo.
- **Capim** (em Pintar): a altura do capim de traços em cada lugar: mais alto, mais baixo, cortar, altura certa, normal. Veja "Capim vivo" em [[f_materiais]].
- **Pôr uma coisa**: o modelo escolhido à direita (☆ favoritos, usados há pouco, Procurar…); em cima de pontes e pisos, fica lá em cima. **Encaixar** para construção modular. "Girar ao acaso".
- **Pincel de coisas**: os seus pincéis (o que espalha, densidade, distância, onde pode, **em grupos** — bosques e clareiras —, **perto ou longe da água**, semente).
- **Carimbos**: põe um carimbo, com giro, tamanho, chão junto e variações. As cópias ficam **ligadas** ao carimbo (como o prefab de outros motores), veja abaixo.
- **Construir**: sala, parede, piso, telhado, porta, janela, escada, andares. Veja [[casa]].
- **Regiões**, **Gerar**, **Biomas**. Veja [[geracao]].
- **Apagar**.

## Vistas e ajuda
No Inspetor, **Ver**: **Letras** ou **Formas** (formas lisas para enxergar melhor), **Hora**, **Vista** (isométrica, de cima, de lado, perspectiva), **Mostrar o que bloqueia**, **Letras e zoom…**:
- letras por metro, menor e maior letra, mais perto e mais longe;
- **Mais**: suavidade, **Letras do mesmo tamanho na tela** (o zoom não muda o tamanho da letra) e o tamanho, **Destaque do jogador**, **Passagem entre chãos**, **Chão em volta**, **Contorno da letra**, a qualidade (Baixa, Média, Alta, Personalizada) e **Escolher para esta máquina** (mede e fica com a melhor que segura 60 quadros por segundo);
- **Estilo da cena**: ASCII clássico, ASCII tridimensional, ASCII cinematográfico, Unicode artístico, Híbrido natural, Sombrio, Minimalista, Gráfico convencional, Fantástico e colorido, Medieval, Futurista, Pós-apocalíptico e Sobrenatural (um clique; Ctrl + Z desfaz). **Guardar este estilo…** põe o seu na biblioteca (Documentos/Cow Studio/biblioteca/estilos.json), para outros projetos ou para mandar para alguém;
- **Luz e cor da cena**: exposição, temperatura, brilho em volta das luzes, saturação, contraste, vinheta, **cor da hora** (quente no nascer e no pôr do sol), **luz de preenchimento** (o lado na sombra não some) e **sombras coloridas**;
- **Câmera do jogo**: inclinação, perspectiva e campo de visão (a caixinha {caixinha:jog.camera_angulo} muda durante o jogo, aos poucos). Em "Mais", **Resolução dinâmica**: quando pesa, a luz é calculada numa tela menor e volta sozinha. A caixinha {caixinha:fx.grade_letras} muda a grade das letras durante o jogo.

## Biomas e climas
Cada bioma e cada clima têm luz, névoa, efeito no ar, **vento** e **Cor da cena** (exposição, temperatura, saturação, contraste, vinheta, névoa baixa). O clima tem também **Molhado**: o chão escurece e a água ganha os anéis das gotas.

## Carimbo ligado (prefab)
Quem vem da Godot ou da Unity: o carimbo é a "cena" ou o "prefab"; o pincel de coisas espalha vários modelos variados (uma floresta de três árvores diferentes).

Cada cópia posta com **Carimbos** lembra de que carimbo veio. Para mudar todas de uma vez:
1. Mexa numa cópia: mova, gire, apague coisas. O que você põe com **Pôr uma coisa** dentro do contorno dela passa a fazer parte dela.
2. Escolha uma coisa dessa cópia: no inspetor, **Carimbo ligado** › **Mandar esta cópia para o carimbo**. O carimbo fica igual a ela e as outras cópias do mundo se refazem (cada uma no lugar, giro e tamanho dela).
- **Desfazer o que mudei nesta cópia**: volta esta cópia ao carimbo.
- **Soltar só esta coisa** ou **Soltar a cópia toda**: fica como está e não muda mais com o carimbo.
- Uma coisa que já estava ali (solta) dentro do contorno: **Fazer parte desta cópia**.
- No painel do carimbo: quantas cópias há e **Refazer todas as cópias** (depois de mudar as variações).
- O que faltou numa cópia por "Faltar" continua no carimbo. O chão levado junto não se refaz. Ctrl + Z desfaz no mundo; o carimbo guardado não volta junto.

## O que tem no mundo
Na coluna das ferramentas, embaixo: **O que tem no mundo** lista tudo o que está neste mundo, por modelo, com quantos ("Pinheiro (21)"). **Procurar** acha pelo nome ou pelo modelo. Clique numa coisa: ela fica escolhida (o inspetor abre à direita) e a vista vai até ela. No mundo aberto, a lista mostra as regiões carregadas no editor.

## Camadas
Terreno, Vegetação, Construções, Objetos, Criaturas, Efeitos, Regiões e as suas: esconder ou travar.

Desfazer: Ctrl + Z (andar a janela do mundo aberto não desfaz).
