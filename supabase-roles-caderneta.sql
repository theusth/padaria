-- PADARIA SANTO ANTÔNIO — PERFIS + BALCONISTA + CONTADORA + CADERNETA
-- Rode como postgres (Superuser) no Supabase SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  role text not null default 'balconista' check (role in ('admin','balconista','contadora')),
  updated_at timestamptz not null default now()
);

-- Cria perfil automaticamente para novos usuários.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,name,role)
  values(new.id, coalesce(new.raw_user_meta_data->>'name', new.email), coalesce(new.raw_user_meta_data->>'role','balconista'))
  on conflict(id) do nothing;
  return new;
end;$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Garante perfil para usuários que já existiam.
insert into public.profiles(id,name,role)
select id, email, case when email='matheuscpff@gmail.com' then 'admin' else 'balconista' end
from auth.users on conflict(id) do nothing;

-- Seu usuário principal vira administrador.
update public.profiles p set role='admin',name=coalesce(nullif(name,''),'Matheus')
from auth.users u where p.id=u.id and u.email='matheuscpff@gmail.com';

create table if not exists public.credit_customers (
  id bigint generated always as identity primary key,
  name text not null,
  phone text,
  document text,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.credit_entries (
  id bigint generated always as identity primary key,
  customer_id bigint not null references public.credit_customers(id) on delete cascade,
  entry_type text not null check(entry_type in ('fiado','pagamento')),
  description text,
  amount numeric(12,2) not null check(amount>0),
  notes text,
  operator_id uuid references auth.users(id) on delete set null,
  operator_name text,
  operator_email text,
  created_at timestamptz not null default now()
);
create index if not exists credit_entries_customer_idx on public.credit_entries(customer_id,created_at desc);

-- Helper de função do usuário logado.
create or replace function public.current_role()
returns text language sql stable security definer set search_path=public as $$
  select role from public.profiles where id=auth.uid();
$$;

alter table public.profiles enable row level security;
alter table public.credit_customers enable row level security;
alter table public.credit_entries enable row level security;

-- Perfis: usuário lê o próprio; admin lê/edita todos.
drop policy if exists profiles_read on public.profiles;
create policy profiles_read on public.profiles for select to authenticated using (id=auth.uid() or public.current_role()='admin');
drop policy if exists profiles_admin_write on public.profiles;
create policy profiles_admin_write on public.profiles for all to authenticated using (public.current_role()='admin') with check(public.current_role()='admin');

-- Caderneta: admin e balconista podem usar; contadora não precisa acessar.
drop policy if exists credit_customers_access on public.credit_customers;
create policy credit_customers_access on public.credit_customers for all to authenticated
using (public.current_role() in ('admin','balconista')) with check(public.current_role() in ('admin','balconista'));
drop policy if exists credit_entries_access on public.credit_entries;
create policy credit_entries_access on public.credit_entries for all to authenticated
using (public.current_role() in ('admin','balconista')) with check(public.current_role() in ('admin','balconista'));

-- Restringe módulos sensíveis por perfil. Primeiro remove policies amplas antigas, depois cria específicas.
do $$ begin
  if to_regclass('public.products') is not null then
    execute 'alter table public.products enable row level security';
    execute 'drop policy if exists admin_authenticated on public.products';
    execute 'drop policy if exists products_role on public.products';
    execute $sql$create policy products_role on public.products for all to authenticated using (public.current_role()='admin') with check(public.current_role()='admin')$sql$;
  end if;
  if to_regclass('public.financial_transactions') is not null then
    execute 'alter table public.financial_transactions enable row level security';
    execute 'drop policy if exists admin_authenticated on public.financial_transactions';
    execute 'drop policy if exists finance_role on public.financial_transactions';
    execute $sql$create policy finance_role on public.financial_transactions for all to authenticated using (public.current_role() in ('admin','contadora')) with check(public.current_role() in ('admin','contadora'))$sql$;
  end if;
  if to_regclass('public.invoices') is not null then
    execute 'alter table public.invoices enable row level security';
    execute 'drop policy if exists admin_authenticated on public.invoices';
    execute 'drop policy if exists invoices_role on public.invoices';
    execute $sql$create policy invoices_role on public.invoices for all to authenticated using (public.current_role() in ('admin','contadora')) with check(public.current_role() in ('admin','contadora'))$sql$;
  end if;
  if to_regclass('public.suppliers') is not null then
    execute 'alter table public.suppliers enable row level security';
    execute 'drop policy if exists admin_authenticated on public.suppliers';
    execute 'drop policy if exists suppliers_role on public.suppliers';
    execute $sql$create policy suppliers_role on public.suppliers for all to authenticated using (public.current_role() in ('admin','contadora')) with check(public.current_role() in ('admin','contadora'))$sql$;
  end if;
  if to_regclass('public.app_settings') is not null then
    execute 'alter table public.app_settings enable row level security';
    execute 'drop policy if exists admin_authenticated on public.app_settings';
    execute 'drop policy if exists settings_admin on public.app_settings';
    execute $sql$create policy settings_admin on public.app_settings for all to authenticated using (public.current_role()='admin') with check(public.current_role()='admin')$sql$;
  end if;
end $$;

grant usage on schema public to authenticated;
grant select on public.profiles to authenticated;
grant select,insert,update,delete on public.credit_customers to authenticated;
grant select,insert,update,delete on public.credit_entries to authenticated;
grant usage,select on all sequences in schema public to authenticated;

-- COMO DEFINIR FUNÇÕES DEPOIS DE CRIAR OS USUÁRIOS NO AUTH:
-- update public.profiles set role='balconista', name='Nome da balconista' where id=(select id from auth.users where email='balcao@padaria.com');
-- update public.profiles set role='contadora', name='Nome da contadora' where id=(select id from auth.users where email='contadora@padaria.com');
-- update public.profiles set role='admin' where id=(select id from auth.users where email='SEU_EMAIL');
