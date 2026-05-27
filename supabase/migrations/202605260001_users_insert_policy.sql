drop policy if exists "users insert self" on public.users;

create policy "users insert self" on public.users
for insert with check (id = auth.uid());
