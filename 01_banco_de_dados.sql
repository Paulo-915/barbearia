-- ============================================================
-- MODELO DE BANCO DE DADOS - APP BARBEARIA
-- PostgreSQL / Supabase
-- ============================================================
-- Visão Barbeiro : agenda, histórico, valor cobrado vs recebido, forma de pagamento
-- Visão Cliente  : listagem de barbeiros, horários livres, escolha de serviços, histórico
-- Volume estimado: ~300 clientes
-- ============================================================


-- ============================================================
-- 1. BARBEIROS
-- Cadastro dos profissionais da barbearia
-- ============================================================
CREATE TABLE barbeiros (
    id          UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    nome        VARCHAR(100)    NOT NULL,
    telefone    VARCHAR(20),
    email       VARCHAR(150)    UNIQUE,
    foto_url    TEXT,
    bio         TEXT,                        -- descrição curta exibida ao cliente
    ativo       BOOLEAN         NOT NULL DEFAULT TRUE,
    criado_em   TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);


-- ============================================================
-- 2. CLIENTES
-- Cadastro dos clientes (pode ser vinculado ao auth.users do Supabase)
-- ============================================================
CREATE TABLE clientes (
    id          UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    nome        VARCHAR(100)    NOT NULL,
    telefone    VARCHAR(20),
    email       VARCHAR(150)    UNIQUE,
    foto_url    TEXT,
    criado_em   TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);


-- ============================================================
-- 3. SERVIÇOS
-- Catálogo de serviços: corte, barba, combo, hidratação, etc.
-- ============================================================
CREATE TABLE servicos (
    id                  UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    nome                VARCHAR(100)    NOT NULL,
    descricao           TEXT,
    duracao_minutos     INTEGER         NOT NULL,   -- duração estimada
    preco               NUMERIC(10,2)   NOT NULL,
    ativo               BOOLEAN         NOT NULL DEFAULT TRUE,
    criado_em           TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);


-- ============================================================
-- 4. DISPONIBILIDADE DO BARBEIRO
-- Horários de trabalho por dia da semana (0=Dom … 6=Sáb)
-- ============================================================
CREATE TABLE disponibilidade_barbeiro (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    barbeiro_id     UUID        NOT NULL REFERENCES barbeiros(id) ON DELETE CASCADE,
    dia_semana      SMALLINT    NOT NULL CHECK (dia_semana BETWEEN 0 AND 6),
    hora_inicio     TIME        NOT NULL,
    hora_fim        TIME        NOT NULL,
    ativo           BOOLEAN     NOT NULL DEFAULT TRUE
);


-- ============================================================
-- 5. BLOQUEIOS DE AGENDA
-- Folgas, feriados ou qualquer indisponibilidade pontual
-- ============================================================
CREATE TABLE bloqueios_agenda (
    id              UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    barbeiro_id     UUID            NOT NULL REFERENCES barbeiros(id) ON DELETE CASCADE,
    data_inicio     TIMESTAMPTZ     NOT NULL,
    data_fim        TIMESTAMPTZ     NOT NULL,
    motivo          VARCHAR(200),
    criado_em       TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);


