-- ═══════════════════════════════════════════════════════════════════════════════
-- Corrige a policy de UPDATE de user_profiles criada em 20260730000002.
-- O (SELECT auth.uid()) aninhado na subconsulta de permissions disparava
-- "infinite recursion detected in policy for relation user_profiles": nenhum usuário
-- conseguia alterar o próprio display_name. A subconsulta vira uma função
-- SECURITY DEFINER, que não passa pelo RLS da própria tabela.
-- ═══════════════════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.get_my_permissions()
RETURNS jsonb
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT permissions FROM public.user_profiles WHERE user_id = auth.uid();
$$;

REVOKE EXECUTE ON FUNCTION public.get_my_permissions() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_permissions() TO authenticated, service_role;

DROP POLICY IF EXISTS "profile_update_display_name_only" ON public.user_profiles;
CREATE POLICY "profile_update_display_name_only" ON public.user_profiles
  FOR UPDATE
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND role = public.get_user_role()
    AND empresa_id IS NOT DISTINCT FROM public.get_current_empresa_id()
    AND permissions IS NOT DISTINCT FROM (SELECT public.get_my_permissions())
  );
