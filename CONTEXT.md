# Grimoire

Catálogo de skills reutilizáveis e fluxos compostos para agentes. Este glossário registra os termos de domínio já definidos nas sessões de desenho.

## Criação de vídeo

**Vídeo de canal**:
Peça narrada destinada a um canal, como uma história, curiosidade, explicação ou lista. O assunto pode variar e não precisa ser educativo.
_Avoid_: Vídeo educativo como nome de todo o conjunto

**Vídeo de divulgação**:
Peça destinada a apresentar ou promover um produto, serviço ou marca para uma audiência.
_Avoid_: Vídeo de canal quando a finalidade é promover uma oferta

**Prévia de voz**:
Amostra de narração usada para avaliar voz, pronúncia, ritmo e interpretação antes da produção completa.

**Prévia de cena**:
Trecho animado usado para avaliar composição, movimento e ritmo antes de produzir as demais cenas.

**Revisão de produção**:
Avaliação do roteiro e das prévias de voz e cena para orientar a continuidade ou a correção de uma peça.

**Orçamento de narração**:
Limite de gasto reservado à produção da voz, separado do limite para imagens e vídeos.

**Orçamento de recursos visuais**:
Limite de gasto reservado à obtenção ou geração de imagens e vídeos utilizados em uma peça.

**Direção visual**:
Escolhas de composição, tipografia, cores e movimento próprias de uma peça. Motion graphics por código é a base de produção; fundo escuro não é uma obrigação universal.

**Desenho de som**:
Combinação deliberada de voz, trilha e efeitos para servir ao ritmo e à compreensão da peça. Narração é padrão em vídeos de canal e opcional em divulgação.

**Perfil de produção**:
Identidade reutilizável de um canal ou marca, incluindo cores, fontes, voz e linguagem de movimento. Pode orientar várias peças sem impor a mesma composição a todas.

**Briefing proposto**:
Interpretação explícita de um pedido curto, incluindo público, gancho, roteiro e estilo, submetida à revisão. Informações essenciais ausentes sobre produtos ou ofertas exigem esclarecimento.

## Orquestração

**Nível**:
Tamanho da resposta a um pedido, de 0 (direto) a 3 (swarm). Vale sempre o menor que faz bem o trabalho.

**Swarm**:
Pares idênticos que pegam tarefas de uma fila comum, coordenam por arquivos e revisam uns aos outros.
_Avoid_: Orquestrador distribuindo tarefa para ajudante

**Par**:
Agente temporário do swarm, sem histórico. Não decide, não publica e não controla versão.
_Avoid_: Subagente permanente, implementador, revisor fixo

**Pasta de execução**:
Onde fica o estado de um trabalho: objetivo, fila, mural, status e dossiê.
_Avoid_: Prompt longo colado na mensagem ao par

**Crítico final**:
Agente novo, fora do swarm, que julga o resultado pelo ponto de vista do usuário.

**Dossiê do crítico**:
Resumo condensado para o crítico: pedido, decisões do usuário, resultado, notas de revisão e reprovações anteriores. Nunca a transcrição.

**Modo passivo**:
A orquestração vale em toda conversa interativa sem ser invocada.
