-- ═══════════════════════════════════════════════════════════════════════════════
-- SECURITY HARDENING (aplicar DEPOIS de 20260729000011_security_fixes)
-- 1. user_profiles: UPDATE direto só altera display_name (role, empresa_id e permissions travados)
-- 2. user_profiles: sem INSERT direto pelo client (perfil nasce via trigger / admin_create_user)
-- 3. subscribers: sem INSERT/UPDATE pelo client (plano só muda via Edge Function com service_role)
-- 4. admin_create_user: remove a sobrecarga antiga de 4 parâmetros (sem validação de empresa ativa)
-- 5. list_eternal_subscribers e count_processos_mes: passam a validar o chamador
-- 6. EXECUTE das funções SECURITY DEFINER: revogado de PUBLIC/anon
-- ═══════════════════════════════════════════════════════════════════════════════

-- Garante a ordem: a versão de 5 parâmetros vem da migration 20260729000011.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'admin_create_user' AND p.pronargs = 5
  ) THEN
    RAISE EXCEPTION 'Aplique 20260729000011_security_fixes antes desta migration';
  END IF;
END $$;

-- ─── 1. user_profiles: UPDATE trava role, empresa_id e permissions ────────────
DROP POLICY IF EXISTS "profile_update_display_name_only" ON public.user_profiles;

CREATE POLICY "profile_update_display_name_only" ON public.user_profiles
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (
    auth.uid() = user_id
    AND role = public.get_user_role()
    AND empresa_id IS NOT DISTINCT FROM public.get_current_empresa_id()
    AND permissions IS NOT DISTINCT FROM (
      SELECT up.permissions FROM public.user_profiles up WHERE up.user_id = auth.uid()
    )
  );

-- ─── 2. user_profiles: sem INSERT direto ──────────────────────────────────────
DROP POLICY IF EXISTS "profile_insert_own" ON public.user_profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.user_profiles;

-- ─── 3. subscribers: sem escrita pelo client ──────────────────────────────────
-- SELECT continua: select_own_subscription e admin_view_all_subscribers.
DROP POLICY IF EXISTS "secure_insert_subscription" ON public.subscribers;
DROP POLICY IF EXISTS "secure_update_subscription" ON public.subscribers;

-- ─── 4. admin_create_user: remove a versão antiga de 4 parâmetros ─────────────
DROP FUNCTION IF EXISTS public.admin_create_user(text, text, text, uuid);

-- ─── 5a. list_eternal_subscribers: só super_admin ─────────────────────────────
CREATE OR REPLACE FUNCTION public.list_eternal_subscribers()
RETURNS TABLE(email text, user_id uuid, subscribed boolean, subscription_end timestamptz, updated_at timestamptz)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF public.get_user_role()::TEXT IS DISTINCT FROM 'super_admin' THEN
    RAISE EXCEPTION 'Acesso negado';
  END IF;

  RETURN QUERY
    SELECT s.email, s.user_id, s.subscribed, s.subscription_end, s.updated_at
      FROM public.subscribers s
     WHERE s.subscription_tier = 'ETERNAL'
     ORDER BY s.updated_at DESC;
END;
$$;

-- ─── 5b. count_processos_mes: só o próprio usuário (ou super_admin) ───────────
CREATE OR REPLACE FUNCTION public.count_processos_mes(target_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  emp_id UUID;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Acesso negado';
  END IF;

  IF target_user_id IS DISTINCT FROM auth.uid()
     AND public.get_user_role()::TEXT IS DISTINCT FROM 'super_admin' THEN
    RAISE EXCEPTION 'Acesso negado';
  END IF;

  SELECT empresa_id INTO emp_id FROM public.user_profiles WHERE user_id = target_user_id;
  IF emp_id IS NULL THEN RETURN 0; END IF;

  RETURN (
    SELECT COUNT(*)::INTEGER FROM public.processos
    WHERE empresa_id = emp_id
      AND created_at >= date_trunc('month', NOW())
      AND created_at <  date_trunc('month', NOW()) + INTERVAL '1 month'
  );
END;
$$;

-- ─── 6. EXECUTE das funções SECURITY DEFINER ──────────────────────────────────
-- RPCs chamadas pelo app: só usuário logado (cada uma valida o papel por dentro).
DO $$
DECLARE
  f text;
BEGIN
  FOREACH f IN ARRAY ARRAY[
    'public.admin_ban_user(uuid)',
    'public.admin_unban_user(uuid)',
    'public.admin_create_user(text, text, text, uuid, text)',
    'public.admin_update_user(uuid, text, text, text)',
    'public.admin_update_user_role(uuid, text)',
    'public.assign_eternal_plan(text)',
    'public.revoke_eternal_plan(text)',
    'public.list_eternal_subscribers()',
    'public.list_all_users()',
    'public.count_processos_mes(uuid)',
    'public.get_my_plano()',
    'public.supermaster_create_empresa(text, text, text, text, text, text)',
    'public.supermaster_list_empresa_users(uuid)',
    'public.supermaster_list_empresas()',
    'public.supermaster_update_empresa(uuid, text, text, text, boolean)'
  ] LOOP
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END LOOP;
END $$;

-- Helpers usados pelas policies de RLS: precisam continuar executáveis por anon e authenticated.
REVOKE EXECUTE ON FUNCTION public.get_current_empresa_id() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_user_role(uuid)      FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.has_permission(text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_current_empresa_id()   TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_role(uuid)        TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.has_permission(text, text) TO anon, authenticated, service_role;

-- Funções de trigger: não são chamadas via API.
REVOKE EXECUTE ON FUNCTION public.generate_protocolo()        FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.handle_new_user_profile()   FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.set_empresa_id_from_user()  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_updated_at_column()  FROM PUBLIC, anon, authenticated;

-- Funções futuras em public não nascem executáveis por anon/PUBLIC.
ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC, anon;
