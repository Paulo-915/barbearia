# Regras de Negócio — App Barbearia

Documento de referência para o backend e validações.
Criado em: 2026-07-30

---

## 1. Agendamento

### RN-01 — Um agendamento por dia por cliente
- Um cliente **não pode ter mais de um agendamento ativo no mesmo dia**.
- Agendamentos com status `cancelado` ou `no_show` **não contam** para esse limite.
- Aplicar como: validação no backend (Supabase Edge Function ou API) antes de inserir na tabela `agendamentos`.

### RN-02 — Barbeiro exclusivo por dia
- Se o cliente já tem um agendamento ativo para um determinado dia, ele **não pode escolher um barbeiro diferente** para outro agendamento no mesmo dia.
- Na prática: como RN-01 já impede múltiplos agendamentos no mesmo dia, essa regra é automaticamente satisfeita.

### RN-03 — Antecedência mínima para cancelamento
- O cliente só pode cancelar um agendamento com **no mínimo 1 hora de antecedência** em relação ao horário marcado.
- Se `NOW() >= data_hora - INTERVAL '1 hour'`, o cancelamento pelo cliente é **bloqueado**.
- O barbeiro (admin) pode cancelar qualquer agendamento a qualquer momento.

### RN-04 — Sem sobreposição de horários
- Um barbeiro **não pode ter dois agendamentos com horários sobrepostos**.
- Verificar: `data_hora` até `data_hora + duracao_minutos` não pode conflitar com outro agendamento ativo do mesmo barbeiro.

### RN-05 — Agendamento dentro do horário de trabalho
- O horário escolhido deve estar dentro da `disponibilidade_barbeiro` do dia da semana correspondente.
- E não deve conflitar com nenhum registro em `bloqueios_agenda`.

### RN-06 — Agendamento no futuro
- Não é permitido agendar para datas/horários no passado.

---

## 2. Pagamento

### RN-07 — Pagamento vinculado a agendamento concluído
- Um registro de `pagamentos` só é criado quando o agendamento tem status `concluido`.
- Não existe pagamento para agendamentos cancelados ou no_show.

### RN-08 — Valor recebido pode diferir do cobrado
- `valor_recebido` pode ser maior (gorjeta) ou menor (desconto pontual) que `valor_cobrado`.
- Se não informado, assume o valor cobrado.

---

## 3. Avaliação

### RN-09 — Avaliação só após atendimento concluído
- O cliente só pode avaliar após o agendamento ter status `concluido`.
- Uma avaliação por agendamento (constraint UNIQUE em `avaliacoes.agendamento_id`).

---

## 4. Barbeiros e Disponibilidade

### RN-10 — Múltiplos barbeiros
- A barbearia opera com 3 ou mais barbeiros.
- Cada barbeiro tem sua própria agenda e disponibilidade independente.

### RN-11 — Barbeiro inativo não aparece para agendamento
- Barbeiros com `ativo = FALSE` não são listados para o cliente fazer agendamento.
- Agendamentos existentes não são afetados.

---

## 5. Notificações (fase futura)

### RN-12 — WhatsApp (pós-MVP)
- Notificar cliente na confirmação do agendamento.
- Notificar barbeiro quando novo agendamento é feito.
- Lembrete 2h antes do horário.
- Notificar cancelamento para ambas as partes.
- Implementar via Twilio WhatsApp API ou Z-API — definir na fase 2.

---

## Resumo das Validações por Ação

| Ação | Validações aplicadas |
|---|---|
| Cliente agenda | RN-01, RN-04, RN-05, RN-06 |
| Cliente cancela | RN-03 |
| Barbeiro conclui atendimento | — (ação administrativa) |
| Registrar pagamento | RN-07, RN-08 |
| Cliente avalia | RN-09 |
| Listar barbeiros disponíveis | RN-11 |
