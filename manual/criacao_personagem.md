# Tela de criação de personagem
> Escolher corpo, raça, cores, cabelo, roupa, classe, origem, poderes e atributos com pontos, vendo o personagem girar.
@grupo Objetivos
@ordem 10
@palavras criação de personagem, criar personagem, raça, classe, origem, atributos, pontos, cabelo, cor da pele, roupa, nome, seletor, retrato, aparência, customizar, personalizar

Nada aqui é fixo: as raças, classes, cores e atributos são os do seu jogo. A tela é feita com três elementos de {abrir:Telas}:

- **Seletor** (setas, lista ou quadradinhos de cor). Ele muda, em quem a tela mostra ("De quem"):
  - uma propriedade (classe, origem, raça);
  - a aparência (o corpo: escreva a peça como valor);
  - uma cor (troca uma tinta só nele: cabelo, pele, roupa);
  - um equipamento num encaixe (chapéu, arma; "Nada" tira);
  - um material ou um poder (entra numa lista);
  - ou só avisa um evento com o valor.

  As opções vão uma por linha: `Anão = anao` (o nome aparece, o valor vai para a entidade).
- **Atributo com pontos** (− valor +): mínimo, máximo e de onde saem os pontos (`pontos_livres`; sem essa propriedade, não há limite).
- **Campo de texto**: o nome (Enter ou Tab terminam).

O personagem aparece numa **Visão de câmera** com a câmera pronta **Retrato**, **Girar** (graus por segundo) e **Só estes modelos** (sem as árvores atrás).

**Tela pronta: criação de personagem** (no inspetor da tela) monta uma com o que o projeto já tem; apague e mude o que quiser. Pelas regras: {caixinha:jog.tinta}, {caixinha:jog.aparencia}, {caixinha:fx.equipar}, {caixinha:dado.mudar}.

{demo:criacao}

![A demonstração: anão de cabelo amarelo, chapéu de mago, pontos distribuídos](img/criacao.png)
