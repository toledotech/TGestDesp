-- ═══════════════════════════════════════════════════════════════════════════════
-- PERFORMANCE E POLICIES (aplicar depois de 20260730000001_security_hardening)
-- 1. Índices nas 20 chaves estrangeiras sem índice (inclui empresa_id, usado por toda policy)
-- 2. Policies sem reavaliar auth.uid() por linha: (select auth.uid())
-- 3. subscribers: uma única policy de SELECT (antes eram duas permissivas)
-- 4. subscription_plans: admin_manage_plans deixa de rodar nos SELECT
-- 5. get_user_role(uuid): consultar o papel de OUTRO usuário só é permitido a super_admin
-- ═══════════════════════════════════════════════════════════════════════════════

-- ─── 1. Índices em chaves estrangeiras ────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_clientes_empresa_id               ON public.clientes (empresa_id);
CREATE INDEX IF NOT EXISTS idx_clientes_user_id_fk               ON public.clientes (user_id);
CREATE INDEX IF NOT EXISTS idx_compromissos_cliente_id           ON public.compromissos (cliente_id);
CREATE INDEX IF NOT EXISTS idx_compromissos_empresa_id           ON public.compromissos (empresa_id);
CREATE INDEX IF NOT EXISTS idx_compromissos_user_id              ON public.compromissos (user_id);
CREATE INDEX IF NOT EXISTS idx_creditos_lojas_empresa_id         ON public.creditos_lojas (empresa_id);
CREATE INDEX IF NOT EXISTS idx_creditos_lojas_processo_id        ON public.creditos_lojas (processo_id);
CREATE INDEX IF NOT EXISTS idx_lojas_empresa_id                  ON public.lojas (empresa_id);
CREATE INDEX IF NOT EXISTS idx_processos_cliente_id              ON public.processos (cliente_id);
CREATE INDEX IF NOT EXISTS idx_processos_user_id_fk              ON public.processos (user_id);
CREATE INDEX IF NOT EXISTS idx_processos_veiculo_id              ON public.processos (veiculo_id);
CREATE INDEX IF NOT EXISTS idx_subscribers_user_id               ON public.subscribers (user_id);
CREATE INDEX IF NOT EXISTS idx_subscription_plans_user_id        ON public.subscription_plans (user_id);
CREATE INDEX IF NOT EXISTS idx_transacoes_financeiras_cliente_id ON public.transacoes_financeiras (cliente_id);
CREATE INDEX IF NOT EXISTS idx_transacoes_financeiras_processo_id ON public.transacoes_financeiras (processo_id);
CREATE INDEX IF NOT EXISTS idx_transacoes_financeiras_empresa_id ON public.transacoes_financeiras (empresa_id);
CREATE INDEX IF NOT EXISTS idx_user_profiles_empresa_id          ON public.user_profiles (empresa_id);
CREATE INDEX IF NOT EXISTS idx_veiculos_cliente_id               ON public.veiculos (cliente_id);
CREATE INDEX IF NOT EXISTS idx_veiculos_empresa_id               ON public.veiculos (empresa_id);
CREATE INDEX IF NOT EXISTS idx_veiculos_user_id_fk               ON public.veiculos (user_id);

-- ─── 2. user_profiles: auth.uid() avaliado uma vez por consulta ───────────────
DROP POLICY IF EXISTS "profile_select_own" ON public.user_profiles;
CREATE POLICY "profile_select_own" ON public.user_profiles
  FOR SELECT USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "profile_update_display_name_only" ON public.user_profiles;
CREATE POLICY "profile_update_display_name_only" ON public.user_profiles
  FOR UPDATE
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND role = public.get_user_role()
    AND empresa_id IS NOT DISTINCT FROM public.get_current_empresa_id()
    AND permissions IS NOT DISTINCT FROM (
      SELECT up.permissions FROM public.user_profiles up WHERE up.user_id = (SELECT auth.uid())
    )
  );

-- ─── 3. subscribers: uma policy de SELECT ─────────────────────────────────────
DROP POLICY IF EXISTS "select_own_subscription" ON public.subscribers;
DROP POLICY IF EXISTS "admin_view_all_subscribers" ON public.subscribers;
CREATE POLICY "subscribers_select" ON public.subscribers
  FOR SELECT USING (
    user_id = (SELECT auth.uid())
    OR email = (SELECT auth.email())
    OR (SELECT public.get_user_role()) = 'admin'
  );

-- ─── 4. subscription_plans: gerenciar planos só em escrita ────────────────────
-- SELECT continua aberto pela policy view_all_plans.
DROP POLICY IF EXISTS "admin_manage_plans" ON public.subscription_plans;
CREATE POLICY "admin_insert_plans" ON public.subscription_plans
  FOR INSERT WITH CHECK ((SELECT public.has_permission('configuracoes', 'write')));
CREATE POLICY "admin_update_plans" ON public.subscription_plans
  FOR UPDATE
  USING ((SELECT public.has_permission('configuracoes', 'write')))
  WITH CHECK ((SELECT public.has_permission('configuracoes', 'write')));
CREATE POLICY "admin_delete_plans" ON public.subscription_plans
  FOR DELETE USING ((SELECT public.has_permission('configuracoes', 'write')));

-- ─── 5. get_user_role(uuid): sem consulta ao papel de terceiros ────────────────
-- Sem argumento (ou com o próprio id) continua igual. Para outro usuário, só super_admin obtém o papel;
-- os demais recebem NULL. Nenhuma função do schema nem o app chamam com argumento.
CREATE OR REPLACE FUNCTION public.get_user_role(target_user_id uuid DEFAULT NULL::uuid)
RETURNS user_role
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT p.role
    FROM public.user_profiles p
   WHERE p.user_id = COALESCE(target_user_id, auth.uid())
     AND (
       target_user_id IS NULL
       OR target_user_id = auth.uid()
       OR EXISTS (
         SELECT 1 FROM public.user_profiles s
          WHERE s.user_id = auth.uid() AND s.role = 'super_admin'
       )
     );
$$;
