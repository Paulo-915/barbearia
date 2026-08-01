-- ============================================================
-- ROW LEVEL SECURITY (RLS) — Supabase
-- App Barbearia
-- ============================================================
-- Premissa: o ID do cliente na tabela `clientes` é o mesmo
-- que o auth.uid() do Supabase Auth.
-- O barbeiro/admin tem um campo `role` no JWT ou uma tabela
-- auxiliar — aqui usamos a abordagem de tabela `perfis`.
-- ============================================================


-- ============================================================
-- TABELA DE PERFIS (necessária para distinguir roles)
-- Vincula auth.users com o papel no app
-- ============================================================
CREATE TABLE perfis (
    id      UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    role    VARCHAR(20) NOT NULL DEFAULT 'cliente'
                CHECK (role IN ('cliente', 'barbeiro', 'admin')),
    ref_id  UUID        -- aponta para clientes.id ou barbeiros.id conforme o role
);

-- Criado automaticamente via trigger quando usuário se registra
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
    INSERT INTO perfis (id, role)
    VALUES (NEW.id, 'cliente');
    RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION handle_new_user();


-- ============================================================
-- HABILITAR RLS EM TODAS AS TABELAS
-- ============================================================
ALTER TABLE barbeiros               ENABLE ROW LEVEL SECURITY;
ALTER TABLE clientes                ENABLE ROW LEVEL SECURITY;
ALTER TABLE servicos                ENABLE ROW LEVEL SECURITY;
ALTER TABLE disponibilidade_barbeiro ENABLE ROW LEVEL SECURITY;
ALTER TABLE bloqueios_agenda        ENABLE ROW LEVEL SECURITY;
ALTER TABLE agendamentos            ENABLE ROW LEVEL SECURITY;
ALTER TABLE pagamentos              ENABLE ROW LEVEL SECURITY;
ALTER TABLE avaliacoes              ENABLE ROW LEVEL SECURITY;
ALTER TABLE perfis                  ENABLE ROW LEVEL SECURITY;


-- ============================================================
-- POLICIES — BARBEIROS
-- ============================================================

-- Qualquer autenticado pode ver barbeiros ativos (listagem no app do cliente)
CREATE POLICY "barbeiros_leitura_publica"
ON barbeiros FOR SELECT
TO authenticated
USING (ativo = TRUE);

-- Só admin pode criar/alterar/inativar barbeiros
CREATE POLICY "barbeiros_escrita_admin"
ON barbeiros FOR ALL
TO authenticated
USING (
    EXISTS (SELECT 1 FROM perfis WHERE id = auth.uid() AND role = 'admin')
);


-- ============================================================
-- POLICIES — CLIENTES
-- ============================================================

-- Cliente vê apenas seu próprio perfil
CREATE POLICY "clientes_ver_proprio"
ON clientes FOR SELECT
TO authenticated
USING (id = auth.uid());

-- Barbeiro/admin vê todos os clientes (para agenda)
CREATE POLICY "clientes_ver_como_barbeiro"
ON clientes FOR SELECT
TO authenticated
USING (
    EXISTS (SELECT 1 FROM perfis WHERE id = auth.uid() AND role IN ('barbeiro', 'admin'))
);

-- Cliente pode atualizar seu próprio cadastro
CREATE POLICY "clientes_atualizar_proprio"
ON clientes FOR UPDATE
TO authenticated
USING (id = auth.uid());


-- ============================================================
-- POLICIES — SERVIÇOS
-- ============================================================

-- Todos os autenticados podem ver serviços ativos
CREATE POLICY "servicos_leitura_publica"
ON servicos FOR SELECT
TO authenticated
USING (ativo = TRUE);

-- Só admin gerencia serviços
CREATE POLICY "servicos_escrita_admin"
ON servicos FOR ALL
TO authenticated
USING (
    EXISTS (SELECT 1 FROM perfis WHERE id = auth.uid() AND role = 'admin')
);


-- ============================================================
-- POLICIES — DISPONIBILIDADE E BLOQUEIOS
-- ============================================================

-- Todos autenticados veem disponibilidade (para exibir horários livres)
CREATE POLICY "disponibilidade_leitura"
ON disponibilidade_barbeiro FOR SELECT
TO authenticated
USING (TRUE);

CREATE POLICY "bloqueios_leitura"
ON bloqueios_agenda FOR SELECT
TO authenticated
USING (TRUE);

