# Grimoire

Catálogo de skills reutilizáveis e fluxos compostos para agentes. Este glossário registra os termos de domínio já definidos nas sessões de desenho.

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
