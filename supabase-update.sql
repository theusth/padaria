-- PADARIA SANTO ANTÔNIO — ATUALIZAÇÃO PARA LIBERAR TODOS OS MÓDULOS
-- IMPORTANTE: no SQL Editor selecione Run as -> postgres (Superuser)
-- Execute este arquivo inteiro UMA VEZ.

-- Completa colunas que podem estar faltando nas tabelas já criadas.
alter table if exists public.products add column if not exists expiration_date date;
alter table if exists public.products add column if not exists updated_at timestamptz default now();
alter table if exists public.employees add column if not exists active boolean default true;
alter table if exists public.suppliers add column if not exists document text;

-- Movimentações de estoque sem FK, para funcionar tanto com IDs bigint quanto UUID.
create table if not exists public.stock_movements (
  id bigint generated always as identity primary key,
  product_id text,
  product_name text,
  type text not null check (type in ('entrada','saida','ajuste')),
  quantity integer not null default 0,
  note text,
  created_at timestamptz not null default now()
);

-- Configurações do painel.
create table if not exists public.app_settings (
  id integer primary key default 1 check (id = 1),
  bakery_name text default 'Padaria Santo Antônio',
  phone text,
  whatsapp text,
  address text,
  opening_hours text default 'Seg–Sáb • 06:00 às 20:00',
  low_stock_alert boolean default true,
  sales_drop_alert boolean default true,
  expiry_alert boolean default true,
  updated_at timestamptz default now()
);

insert into public.app_settings (id) values (1) on conflict (id) do nothing;

-- RLS: libera o painel somente para usuários autenticados.
alter table public.products enable row level security;
alter table public.financial_transactions enable row level security;
alter table public.invoices enable row level security;
alter table public.price_history enable row level security;
alter table public.employees enable row level security;
alter table public.suppliers enable row level security;
alter table public.stock_movements enable row level security;
alter table public.app_settings enable row level security;

drop policy if exists "admin_authenticated" on public.products;
create policy "admin_authenticated" on public.products for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.financial_transactions;
create policy "admin_authenticated" on public.financial_transactions for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.invoices;
create policy "admin_authenticated" on public.invoices for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.price_history;
create policy "admin_authenticated" on public.price_history for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.employees;
create policy "admin_authenticated" on public.employees for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.suppliers;
create policy "admin_authenticated" on public.suppliers for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.stock_movements;
create policy "admin_authenticated" on public.stock_movements for all to authenticated using (true) with check (true);

drop policy if exists "admin_authenticated" on public.app_settings;
create policy "admin_authenticated" on public.app_settings for all to authenticated using (true) with check (true);

-- Garante as permissões de API para o usuário logado.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.products to authenticated;
grant select, insert, update, delete on public.financial_transactions to authenticated;
grant select, insert, update, delete on public.invoices to authenticated;
grant select, insert, update, delete on public.price_history to authenticated;
grant select, insert, update, delete on public.employees to authenticated;
grant select, insert, update, delete on public.suppliers to authenticated;
grant select, insert, update, delete on public.stock_movements to authenticated;
grant select, insert, update, delete on public.app_settings to authenticated;
grant usage, select on all sequences in schema public to authenticated;