-- Só barbeiro dono ou admin gerencia seus bloqueios
CREATE POLICY "bloqueios_escrita_barbeiro"
ON bloqueios_agenda FOR ALL
TO authenticated
USING (
    barbeiro_id IN (
        SELECT ref_id FROM perfis WHERE id = auth.uid() AND role IN ('barbeiro', 'admin')
    )
);


-- ============================================================
-- POLICIES — AGENDAMENTOS
-- ============================================================

-- Cliente vê apenas seus agendamentos
CREATE POLICY "agendamentos_cliente_ver_proprio"
ON agendamentos FOR SELECT
TO authenticated
USING (cliente_id = auth.uid());

-- Barbeiro vê os agendamentos da sua agenda
CREATE POLICY "agendamentos_barbeiro_ver_proprios"
ON agendamentos FOR SELECT
TO authenticated
USING (
    barbeiro_id IN (
        SELECT ref_id FROM perfis WHERE id = auth.uid() AND role = 'barbeiro'
    )
);

-- Admin vê tudo
CREATE POLICY "agendamentos_admin_ver_tudo"
ON agendamentos FOR SELECT
TO authenticated
USING (
    EXISTS (SELECT 1 FROM perfis WHERE id = auth.uid() AND role = 'admin')
);

-- Cliente cria agendamento para si mesmo
CREATE POLICY "agendamentos_cliente_criar"
ON agendamentos FOR INSERT
TO authenticated
WITH CHECK (cliente_id = auth.uid());

-- Cliente cancela apenas seu agendamento
-- (a validação de 1h de antecedência fica na Edge Function)
CREATE POLICY "agendamentos_cliente_cancelar"
ON agendamentos FOR UPDATE
TO authenticated
USING (
    cliente_id = auth.uid()
    AND status IN ('agendado', 'confirmado')
);

-- Barbeiro/admin atualiza status dos seus agendamentos
CREATE POLICY "agendamentos_barbeiro_atualizar"
ON agendamentos FOR UPDATE
TO authenticated
USING (
    barbeiro_id IN (
        SELECT ref_id FROM perfis WHERE id = auth.uid() AND role IN ('barbeiro', 'admin')
    )
);


-- ============================================================
-- POLICIES — PAGAMENTOS
-- ============================================================

-- Barbeiro vê pagamentos dos seus atendimentos
CREATE POLICY "pagamentos_barbeiro_ver"
ON pagamentos FOR SELECT
TO authenticated
USING (
    agendamento_id IN (
        SELECT id FROM agendamentos
        WHERE barbeiro_id IN (
            SELECT ref_id FROM perfis WHERE id = auth.uid() AND role IN ('barbeiro', 'admin')
        )
    )
);

-- Cliente vê pagamentos dos seus agendamentos
CREATE POLICY "pagamentos_cliente_ver"
ON pagamentos FOR SELECT
TO authenticated
USING (
    agendamento_id IN (
        SELECT id FROM agendamentos WHERE cliente_id = auth.uid()
    )
);

-- Só barbeiro/admin registra pagamento
CREATE POLICY "pagamentos_barbeiro_registrar"
ON pagamentos FOR INSERT
TO authenticated
WITH CHECK (
    agendamento_id IN (
        SELECT id FROM agendamentos
        WHERE barbeiro_id IN (
            SELECT ref_id FROM perfis WHERE id = auth.uid() AND role IN ('barbeiro', 'admin')
        )
    )
);


-- ============================================================
-- POLICIES — AVALIAÇÕES
-- ============================================================

-- Todos veem avaliações (exibir estrelas no perfil do barbeiro)
CREATE POLICY "avaliacoes_leitura_publica"
ON avaliacoes FOR SELECT
TO authenticated
USING (TRUE);

-- Cliente só cria avaliação para seu próprio agendamento concluído
CREATE POLICY "avaliacoes_cliente_criar"
ON avaliacoes FOR INSERT
TO authenticated
WITH CHECK (
    cliente_id = auth.uid()
    AND agendamento_id IN (
        SELECT id FROM agendamentos
        WHERE cliente_id = auth.uid()
        AND status = 'concluido'
    )
);


-- ============================================================
-- POLICIES — PERFIS
-- ============================================================

-- Usuário vê apenas seu próprio perfil
CREATE POLICY "perfis_ver_proprio"
ON perfis FOR SELECT
TO authenticated
USING (id = auth.uid());

-- Admin vê todos
CREATE POLICY "perfis_admin_ver_tudo"
ON perfis FOR SELECT
TO authenticated
USING (
    EXISTS (SELECT 1 FROM perfis WHERE id = auth.uid() AND role = 'admin')
);
