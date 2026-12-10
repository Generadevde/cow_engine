# Cow Engine

Programa para criar jogos 3D em que tudo na tela é desenhado com letras. Versão 0.1.0.

Por enquanto existe a primeira peça: o **editor de cubinhos**. Você monta um modelo com cubinhos, como no Minecraft, e vê ele em letras na hora.

## Como abrir

1. Instale o Godot 4.7 (versão comum, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5**.

Pelo terminal, dentro desta pasta: `godot --path .`

## Como usar

| O que fazer | Como |
| --- | --- |
| Pôr cubinho | Ferramenta **Pôr** (tecla 1) e clique. Arrastar espalha na mesma camada. |
| Tirar cubinho | Ferramenta **Tirar** (tecla 2). |
| Trocar material e tinta | Ferramenta **Pintar** (tecla 3). |
| Pegar material e tinta de um cubinho | Ferramenta **Pegar** (tecla 4), ou Alt + clique com qualquer ferramenta. |
| Trocar uma área inteira | Ferramenta **Balde** (tecla 5): muda todos os cubinhos iguais e encostados. |
| Girar a vista | Botão direito do mouse. |
| Aproximar e afastar | Roda do mouse. |
| Arrastar a vista | Botão do meio do mouse. |
| Tamanho do pincel | Barra **Tamanho**, ou as teclas `[` e `]`. |
| Espelho | Caixa **Espelho**, ou tecla M. A faixa dourada no chão é o meio. |
| Letras ou formas | Botões **Letras** e **Formas**, ou tecla Tab. |
| Palco | Botão **Palco**, ou tecla P: o modelo gira com luz de fogo e de lua. |
| Começar no ar | **Altura do chão de trabalho** (PgUp e PgDn). |
| Desfazer e refazer | Ctrl + Z e Ctrl + Y. |
| Salvar | Dê um nome e clique **Salvar** (Ctrl + S). Vai para a pasta `modelos`. |
| Montar por cima de uma foto | **Carregar foto** e use as vistas **Frente** ou **Lado**. |

Material escolhe **quais letras** o cubinho vira. Tinta escolhe **a cor**.

Em `modelos/exemplo_guerreiro.cow.json` há um guerreiro pronto para abrir e ver.

## Motor de lógica (0.2.0)

O núcleo das caixinhas já roda, ainda sem tela: veja `motor/` e o projeto `projetos/exemplo`.
Para conferir, rode os testes:

```
godot --headless --path . -s testes/rodar.gd
```

## Direção do projeto

- `docs/DIRETRIZ.md`: a visão do Cow Studio. Consultar antes de qualquer decisão grande.
- `docs/PLANO.md`: o que existe hoje, o que falta e a ordem das etapas.

## O que tem em cada pasta

- `scripts/principal.gd`: a tela (painéis, botões, atalhos).
- `scripts/vista.gd`: a janela do meio, a câmera e o mouse nos cubinhos.
- `scripts/modelo.gd`: os cubinhos, desfazer, salvar e abrir.
- `scripts/catalogo.gd`: a lista de materiais e de tintas.
- `shaders/dado.gdshader` e `shaders/letras.gdshader`: transformam o 3D em letras.
- `arte/glifos.png`: a folha com as 64 letras. `ferramentas/glifos.py` gera ela de novo.
- `modelos/`: onde os modelos são salvos.

## Limites desta versão

- Espaço de montagem: 128 cubinhos de largura, 128 de fundo e 128 de altura.
- 12 materiais e 28 tintas prontos; ainda não dá para criar novos pelo programa.
- O modelo é uma peça só: ainda não tem peças separadas nem animação.
- A foto de referência fica presa na tela; ela não gira junto com o modelo.
- Roda pelo Godot; ainda não gera um programa separado.
