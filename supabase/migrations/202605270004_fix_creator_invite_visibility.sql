drop policy if exists "approved influencers visible to restaurants" on public.influencers;
drop policy if exists "eligible influencers visible to restaurants" on public.influencers;
drop policy if exists "creators read invited boosts" on public.boosts;
drop policy if exists "creators read invite restaurants" on public.restaurants;

create policy "eligible influencers visible to restaurants" on public.influencers
for select using (
  validation_status <> 'rejected'
  and public.current_user_role() = 'restaurant'
);

create policy "creators read invited boosts" on public.boosts
for select using (
  exists (
    select 1
    from public.boost_invites bi
    join public.influencers i on i.id = bi.influencer_id
    where bi.boost_id = boosts.id
      and i.user_id = auth.uid()
  )
);

create policy "creators read invite restaurants" on public.restaurants
for select using (
  exists (
    select 1
    from public.boosts b
    join public.boost_invites bi on bi.boost_id = b.id
    join public.influencers i on i.id = bi.influencer_id
    where b.restaurant_id = restaurants.id
      and i.user_id = auth.uid()
  )
);
