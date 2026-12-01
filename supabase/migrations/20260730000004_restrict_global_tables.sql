-- ═══════════════════════════════════════════════════════════════════════════════
-- Fecha dois acessos entre empresas (tenants) em tabelas globais.
-- 1. subscription_plans é global (sem empresa_id): qualquer admin de empresa, por ter
--    configuracoes.write, podia criar, alterar e apagar os planos de todas. Escrita só super_admin.
-- 2. subscribers: o ramo "admin" lia as linhas de TODAS as empresas (e-mail, plano, stripe_customer_id).
--    Agora cada usuário lê só a própria assinatura; super_admin lê todas.
-- ═══════════════════════════════════════════════════════════════════════════════

-- ─── 1. subscription_plans: escrita só super_admin (SELECT segue aberto em view_all_plans) ───
DROP POLICY IF EXISTS "admin_insert_plans" ON public.subscription_plans;
DROP POLICY IF EXISTS "admin_update_plans" ON public.subscription_plans;
DROP POLICY IF EXISTS "admin_delete_plans" ON public.subscription_plans;

CREATE POLICY "super_admin_insert_plans" ON public.subscription_plans
  FOR INSERT WITH CHECK ((SELECT public.get_user_role()) = 'super_admin');
CREATE POLICY "super_admin_update_plans" ON public.subscription_plans
  FOR UPDATE
  USING ((SELECT public.get_user_role()) = 'super_admin')
  WITH CHECK ((SELECT public.get_user_role()) = 'super_admin');
CREATE POLICY "super_admin_delete_plans" ON public.subscription_plans
  FOR DELETE USING ((SELECT public.get_user_role()) = 'super_admin');

-- ─── 2. subscribers: dono da linha ou super_admin ─────────────────────────────
DROP POLICY IF EXISTS "subscribers_select" ON public.subscribers;
CREATE POLICY "subscribers_select" ON public.subscribers
  FOR SELECT USING (
    user_id = (SELECT auth.uid())
    OR email = (SELECT auth.email())
    OR (SELECT public.get_user_role()) = 'super_admin'
  );