-- ============================================================
-- 6. AGENDAMENTOS
-- Coração do sistema: relaciona cliente + barbeiro + serviço + horário
-- ============================================================
CREATE TABLE agendamentos (
    id                  UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    cliente_id          UUID            NOT NULL REFERENCES clientes(id),
    barbeiro_id         UUID            NOT NULL REFERENCES barbeiros(id),
    servico_id          UUID            NOT NULL REFERENCES servicos(id),
    data_hora           TIMESTAMPTZ     NOT NULL,           -- início do atendimento
    duracao_minutos     INTEGER         NOT NULL,           -- cópia da duração no momento do agendamento
    status              VARCHAR(30)     NOT NULL DEFAULT 'agendado'
                            CHECK (status IN (
                                'agendado',   -- cliente marcou
                                'confirmado', -- barbeiro confirmou
                                'concluido',  -- atendimento realizado
                                'cancelado',  -- cancelado por qualquer parte
                                'no_show'     -- cliente não compareceu
                            )),
    observacao          TEXT,
    criado_em           TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    atualizado_em       TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- Índices para as consultas mais comuns
CREATE INDEX idx_agendamentos_barbeiro_data ON agendamentos (barbeiro_id, data_hora);
CREATE INDEX idx_agendamentos_cliente       ON agendamentos (cliente_id);
CREATE INDEX idx_agendamentos_status        ON agendamentos (status);


-- ============================================================
-- 7. PAGAMENTOS
-- Registro financeiro de cada atendimento
-- Permite: valor cobrado vs valor recebido, forma de pagamento
-- ============================================================
CREATE TABLE pagamentos (
    id                  UUID            PRIMARY KEY DEFAULT gen_random_uuid(),
    agendamento_id      UUID            NOT NULL UNIQUE REFERENCES agendamentos(id),
    valor_cobrado       NUMERIC(10,2)   NOT NULL,   -- preço do serviço no momento
    valor_recebido      NUMERIC(10,2),              -- quanto foi pago de fato (pode ser diferente em gorjetas/descontos)
    forma_pagamento     VARCHAR(30)
                            CHECK (forma_pagamento IN (
                                'dinheiro', 'pix', 'credito', 'debito', 'voucher', 'outro'
                            )),
    status_pagamento    VARCHAR(20)     NOT NULL DEFAULT 'pendente'
                            CHECK (status_pagamento IN (
                                'pendente', 'pago', 'parcial', 'cancelado'
                            )),
    pago_em             TIMESTAMPTZ,
    observacao          TEXT,
    criado_em           TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_pagamentos_agendamento ON pagamentos (agendamento_id);


-- ============================================================
-- 8. AVALIAÇÕES
-- Cliente avalia o barbeiro após a conclusão do atendimento
-- ============================================================
CREATE TABLE avaliacoes (
    id              UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
    agendamento_id  UUID        NOT NULL UNIQUE REFERENCES agendamentos(id),
    cliente_id      UUID        NOT NULL REFERENCES clientes(id),
    barbeiro_id     UUID        NOT NULL REFERENCES barbeiros(id),
    nota            SMALLINT    NOT NULL CHECK (nota BETWEEN 1 AND 5),
    comentario      TEXT,
    criado_em       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- ============================================================
-- VIEWS — VISÃO DO BARBEIRO
-- ============================================================

-- Agenda completa do barbeiro com status de pagamento
CREATE OR REPLACE VIEW vw_agenda_barbeiro AS
SELECT
    a.id                        AS agendamento_id,
    b.nome                      AS barbeiro,
    c.nome                      AS cliente,
    c.telefone                  AS cliente_telefone,
    s.nome                      AS servico,
    a.data_hora,
    a.duracao_minutos,
    a.status                    AS status_agendamento,
    p.valor_cobrado,
    p.valor_recebido,
    (p.valor_recebido - p.valor_cobrado) AS diferenca,   -- + gorjeta / - desconto
    p.forma_pagamento,
    p.status_pagamento
FROM agendamentos a
JOIN barbeiros  b ON b.id = a.barbeiro_id
JOIN clientes   c ON c.id = a.cliente_id
JOIN servicos   s ON s.id = a.servico_id
LEFT JOIN pagamentos p ON p.agendamento_id = a.id;


-- Resumo financeiro do barbeiro por período
CREATE OR REPLACE VIEW vw_financeiro_barbeiro AS
SELECT
    b.id                                            AS barbeiro_id,
    b.nome                                          AS barbeiro,
    DATE_TRUNC('day', a.data_hora)                  AS dia,
    COUNT(*)                                        AS total_atendimentos,
    SUM(p.valor_cobrado)                            AS total_cobrado,
    SUM(p.valor_recebido)                           AS total_recebido,
    COUNT(*) FILTER (WHERE p.forma_pagamento = 'pix')      AS qtd_pix,
    COUNT(*) FILTER (WHERE p.forma_pagamento = 'dinheiro') AS qtd_dinheiro,
    COUNT(*) FILTER (WHERE p.forma_pagamento = 'credito')  AS qtd_credito,
    COUNT(*) FILTER (WHERE p.forma_pagamento = 'debito')   AS qtd_debito
FROM agendamentos a
JOIN barbeiros  b ON b.id = a.barbeiro_id
JOIN pagamentos p ON p.agendamento_id = a.id
WHERE a.status = 'concluido'
GROUP BY b.id, b.nome, DATE_TRUNC('day', a.data_hora);


-- ============================================================
-- VIEWS — VISÃO DO CLIENTE
-- ============================================================

-- Histórico de atendimentos do cliente
CREATE OR REPLACE VIEW vw_historico_cliente AS
SELECT
    a.id                        AS agendamento_id,
    c.nome                      AS cliente,
    b.nome                      AS barbeiro,
    b.foto_url                  AS barbeiro_foto,
    s.nome                      AS servico,
    a.data_hora,
    a.status                    AS status_agendamento,
    p.valor_cobrado,
    p.forma_pagamento,
    av.nota,
    av.comentario               AS avaliacao
FROM agendamentos a
JOIN clientes   c  ON c.id  = a.cliente_id
JOIN barbeiros  b  ON b.id  = a.barbeiro_id
JOIN servicos   s  ON s.id  = a.servico_id
LEFT JOIN pagamentos  p  ON p.agendamento_id  = a.id
LEFT JOIN avaliacoes  av ON av.agendamento_id = a.id;

-- Barbeiros ativos com média de avaliação (para listagem no app do cliente)
CREATE OR REPLACE VIEW vw_barbeiros_com_avaliacao AS
SELECT
    b.id,
    b.nome,
    b.foto_url,
    b.bio,
    ROUND(AVG(av.nota), 1)  AS media_avaliacao,
    COUNT(av.id)            AS total_avaliacoes
FROM barbeiros b
LEFT JOIN avaliacoes av ON av.barbeiro_id = b.id
WHERE b.ativo = TRUE
GROUP BY b.id, b.nome, b.foto_url, b.bio;


-- ============================================================
-- DADOS INICIAIS DE EXEMPLO
-- ============================================================

INSERT INTO servicos (nome, descricao, duracao_minutos, preco) VALUES
    ('Corte Simples',        'Corte masculino tradicional',         30, 35.00),
    ('Barba',                'Aparar e modelar a barba',            20, 25.00),
    ('Combo Corte + Barba',  'Corte + barba com acabamento',        45, 55.00),
    ('Hidratação',           'Hidratação capilar masculina',        30, 40.00),
    ('Sobrancelha',          'Design de sobrancelha',               15, 15.00),
    ('Corte Infantil',       'Corte para crianças até 12 anos',     25, 30.00);
