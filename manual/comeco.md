# Como o Cow Studio funciona
> As ideias que valem em todo lugar: projeto, espaços, modelos, entidades, regras e caixinhas.
@grupo Comece aqui
@ordem 1
@palavras começo, inicio, introdução, como funciona, básico, conceitos

O Cow Studio faz jogos inteiros sem escrever código e sem internet. Tudo é desenhado com letras (ASCII), em 3D. Você monta o jogo; o motor só obedece.

## O projeto
Um projeto é uma pasta com tudo do jogo: peças, modelos, regras, mundos, sons, telas. Ele **se salva sozinho a cada 20 segundos** e guarda uma **cópia a cada 5 minutos** (botão **Cópias**, em cima, volta para uma delas). Ctrl + S salva na hora.

## Os espaços
Os botões em cima abrem os espaços. Cada um faz uma parte do jogo:
- **Peças**: os desenhos em cubinhos (personagens, árvores, casas, armas). [[f_pecas]]
- **Materiais**: quais letras e como cada coisa reage à luz, e as cores. [[f_materiais]]
- **Efeitos**: fogo, fumaça, magia, chuva, feitos de camadas de letras. [[f_efeitos]]
- **Animação**: as partes que se mexem e os movimentos. [[f_animacao]]
- **Som**: sons feitos do zero ou trazidos de arquivos, e músicas. [[f_som]]
- **Mundo**: o chão, as coisas no lugar, construções, biomas, geração. [[f_mundo]]
- **Lógica**: os modelos e as regras com caixinhas (o "cérebro" do jogo). [[f_logica]]
- **IA**: mentes que fazem as criaturas decidirem sozinhas. [[f_ia]]
- **Telas**: HUD, menus, inventários, conversas, cenas e missões. [[f_telas]]
- **▶ Testar** joga o mundo aberto na hora. [[f_jogar]]

## Modelos e entidades
Um **modelo** é um tipo de coisa: Árvore, Galinha, Herói, Porta. Ele tem **propriedades** (vida, fome, madeira: os nomes são seus), uma **aparência** (uma peça) e **regras**. Uma **entidade** é uma coisa de verdade no mundo, feita de um modelo: cada árvore do mapa é uma entidade do modelo Árvore, com a vida dela.

Um modelo pode **herdar** de outro: Pinheiro herda de Árvore e ganha as propriedades e regras dela.

## Regras e caixinhas
Uma **regra** é um quadro de **caixinhas** ligadas por fios. Começa num **evento** ("Ao nascer", "A cada 1 segundo", "Ao apertar tecla") e segue fazendo coisas ("Somar à propriedade", "Se", "Criar entidade"). Os fios de fluxo dizem a ordem; os fios de valor levam números, textos, pontos e coisas. Veja [[regras_basicas]].

Juntando caixinhas você faz a sua própria caixinha ("Fazer caixinha"), e ela vira uma peça nova do seu jeito de fazer jogos.

## Nada é fixo
Não existe "vida", "mana", "inventário" ou "missão" pronta dentro do motor que você não possa mudar: a vida é uma propriedade que você cria, o dano é uma regra que soma menos nela, a barra é uma tela ligada a ela. As ferramentas ajudam a montar; quem decide é você.

## Para começar de verdade
{tutorial} ensina criando: uma galinha com fome, que procura comida e bota ovos. Depois, [[primeiro_jogo]] leva do projeto vazio até o jogo exportado.

## Avançado: onde fica cada coisa
- A pasta do projeto: `projeto.cow.json` (o cabeçalho: materiais, telas, sons, missões...), `modelos/`, `regras/`, `caixinhas/`, `mundos/`, `pecas/` e `sons/`. Veja [[formatos]].
- O motor das caixinhas fica em `motor/` e o Studio em `estudio/` (dentro da pasta do Cow Engine). Você não precisa abrir nada disso.
