-- PADARIA SANTO ANTÔNIO - BANCO SUPABASE
-- Cole este arquivo em: Supabase > SQL Editor > New query > Run

create extension if not exists pgcrypto;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'Padaria',
  price numeric(12,2) not null default 0 check (price >= 0),
  cost numeric(12,2) not null default 0 check (cost >= 0),
  stock integer not null default 0 check (stock >= 0),
  min_stock integer not null default 10 check (min_stock >= 0),
  sales integer not null default 0 check (sales >= 0),
  expiration_date date,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.financial_transactions (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('entrada','saida','despesa','compra','pagamento')),
  description text not null,
  category text,
  amount numeric(12,2) not null check (amount >= 0),
  supplier text,
  transaction_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table if not exists public.invoices (
  id uuid primary key default gen_random_uuid(),
  invoice_number text not null,
  invoice_date date not null default current_date,
  amount numeric(12,2) not null check (amount >= 0),
  supplier text not null,
  description text,
  category text,
  created_at timestamptz not null default now()
);

create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.products(id) on delete cascade,
  type text not null check (type in ('entrada','saida','ajuste')),
  quantity integer not null,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.price_history (
  id uuid primary key default gen_random_uuid(),
  product_id uuid references public.products(id) on delete cascade,
  old_price numeric(12,2) not null,
  new_price numeric(12,2) not null,
  changed_at timestamptz not null default now(),
  changed_by uuid references auth.users(id)
);

create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text,
  email text,
  document text,
  created_at timestamptz not null default now()
);

create table if not exists public.employees (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  role text,
  phone text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists products_set_updated_at on public.products;
create trigger products_set_updated_at
before update on public.products
for each row execute function public.set_updated_at();

create or replace function public.log_price_change()
returns trigger language plpgsql security definer as $$
begin
  if new.price is distinct from old.price then
    insert into public.price_history(product_id, old_price, new_price, changed_by)
    values (new.id, old.price, new.price, auth.uid());
  end if;
  return new;
end;
$$;

drop trigger if exists products_log_price_change on public.products;
create trigger products_log_price_change
after update of price on public.products
for each row execute function public.log_price_change();

alter table public.products enable row level security;
alter table public.financial_transactions enable row level security;
alter table public.invoices enable row level security;
alter table public.stock_movements enable row level security;
alter table public.price_history enable row level security;
alter table public.suppliers enable row level security;
alter table public.employees enable row level security;

-- Sistema administrativo de proprietário único: qualquer usuário autenticado pode gerenciar.
-- Se futuramente houver vários funcionários, podemos trocar por permissões por cargo.
do $$
declare t text;
begin
  foreach t in array array['products','financial_transactions','invoices','stock_movements','price_history','suppliers','employees']
  loop
    execute format('drop policy if exists "authenticated_all" on public.%I', t);
    execute format('create policy "authenticated_all" on public.%I for all to authenticated using (true) with check (true)', t);
  end loop;
end $$;

-- Dados iniciais (só entram se a tabela estiver vazia)
insert into public.products (name, category, price, cost, stock, min_stock, sales)
select * from (values
 ('Pão francês','Padaria',0.90,0.42,420,80,892),
 ('Pão de queijo','Salgados',4.50,2.10,38,40,344),
 ('Café coado','Bebidas',5.00,1.20,85,25,297),
 ('Sonho','Doces',7.50,3.40,22,25,181),
 ('Bolo de chocolate','Bolos',38.90,18.50,7,10,63),
 ('Refrigerante 2L','Bebidas',12.00,7.80,0,12,112)
) as v(name,category,price,cost,stock,min_stock,sales)
where not exists (select 1 from public.products limit 1);

insert into public.financial_transactions(type,description,category,amount,supplier,transaction_date)
select * from (values
 ('entrada','Venda balcão','Vendas',1380.40,null,current_date),
 ('saida','Fornecedor Santa Clara','Compras',842.70,'Santa Clara',current_date),
 ('entrada','Venda delivery','Vendas',624.00,null,current_date - 1),
 ('despesa','Conta de energia','Despesas fixas',1189.32,null,current_date - 2)
) as v(type,description,category,amount,supplier,transaction_date)
where not exists (select 1 from public.financial_transactions limit 1);

insert into public.invoices(invoice_number,invoice_date,amount,supplier,description,category)
select * from (values
 ('NF 004821',current_date,3480.20,'Distribuidora Minas','Compra de mercadorias','Compras'),
 ('NF 004779',current_date - 2,1245.90,'Laticínios Serra Azul','Laticínios','Insumos'),
 ('NF 004744',current_date - 5,2110.00,'Bebidas Regional','Bebidas','Bebidas')
) as v(invoice_number,invoice_date,amount,supplier,description,category)
where not exists (select 1 from public.invoices limit 1);
