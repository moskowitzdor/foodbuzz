drop policy if exists "boosts restaurant owner or admin" on public.boosts;
drop policy if exists "boosts owner select" on public.boosts;
drop policy if exists "boosts owner insert" on public.boosts;
drop policy if exists "boosts owner update" on public.boosts;
drop policy if exists "boosts owner delete" on public.boosts;

create policy "boosts owner select" on public.boosts
for select using (
  public.is_admin()
  or exists (
    select 1
    from public.restaurants r
    where r.id = boosts.restaurant_id
      and r.owner_id = auth.uid()
  )
);

create policy "boosts owner insert" on public.boosts
for insert with check (
  public.is_admin()
  or exists (
    select 1
    from public.restaurants r
    where r.id = boosts.restaurant_id
      and r.owner_id = auth.uid()
  )
);

create policy "boosts owner update" on public.boosts
for update using (
  public.is_admin()
  or exists (
    select 1
    from public.restaurants r
    where r.id = boosts.restaurant_id
      and r.owner_id = auth.uid()
  )
)
with check (
  public.is_admin()
  or exists (
    select 1
    from public.restaurants r
    where r.id = boosts.restaurant_id
      and r.owner_id = auth.uid()
  )
);

create policy "boosts owner delete" on public.boosts
for delete using (
  public.is_admin()
  or exists (
    select 1
    from public.restaurants r
    where r.id = boosts.restaurant_id
      and r.owner_id = auth.uid()
  )
);
