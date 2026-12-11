# Turnos e controle do tempo
> Filas de turnos com iniciativa, rodadas, fases, grupos, pontos de ação, ações ao mesmo tempo, fim do combate e pausa só de algumas coisas.
@grupo Objetivos
@ordem 13
@palavras turno, turnos, rodada, iniciativa, fase, vez, combate por turnos, tabuleiro, cartas, pontos de ação, pausa, ações simultâneas, xadrez, rpg tático

Nada é um sistema de combate pronto: são caixinhas que você junta.
1. {caixinha:tur.criar}: quem entra, ordenar por (uma propriedade, sorte ou nenhuma), modo (um por vez, por grupos, todos juntos), fases, e quando acaba (sobrar um grupo).
2. {caixinha:tur.comecar}. A cada vez: {caixinha:ev.vez} na entidade, {caixinha:ev.rodada} e {caixinha:ev.fase} no Mundo.
3. {caixinha:tur.passar} ou {caixinha:tur.fase}; com todos jogando juntos, cada um diz {caixinha:tur.pronto}.
4. {caixinha:tur.gastar} pontos de ação (andar 1, atacar 2…). {caixinha:tur.vez}, {caixinha:tur.e_vez}, {caixinha:tur.participantes}.
5. Ações ao mesmo tempo: cada um {caixinha:tur.planejar}, depois {caixinha:tur.resolver} ({caixinha:ev.acao_plano} para cada uma, por prioridade).
6. {caixinha:tur.entrar}, {caixinha:tur.sair}, {caixinha:tur.parar}, {caixinha:ev.fim_turnos}.

{caixinha:tur.pausar} para só algumas entidades (sem "A cada", mente, física e caminho) enquanto o resto do mundo continua: pausa seletiva, câmera lenta de um grupo, a vez de quem não joga.

{demo:turnos}
