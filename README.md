# GestDesp — Sistema de Gestão para Despachantes

Sistema web completo para gestão empresarial de despachantes.

## Funcionalidades

- Gestão de processos
- Cadastro de clientes e veículos
- Financeiro e relatórios
- Agenda e prazos
- Notificações
- Controle de usuários com perfis (Super Admin, Administrador, Funcionário)
- Assinatura e planos

## Tecnologias

- React 19 + TypeScript
- TanStack Start (SSR) e TanStack Router
- Supabase (banco de dados + autenticação)
- Tailwind CSS 4 + shadcn/ui

## Como rodar localmente

```sh
npm install
cp .env.example .env   # preencha as variáveis VITE_SUPABASE_*
npm run dev
```

Verificações: `npm run typecheck`, `npm run lint`, `npm run build` e `npm test`.

## Acesso

**Produção:** https://tgestdesp.vercel.app

