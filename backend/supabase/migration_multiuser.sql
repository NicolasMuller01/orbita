-- Migración Paso 1: Soporte Multi-Usuario (user_id) en Órbita

alter table public.expenses
  add column if not exists user_id uuid;

alter table public.investments
  add column if not exists user_id uuid;

alter table public.wallet_connections
  add column if not exists user_id uuid;

alter table public.whatsapp_links
  add column if not exists user_id uuid;

create index if not exists expenses_user_date_idx on public.expenses (user_id, date desc);
create index if not exists investments_user_idx on public.investments (user_id);
create index if not exists whatsapp_links_user_idx on public.whatsapp_links (user_id);
