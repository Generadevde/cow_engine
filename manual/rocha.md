# Cavar cavernas e túneis (rocha escavável)
> O morro vira rocha de cubinhos que dá para cavar, encher e pintar direto no Mundo: cavernas, túneis, arcos e paredes que dobram por cima.
@grupo Objetivos
@ordem 20
@palavras rocha, escavável, escavar, cavar, caverna, túnel, arco, gruta, mina, ravina, penhasco, encher, voxel, dentro do morro, montanha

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

## Bom saber
- A camada de baixo de cada pedaço não se cava: ela segura a rocha no lugar e fica enterrada.
- Perto da beirada da área o chão do mapa fica como estava, para a rocha encostar nele sem degrau: marque a área com folga.
- Cada pedaço é uma peça (`rocha_<mundo>_<i>_<j>`), que não aparece em Peças: ela é do Mundo.
- Só pedra, sem modelo: para uma caverna com regras (porta secreta, desabamento), use peças com colisão pela forma ([[cavernas_pontes]]).
