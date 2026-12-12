# Construir uma casa
> Paredes, piso, portas, janelas, telhado, escada e andares; peças modulares que encaixam.
@grupo Objetivos
@ordem 3
@palavras casa, construção, construir, parede, porta, janela, telhado, piso, andar, sobrado, escada, vila, cidade, interior

## Construir no Mundo
1. {abrir:Mundo} › **Construir**.
2. **Sala**: arraste um retângulo e saem o piso e as quatro paredes. **Parede** vai de uma ponta à outra; **Piso** e **Telhado** (duas águas, em cima das paredes do andar).
3. **Porta** e **Janela**: clique numa parede: abre o buraco e põe a porta ou a janela.
4. **Escada**: vai até o próximo andar (R gira).
5. À direita: pé-direito, espessura, inclinação do telhado, grade de encaixe, nivelar o chão embaixo, material e cor.

## Andares
- **Andar** (à esquerda): 0 = térreo, 1 = primeiro andar, −1 = subsolo. Marque "Ver só até este andar" para trabalhar num de cada vez.
- O piso do andar de cima segura quem anda, e a escada sobe até ele. Debaixo do piso se anda normalmente.
- No jogo, quando o jogador entra, o telhado e os andares de cima somem para dar para ver dentro, e dentro fica com a luz de dentro (lampião, lareira).

## A porta
Ela abre e fecha com **E** (a regra "Porta abre e fecha" foi criada no projeto: mude como quiser, por exemplo, só com a chave).

## Peças modulares
Uma casa também pode ser feita de peças de cubinhos (muros, torres, cantos). Em **Pôr uma coisa**, marque **Encaixar**: grade, giro de 90 em 90 (R), altura para empilhar, e a peça encosta na vizinha. Com **pontos de conexão** (encaixes chamados "conexão..." no Esqueleto da peça), muros e canos grudam ponta com ponta.

## O jogador construindo
Para um modo construção no seu jogo: {caixinha:con.previa} (o fantasma verde ou vermelho), {caixinha:con.grade}, {caixinha:con.conectar}, {caixinha:con.livre}, e para gastar material, {caixinha:it.gastar}. As paredes também se fazem por regra: {caixinha:con.parede}, {caixinha:con.piso}, {caixinha:con.telhado}, {caixinha:con.abertura}.

## Avançado: cada parte é uma coisa
Cada parte é uma entidade comum com a aparência especial `@parede`, `@piso`, `@telhado`, `@porta`, `@janela` ou `@escada`; a forma vem das propriedades (comprimento, altura, espessura, aberturas). Dá para copiar, virar carimbo (as cópias ficam ligadas: mudou uma e mandou para o carimbo, todas mudam; veja [[f_mundo]]) e pôr regras: parede que quebra com {caixinha:ev.ser_acertado}, porta trancada.
Para porões: cave o chão (Esculpir) e cubra com um piso no nível do chão. Veja [[cavernas_pontes]].
