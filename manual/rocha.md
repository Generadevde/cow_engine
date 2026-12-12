# Cavar cavernas e túneis (rocha escavável)
> O morro vira rocha de cubinhos que dá para cavar, encher e pintar direto no Mundo: cavernas, túneis, arcos e paredes que dobram por cima.
@grupo Objetivos
@ordem 20
@palavras rocha, escavável, escavar, cavar, caverna, túnel, arco, gruta, mina, ravina, penhasco, encher, voxel, dentro do morro, montanha, minerar, picareta, minério, veio, ouro, explosão, cavar no jogo

O chão do mundo é um mapa de alturas: cada ponto tem um chão só, então ele faz morro, vale e ravina, mas não tem "dentro". A **rocha escavável** tem: é pedra de cubinhos de 50 cm, em pedaços de 8 × 8 m, junto do chão.

![A boca de um túnel cavado num morro](img/rocha_tunel.png)

## 1. Virar rocha
1. {abrir:Mundo} › **Esculpir**: faça o morro (Subir, Ruído, Erosão).
2. **Selecionar área**: arraste em volta do morro todo, com um pouco de chão em volta.
3. **Virar rocha escavável**. Cada coluna vira pedra até a altura do chão, com a cor do chão por cima (grama, terra, areia, neve), terra embaixo da grama e pedra no fundo. O que estava em cima fica em cima.

## 2. Cavar, encher e pintar
{abrir:Mundo} › **Esculpir** › **Rocha escavável**:
- **Cavar** (botão esquerdo): tira pedra numa bola em volta do mouse. Arraste para fazer um túnel.
- **Encher**: põe pedra (arcos, pontes de pedra, paredes que dobram por cima). Em cima do chão liso, nasce pedra nova ali.
- **Pintar**: troca a cor da pedra que existe (veios, musgo, neve).
- O **botão direito** faz o contrário (cavar ↔ encher). **Tamanho** (ou [ e ]) é o raio da bola; o material escolhe a pedra.
- **Superfície** (à direita): **Cubinhos**, **Lisa** ou **Bem lisa**, para toda a rocha do mundo. Lisa fica natural, sem cara de blocos.
- Ctrl + Z desfaz cada traço.

## No jogo
- Quem anda **entra** na caverna, **sobe** em cima da rocha e bate nas paredes; pulando, bate a cabeça no teto.
- Quando o jogador entra, o **teto some** em volta dele, para dar para ver. Dentro é escuro: um lampião ou uma tocha ajudam.

## Cavar durante o jogo (minerar)
Três caixinhas, em {abrir:Lógica} › Terreno:
- **Cavar a rocha** (ponto, raio): tira pedra numa bola. Diz **cubinhos** (quantos saíram), **material**, **cor** e **quantos desse**.
- **Pôr pedra** (ponto, raio, pedra): enche uma bola (muro de pedra, tapar buraco, magia de terra). No chão liso, nasce pedra nova.
- **Tem rocha?** (ponto): se tem pedra ali, e qual (para saber se vai acertar minério).

O **ponto** é como a "posicao": y é a altura acima do chão. Uma picareta que cava na frente, na altura do peito:

**Ao apertar tecla** (C) → **Cavar a rocha**, com o ponto assim:
- **Posição de** (eu) → **Andar a partir de** (direção: **Para onde olha**, distância 0,9)
- → **Andar a partir de** de novo (direção: **Ponto** 0, 1, 0; distância 1)
- raio 1

Para cavar embaixo dos pés, use a distância −0,35 para baixo. Quem está de pé desce junto quando o chão some.

**Minério**: no editor, pinte veios dentro do morro (**Pintar** com **Veio de ouro**, **Veio de ferro**, **Carvão** ou **Cristal**). Quando a bola acerta um veio, **material** diz o nome dele (mesmo que a maior parte da bola seja pedra) e **quantos desse** diz quantos cubinhos dele saíram. Sem veio, diz a pedra mais comum (Pedra, Terra, Grama).

Exemplo: **Cavar a rocha** → **Se** material = "Veio de ouro" → **Guardar item** Ouro (quantidade: quantos desse ÷ 4).

![O herói cavou um poço no alto do morro; o amarelo na encosta é o veio de ouro aparecendo](img/rocha_minerar.png)

- O que se cava no jogo **vale só na partida**: o projeto não muda, e Jogar de novo começa com o morro inteiro.
- O **save** guarda os buracos: carregou, eles estão lá.
- Cada vez que cava, aquele pedaço de 8 m é refeito; uma picareta a cada meio segundo vai bem. Muitas bolas grandes no mesmo quadro (uma chuva de explosões) podem dar um tranco.

## Bom saber
- A camada de baixo de cada pedaço não se cava: ela segura a rocha no lugar e fica enterrada.
- Perto da beirada da área o chão do mapa fica como estava, para a rocha encostar nele sem degrau: marque a área com folga.
- Cada pedaço é uma peça (`rocha_<mundo>_<i>_<j>`), que não aparece em Peças: ela é do Mundo.
- Só pedra, sem modelo: para uma caverna com regras (porta secreta, desabamento), use peças com colisão pela forma ([[cavernas_pontes]]).
