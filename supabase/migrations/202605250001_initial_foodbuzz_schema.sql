create extension if not exists vector;
create extension if not exists postgis;
create extension if not exists pgcrypto;

create type public.user_role as enum ('restaurant', 'creator', 'admin');
create type public.boost_status as enum ('draft', 'preparing', 'invites_sent', 'live', 'completed', 'cancelled');
create type public.invite_status as enum ('pending', 'accepted', 'rejected', 'post_submitted', 'verified');
create type public.validation_status as enum ('pending', 'approved', 'rejected');
create type public.sync_status as enum ('success', 'failed', 'pending');

create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  role public.user_role not null,
  onboarding_complete boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.restaurants (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.users(id) on delete cascade,
  name text not null,
  cuisine text not null,
  description text not null default '',
  address text not null default '',
  location geography(point, 4326),
  operating_hours jsonb not null default '{}'::jsonb,
  social_links jsonb not null default '{}'::jsonb,
  settings jsonb not null default '{}'::jsonb,
  embedding vector(1536),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.influencers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  display_name text not null,
  bio text not null default '',
  location geography(point, 4326),
  food_interests text[] not null default '{}',
  content_niches text[] not null default '{}',
  posting_availability jsonb not null default '{}'::jsonb,
  validation_status public.validation_status not null default 'pending',
  engagement_quality numeric(5,4) not null default 0,
  follower_quality numeric(5,4) not null default 0,
  availability_score numeric(5,4) not null default 0,
  past_campaign_performance numeric(5,4) not null default 0,
  embedding vector(1536),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.boosts (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  objective text not null,
  budget_cents integer not null check (budget_cents >= 0),
  estimated_reach integer not null default 0,
  status public.boost_status not null default 'draft',
  recommended_creator_ids uuid[] not null default '{}',
  match_cache jsonb not null default '[]'::jsonb,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.boost_invites (
  id uuid primary key default gen_random_uuid(),
  boost_id uuid not null references public.boosts(id) on delete cascade,
  influencer_id uuid not null references public.influencers(id) on delete cascade,
  status public.invite_status not null default 'pending',
  post_url text,
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  unique (boost_id, influencer_id)
);

create table public.transactions (
  id uuid primary key default gen_random_uuid(),
  boost_id uuid not null references public.boosts(id) on delete cascade,
  stripe_checkout_session_id text,
  stripe_payment_intent_id text,
  amount_cents integer not null,
  currency text not null default 'usd',
  status text not null default 'pending_authorization',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.creator_payouts (
  id uuid primary key default gen_random_uuid(),
  boost_invite_id uuid not null references public.boost_invites(id) on delete cascade,
  amount_cents integer not null,
  status text not null default 'pending',
  admin_notes text,
  marked_paid_by uuid references public.users(id),
  marked_paid_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.pos_connections (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  provider text not null default 'square',
  merchant_id text,
  encrypted_access_token text,
  encrypted_refresh_token text,
  status text not null default 'connected',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (restaurant_id, provider)
);

create table public.pos_order_aggregates (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  provider text not null default 'square',
  window_start timestamptz not null,
  window_end timestamptz not null,
  order_count integer not null default 0,
  revenue_cents integer not null default 0,
  average_ticket_cents integer not null default 0,
  created_at timestamptz not null default now(),
  unique (restaurant_id, provider, window_start, window_end)
);

create table public.restaurant_traffic_baselines (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants(id) on delete cascade,
  weekday integer not null check (weekday between 1 and 7),
  hour integer not null check (hour between 0 and 23),
  average_order_count numeric(10,2) not null default 0,
  average_revenue_cents numeric(12,2) not null default 0,
  sample_size integer not null default 0,
  generated_at timestamptz not null default now(),
  unique (restaurant_id, weekday, hour)
);

create table public.phyllo_accounts (
  id uuid primary key default gen_random_uuid(),
  influencer_id uuid not null references public.influencers(id) on delete cascade,
  phyllo_account_id text not null,
  platform text not null,
  username text,
  status text not null default 'connected',
  raw_profile jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  unique (phyllo_account_id)
);

create table public.creator_metrics_snapshots (
  id uuid primary key default gen_random_uuid(),
  influencer_id uuid not null references public.influencers(id) on delete cascade,
  platform text not null,
  follower_count integer not null default 0,
  engagement_rate numeric(8,4) not null default 0,
  authenticity_score numeric(5,4) not null default 0,
  raw_metrics jsonb not null default '{}'::jsonb,
  captured_at timestamptz not null default now()
);

create table public.support_tickets (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid references public.users(id) on delete set null,
  channel text not null default 'sms',
  subject text not null,
  body text not null default '',
  status text not null default 'open',
  assigned_admin_id uuid references public.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.integration_sync_logs (
  id uuid primary key default gen_random_uuid(),
  provider text not null,
  operation text not null,
  status public.sync_status not null default 'pending',
  related_restaurant_id uuid references public.restaurants(id) on delete set null,
  related_influencer_id uuid references public.influencers(id) on delete set null,
  payload_summary jsonb not null default '{}'::jsonb,
  error_message text,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.users
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.current_user_role()
returns public.user_role
language sql
stable
security definer
set search_path = public
as $$
  select role from public.users where id = auth.uid();
$$;

create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.users (id, email, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce((new.raw_user_meta_data ->> 'role')::public.user_role, 'restaurant')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_auth_user();

create or replace function public.calculate_creator_score(
  content_similarity numeric,
  proximity_score numeric,
  engagement_quality numeric,
  follower_quality numeric,
  availability numeric,
  past_performance numeric
)
returns numeric
language sql
immutable
as $$
  select greatest(0, least(1, content_similarity)) * 0.30
       + greatest(0, least(1, proximity_score)) * 0.20
       + greatest(0, least(1, engagement_quality)) * 0.20
       + greatest(0, least(1, follower_quality)) * 0.10
       + greatest(0, least(1, availability)) * 0.10
       + greatest(0, least(1, past_performance)) * 0.10;
$$;

alter table public.users enable row level security;
alter table public.restaurants enable row level security;
alter table public.influencers enable row level security;
alter table public.boosts enable row level security;
alter table public.boost_invites enable row level security;
alter table public.transactions enable row level security;
alter table public.creator_payouts enable row level security;
alter table public.pos_connections enable row level security;
alter table public.pos_order_aggregates enable row level security;
alter table public.restaurant_traffic_baselines enable row level security;
alter table public.phyllo_accounts enable row level security;
alter table public.creator_metrics_snapshots enable row level security;
alter table public.support_tickets enable row level security;
alter table public.integration_sync_logs enable row level security;

create policy "users read self or admin" on public.users
for select using (id = auth.uid() or public.is_admin());

create policy "users insert self" on public.users
for insert with check (id = auth.uid());

create policy "users update self or admin" on public.users
for update using (id = auth.uid() or public.is_admin());

create policy "restaurants owner or admin read" on public.restaurants
for select using (owner_id = auth.uid() or public.is_admin());

create policy "restaurants owner write" on public.restaurants
for all using (owner_id = auth.uid() or public.is_admin())
with check (owner_id = auth.uid() or public.is_admin());

create policy "influencers self or admin read" on public.influencers
for select using (user_id = auth.uid() or public.is_admin());

create policy "approved influencers visible to restaurants" on public.influencers
for select using (
  validation_status = 'approved'
  and public.current_user_role() = 'restaurant'
);

create policy "influencers self write" on public.influencers
for all using (user_id = auth.uid() or public.is_admin())
with check (user_id = auth.uid() or public.is_admin());

create policy "boosts restaurant owner or admin" on public.boosts
for all using (
  public.is_admin()
  or exists (
    select 1 from public.restaurants r
    where r.id = boosts.restaurant_id and r.owner_id = auth.uid()
  )
)
with check (
  public.is_admin()
  or exists (
    select 1 from public.restaurants r
    where r.id = boosts.restaurant_id and r.owner_id = auth.uid()
  )
);

create policy "creator sees own invites" on public.boost_invites
for select using (
  public.is_admin()
  or exists (
    select 1 from public.influencers i
    where i.id = boost_invites.influencer_id and i.user_id = auth.uid()
  )
  or exists (
    select 1 from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = boost_invites.boost_id and r.owner_id = auth.uid()
  )
);

create policy "invite updates by creator restaurant or admin" on public.boost_invites
for all using (
  public.is_admin()
  or exists (
    select 1 from public.influencers i
    where i.id = boost_invites.influencer_id and i.user_id = auth.uid()
  )
  or exists (
    select 1 from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = boost_invites.boost_id and r.owner_id = auth.uid()
  )
);

create policy "admin all transactions" on public.transactions
for all using (public.is_admin()) with check (public.is_admin());

create policy "restaurant reads own transactions" on public.transactions
for select using (
  exists (
    select 1 from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = transactions.boost_id and r.owner_id = auth.uid()
  )
);

create policy "admin all payouts" on public.creator_payouts
for all using (public.is_admin()) with check (public.is_admin());

create policy "creator reads own payouts" on public.creator_payouts
for select using (
  exists (
    select 1 from public.boost_invites bi
    join public.influencers i on i.id = bi.influencer_id
    where bi.id = creator_payouts.boost_invite_id and i.user_id = auth.uid()
  )
);

create policy "restaurant operational data owner or admin" on public.pos_connections
for all using (
  public.is_admin()
  or exists (
    select 1 from public.restaurants r
    where r.id = pos_connections.restaurant_id and r.owner_id = auth.uid()
  )
);

create policy "order aggregates owner or admin" on public.pos_order_aggregates
for select using (
  public.is_admin()
  or exists (
    select 1 from public.restaurants r
    where r.id = pos_order_aggregates.restaurant_id and r.owner_id = auth.uid()
  )
);

create policy "traffic baselines owner or admin" on public.restaurant_traffic_baselines
for select using (
  public.is_admin()
  or exists (
    select 1 from public.restaurants r
    where r.id = restaurant_traffic_baselines.restaurant_id and r.owner_id = auth.uid()
  )
);

create policy "phyllo account self or admin" on public.phyllo_accounts
for all using (
  public.is_admin()
  or exists (
    select 1 from public.influencers i
    where i.id = phyllo_accounts.influencer_id and i.user_id = auth.uid()
  )
);

create policy "metrics self restaurant or admin read" on public.creator_metrics_snapshots
for select using (
  public.is_admin()
  or exists (
    select 1 from public.influencers i
    where i.id = creator_metrics_snapshots.influencer_id and i.user_id = auth.uid()
  )
  or public.current_user_role() = 'restaurant'
);

create policy "support tickets requester or admin" on public.support_tickets
for all using (requester_id = auth.uid() or public.is_admin())
with check (requester_id = auth.uid() or public.is_admin());

create policy "sync logs admin only" on public.integration_sync_logs
for all using (public.is_admin()) with check (public.is_admin());
