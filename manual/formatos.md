# Arquivos e formato do projeto
> Onde cada coisa fica na pasta do projeto, o formato 1 e como versões futuras abrem projetos antigos.
@grupo Referência
@ordem 3
@palavras arquivo, pasta, formato, json, versão, compatibilidade, migração, backup, cópias, onde fica

## A pasta do projeto
- `projeto.cow.json`: o cabeçalho (nome, calendário, letras, materiais, cores, efeitos, telas, conversas, componentes, sons, músicas, cenas, mentes, missões, biomas, climas, líquidos, pincéis, carimbos, animações, esqueletos, bancos, controles, física, o Mundo).
- `modelos/`, `regras/`, `caixinhas/`, `mundos/` (um arquivo por coisa), `mundos/<id>/r_i_j.json` (regiões de mundo aberto feitas fora da janela do editor).
- `pecas/`: as peças de cubinhos. `sons/`: os sons trazidos de arquivo.
- `.copias/`: as cópias de 5 em 5 minutos.

## O formato 1
- A versão 1.0 congela o formato **1**. Versões novas só acrescentam coisas.
- O que um arquivo tiver e este Studio não conhecer **volta igual ao salvar** (um Studio mais velho não apaga o que um mais novo escreveu).
- Um projeto de formato mais novo que este Studio **não abre**, com aviso (salvar nele perderia o que ele não conhece).
- Se um dia o formato mudar, um projeto antigo passa pelas **migrações** ao abrir, passo a passo, até o formato novo.
- Os saves do jogo têm a conferência deles: um save de formato mais novo avisa.

## Gravar sem estragar
Cada arquivo (projeto, modelos, regras, mundos, regiões, peças, saves) é escrito num `.tmp` ao lado, conferido, e só então troca o de antes.

## Onde ficam as outras coisas
- Projetos: `Documentos/Cow Studio/projetos/` (o exemplo e as demonstrações também).
- Biblioteca: `Documentos/Cow Studio/biblioteca/`.
- Jogos exportados: `Documentos/Cow Studio/exportados/`.
- Saves de quem joga: a pasta de dados do jogo (`saves/<projeto>/`).
