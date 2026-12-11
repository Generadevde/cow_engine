# Fazer regras com caixinhas
> Modelo, regra, evento, fios, valores escritos, "Em palavras", laboratório e problemas.
@grupo Comece aqui
@ordem 4
@palavras regra, caixinha, lógica, fio, evento, programar, quadro, nó, grafo, se, condição

Toda a vida do jogo está nas regras. Uma regra é um quadro de caixinhas, e vale para um modelo (cada entidade dele roda a sua cópia) ou para o **Mundo** (o jogo inteiro).

## Fazer uma regra
1. {abrir:Lógica}. No explorador, escolha um modelo em **Entidades** (ou crie com o **+**).
2. O **+** ao lado de **Regras**. O quadro abre vazio, e a regra já vale para o modelo escolhido ("Regras deste modelo", à direita).
3. **Espaço** (ou botão direito, ou **+ Caixinha**) abre "O que você quer fazer?": escolha por grupo, ou escreva o que quer ("quando apertar", "sorte", "perto", "machucar").
4. Toda regra começa num **evento**: {caixinha:ev.nascer}, {caixinha:ev.cada}, {caixinha:ev.tecla}, {caixinha:ev.interagir}, {caixinha:ev.mudou}, {caixinha:ev.receber}...

## Ligar os fios
- O fio de **fluxo** (de "então" para ">") diz a ordem: primeiro isto, depois aquilo.
- Os fios de **valor** levam números, textos, sim/não, pontos e coisas do mundo. Um fio que não encaixa é recusado com a explicação.
- Puxe um fio até o vazio: aparecem só as caixinhas que encaixam ali, e ela já entra ligada.
- Num campo sem fio você **escreve o valor** na própria caixinha. A setinha ▾ mostra as propriedades, modelos e eventos do projeto.

## Exemplo: fome que sobe
1. {caixinha:ev.cada} com 1 segundo.
2. Ligue em {caixinha:dado.somar}: propriedade `fome`, quanto `1`. Sem nada em "entidade", vale a própria (eu).
3. Pronto: cada galinha fica com mais fome a cada segundo.

## "Em palavras"
À direita, a regra aparece como frases (QUANDO, SE, SENÃO). O **✎** de cada frase muda os valores ali mesmo, e **+ Depois disso…** põe a próxima caixinha. É o mesmo quadro: mudar de um lado muda o outro.

## Testar sem jogar: o laboratório
Embaixo da Lógica, o laboratório roda as regras sozinho: pausar, velocidade, emitir eventos, mudar valores, e ver as caixinhas acendendo com o valor que cada uma leu e devolveu.

## Problemas
Problemas aparecem em português, com a caixinha em vermelho: tipo errado no fio, caixinha que nunca acontece, regra sem evento, nome escrito errado ("Fome" em vez de "fome", com sugestão). Clique no problema para achar.

## Suas caixinhas
Escolha várias caixinhas e **Fazer caixinha**: vira uma caixinha sua, com as entradas e saídas que você decide (a fábrica guiada pergunta em 5 passos). Use em qualquer regra; mude por dentro (dois cliques) e muda em todo lugar.

## Avançado: estados, esperar e repetir
- {caixinha:ctl.mudar_estado} e {caixinha:ev.entrar_estado}: cada entidade tem um estado (parado, atacando, fugindo). Bom para combos, bloqueio e IA.
- {caixinha:ctl.esperar} pausa só esta regra desta entidade; as outras continuam.
- {caixinha:ctl.repetir}, {caixinha:ctl.para_cada} e {caixinha:ctl.enquanto} repetem. Uma repetição sem fim para sozinha (200 mil caixinhas) com aviso, em vez de travar o jogo.
- {caixinha:com.emitir} avisa um evento a uma entidade, a uma lista, a todos, ou com atraso; quem tem {caixinha:ev.receber} com o mesmo nome reage.
- Uma propriedade pode ser **calculada** por uma caixinha sua (no "mais" da propriedade): o valor é sempre a conta, nunca guardado.
