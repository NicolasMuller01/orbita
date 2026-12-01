-- Esquema completo para Órbita en Supabase

-- 1. Gastos (Manual, WhatsApp, Mercado Pago)
create table if not exists public.expenses (
  id text primary key,
  title text not null,
  amount double precision not null,
  currency text not null check (currency in ('ARS', 'USD')),
  category text not null,
  source text not null check (source in ('WhatsApp', 'Mercado Pago', 'Manual')),
  note text not null default '',
  phone_number text,
  date timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists expenses_date_idx on public.expenses (date desc);

-- 2. Inversiones (Cripto, Acciones, ETFs)
create table if not exists public.investments (
  id text primary key,
  symbol text not null,
  name text not null,
  asset_type text not null check (asset_type in ('Cripto', 'Acción / ETF')),
  quantity double precision not null,
  average_buy_price_usd double precision not null,
  last_known_price_usd double precision not null,
  last_updated timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- 3. Billeteras conectadas (Mercado Pago y futuras)
create table if not exists public.wallet_connections (
  provider text primary key,
  access_token text not null,
  refresh_token text,
  expires_at timestamptz,
  updated_at timestamptz not null default now()
);

-- 4. Números de WhatsApp vinculados
create table if not exists public.whatsapp_links (
  phone_number text primary key,
  verified boolean not null default true,
  created_at timestamptz not null default now()
);

-- Seguridad: habilitar Row Level Security (el backend usa service_role)
alter table public.expenses enable row level security;
alter table public.investments enable row level security;
alter table public.wallet_connections enable row level security;
alter table public.whatsapp_links enable row level security;
