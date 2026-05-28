drop policy if exists "creators read invited boosts" on public.boosts;
drop policy if exists "creators read invite restaurants" on public.restaurants;

create or replace function public.fetch_creator_invites_for_current_user(
  target_creator_id uuid
)
returns table (
  invite_id uuid,
  boost_id uuid,
  influencer_id uuid,
  invite_status public.invite_status,
  post_url text,
  boost_objective text,
  boost_budget_cents integer,
  boost_estimated_reach integer,
  boost_status public.boost_status,
  restaurant_id uuid,
  restaurant_name text,
  restaurant_cuisine text,
  restaurant_description text,
  restaurant_address text
)
language sql
stable
security definer
set search_path = public
as $$
  select
    bi.id as invite_id,
    bi.boost_id,
    bi.influencer_id,
    bi.status as invite_status,
    bi.post_url,
    b.objective as boost_objective,
    b.budget_cents as boost_budget_cents,
    b.estimated_reach as boost_estimated_reach,
    b.status as boost_status,
    r.id as restaurant_id,
    r.name as restaurant_name,
    r.cuisine as restaurant_cuisine,
    r.description as restaurant_description,
    r.address as restaurant_address
  from public.boost_invites bi
  join public.influencers i on i.id = bi.influencer_id
  join public.boosts b on b.id = bi.boost_id
  join public.restaurants r on r.id = b.restaurant_id
  where bi.influencer_id = target_creator_id
    and i.user_id = auth.uid()
  order by bi.created_at desc;
$$;
