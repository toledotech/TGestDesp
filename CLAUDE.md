# CLAUDE.md — GestDesp (TGestDesp)

Regras gerais (segurança do Supabase, fluxo de trabalho, o que nunca fazer) estão no template em `D:\Projetos\CLAUDE.md` e valem aqui. Este arquivo traz só o que é específico deste projeto.

## Projeto

- **O que é:** sistema web para despachantes: processos, clientes, veículos, prazos, agenda, financeiro, relatórios, lojas parceiras, notificações, usuários com perfis e planos de assinatura.
- **Estágio:** no ar em produção, mas **sem clientes ativos ainda** (a empresa ETERNAL é do próprio dono). Mesmo assim, trate o banco como produção: migrations só versionadas e policies revisadas.
- **Produção:** https://tgestdesp.vercel.app (Vercel, projeto `tgestdesp`). **Supabase:** projeto `gestdesp`, ref `lmjewdntkwfviawpgxud` (sa-east-1), em uma organização separada de `tgestevent`/`tgestloja`.

## Stack (diferenças do template)

- **TanStack Start + TanStack Router** (SSR com Nitro), não Vite SPA com React Router. Rotas em `src/routes/`; as telas ficam em `src/pages/` e as rotas só as montam. `src/routeTree.gen.ts` é gerado: não editar.
- React 19, Tailwind 4 (tokens no `index.css`), shadcn/ui, Sentry (só ativa com `VITE_SENTRY_DSN`), Vitest.
- Gerenciador de pacotes: **npm** (`package-lock.json`). `bun.lockb` é resto antigo.
- Build na Vercel usa o preset `vercel` do Nitro (`vite.config.ts`). Não recolocar o rewrite SPA no `vercel.json`: com SSR não existe `index.html`.
- `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY` e `VITE_SUPABASE_PROJECT_ID` estão na Vercel (Production, Preview e Development). `.env` fica fora do Git.

## Comandos

```bash
npm run dev         # servidor local (porta 8080)
npm run typecheck   # tsc --noEmit
npm run lint        # eslint (hoje: 0 problemas, mantenha assim)
npm run build
npm run test        # vitest
```

Antes de dizer que terminou: `typecheck`, `lint`, `build` e `test`.

## Multi-tenant e papéis

- Toda tabela de dados tem `empresa_id`. As policies usam `get_current_empresa_id()`. O `empresa_id` (e o `numero_protocolo` de `processos`) é preenchido por **trigger** no INSERT; por isso o tipo gerado o exige e o código usa `semEmpresaId` (`src/lib/supabase-helpers.ts`). Não espalhe `as any` nos inserts.
- Papéis (`user_role`): `super_admin`, `admin`, `gerente`, `funcionario`, `usuario`. Menu e telas por papel em `AppSidebar.tsx` e `usePermissions`.
- `user_profiles`: o usuário só altera o próprio `display_name`. `role`, `empresa_id` e `permissions` mudam apenas por RPC `SECURITY DEFINER` (`admin_*`, `supermaster_*`), que validam o papel do chamador.
- **Não referencie `user_profiles` dentro de uma policy de `user_profiles`** (nem com `(select auth.uid())` aninhado): dá "infinite recursion detected in policy". Use uma função `SECURITY DEFINER` (`get_user_role`, `get_current_empresa_id`, `get_my_permissions`).
- `get_user_role(uuid)` só devolve o papel de outro usuário para `super_admin`; para os demais retorna `NULL`.
- **Tabelas globais** (`subscription_plans`, `subscribers`) não têm `empresa_id`: nenhuma policy pode liberar acesso a `admin` de empresa, senão ele atinge todas as empresas. Escrita em planos e leitura de todos os assinantes são só `super_admin`; cada usuário lê a própria assinatura.
- `subscribers` não aceita escrita pelo client. Plano muda por RPC (`assign_eternal_plan`/`revoke_eternal_plan`) ou Edge Function com `service_role`.
- Função `SECURITY DEFINER` nova: `REVOKE EXECUTE ... FROM PUBLIC, anon`, `GRANT` só a `authenticated`, e validar o papel dentro dela. Os padrões do schema `public` já revogam de `anon`.

## Planos

`Freemium` (25 processos/mês), `Básico` (50), `Premium` (200), `Enterprise` e `ETERNAL` (ilimitados). Limites em `usePlanLimits.ts` (`PLANO_LIMITE_PROCESSOS`). `ETERNAL` é manual e não aparece na lista pública (`is_public = false`).

## Banco e migrations

- Migrations em `supabase/migrations/`. Algumas foram aplicadas com a data de aplicação, não a do arquivo, então o histórico remoto pode divergir dos nomes. Confira com `list_migrations` antes de assumir.
- Tipos em `src/integrations/supabase/types.ts` são gerados do banco; ao mudar o schema, regenere (MCP `generate_typescript_types`).
- Edge Functions (`check-subscription`, `create-checkout`, `customer-portal`) **não estão implantadas**. O app trata isso como "Stripe não configurado" e lê o plano de `subscribers`. **Não implante a `check-subscription` como está:** ela sobrescreve `subscribers` com `subscribed=false` e `tier=null` para quem não tem cliente no Stripe, apagando planos manuais (ETERNAL, Freemium).

## Convenções deste repositório

- Erros: `catch (err)` + `getErrorMessage(err)` (`src/lib/errors.ts`). Sem `catch (err: any)`.
- Efeitos de carga: função `fetch*` em `useCallback` declarada **antes** do `useEffect`, dependendo dela. Única exceção a `exhaustive-deps`: `useRelatorios` (comentada no código).
- `eslint`: `react-refresh/only-export-components` está desligado só em `src/components/ui` (padrão do shadcn).
- Gráficos do recharts: tipos de tooltip/label em `src/components/relatorios/chart-types.ts`.

## Pendências conhecidas

- Ativar "leaked password protection" no Auth do Supabase (painel).
- `zod` com vulnerabilidade de severidade alta (ver `npm audit`).
- Cobertura de testes baixa; não há teste de fluxo logado.
- Stripe não ativado (ver Edge Functions acima).
