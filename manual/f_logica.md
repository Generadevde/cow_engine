# Espaço Lógica
> Modelos, propriedades, regras, caixinhas suas, poderes rápidos, controles, bancos de dados e o laboratório.
@grupo Ferramentas
@ordem 7
@espaco Lógica
@palavras lógica, logica, modelo, propriedade, regra, caixinha, quadro, laboratório, banco de dados, controles

## O explorador (à esquerda)
- **Entidades**, **Regras**, **Caixinhas personalizadas** e **Poderes**, cada um com o **+** para criar. Clique abre; clique duplo renomeia; o botão direito duplica, favorita, move para uma pasta ou apaga.
- **Dados e começo do jogo**: **Quem existe no começo** (coisas sem lugar no mundo que existem desde o começo: o Mundo, um banco, um contador), **Controles e física** ([[teclas_acoes]]), **Bancos de dados** (tabelas de itens, inimigos, receitas, falas; dá para colar de uma planilha) e **Saves deste projeto**.

## O modelo (no inspetor, à direita)
Nome, **Herda de**, **Aparência**, **Para que serve**, **Propriedades** (**+ Propriedade**: nome, tipo, começa com; em "mais": mínimo, máximo, opções e **calculada**), **Regras deste modelo**, **Física** (**Dar corpo físico**), **Colisão** (nenhuma, simples, pela forma: [[cavernas_pontes]]), **Mente (IA)**, **Longe do jogador** (mais devagar, parado, **Nunca dorme**), **Duplicar modelo**, **Apagar modelo**. O modelo especial **🌐 Mundo** guarda o que é do jogo todo.

## O quadro
- **As cinco cores**: cada caixinha mostra o papel dela em cima: **QUANDO** (azul: acontecimentos, onde a regra começa), **SE** (âmbar: condições), **FAZER** (verde: ações), **REPETIR** (roxo: repetições) e **DADOS** (verde-água: propriedades e valores). A legenda fica no canto do quadro; ⋯ › **Legenda das cores** explica também a cor dos fios.
- **Abas**: cada regra ou caixinha aberta ganha uma aba em cima (o × fecha; o + cria uma regra).
- **Ao abrir**, o quadro já mostra todas as caixinhas. **Enquadrar** (ou **F**) mostra todas de novo; **Centralizar** põe a regra (ou as escolhidas) no meio; **− 100% +** é o zoom (clique no número volta a 100%).
- **+ Caixinha** (ou Espaço, ou o botão direito), fios, valores escritos, **Organizar** (arruma sozinho), **Abrir por dentro**, **‹ Voltar**, Delete, Ctrl + D, Ctrl + Z.
- **Procurar na regra**: acha as caixinhas pelo nome ou pelo que está escrito nelas; Enter vai para a próxima.
- **Escolha uma caixinha**: os fios dela acendem, e o inspetor mostra o **Próximo passo** (o que costuma vir depois: um clique põe e já liga).
- **Grupos**: escolha várias e ⋯ › **Agrupar** (Ctrl + G). O grupo tem nome; **▾** recolhe (fica só o nome e o que ele faz), **✎** renomeia, **×** desfaz o grupo.
- **Comentários**: ⋯ › **Comentário novo**, uma nota sua no quadro (o jogo não usa).
- ⋯ › **Fazer caixinha com as escolhidas** e **Mostrar o minimapa**.
- **Em palavras** (o botão de linhas): a regra escrita em frases ao lado do quadro; de novo, ela fica grande no lugar do quadro; de novo, fecha.
- **Laboratório** (embaixo): começa recolhido; **Rodar**, ⏭ e ↺ funcionam com ele fechado e ele abre sozinho ao rodar. Abas: Entidades, Registro, Problemas, Passo a passo e Testes (emitir um evento). ⤢ deixa grande.

## Caixinhas suas
Entradas, saídas e caminhos; categoria, cor, versão; quem usa. Mudar por dentro muda em todo lugar.

Veja [[regras_basicas]] e [[caixinhas]].
