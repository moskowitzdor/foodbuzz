drop policy if exists "invite updates by creator restaurant or admin" on public.boost_invites;
drop policy if exists "boost invites owner insert" on public.boost_invites;
drop policy if exists "boost invites owner update" on public.boost_invites;

create policy "boost invites owner insert" on public.boost_invites
for insert with check (
  public.is_admin()
  or exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = boost_invites.boost_id
      and r.owner_id = auth.uid()
  )
);

create policy "boost invites owner update" on public.boost_invites
for update using (
  public.is_admin()
  or exists (
    select 1
    from public.influencers i
    where i.id = boost_invites.influencer_id
      and i.user_id = auth.uid()
  )
  or exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = boost_invites.boost_id
      and r.owner_id = auth.uid()
  )
)
with check (
  public.is_admin()
  or exists (
    select 1
    from public.influencers i
    where i.id = boost_invites.influencer_id
      and i.user_id = auth.uid()
  )
  or exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = boost_invites.boost_id
      and r.owner_id = auth.uid()
  )
);
