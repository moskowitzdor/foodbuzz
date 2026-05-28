create unique index if not exists transactions_boost_id_key
on public.transactions (boost_id);

create unique index if not exists creator_payouts_boost_invite_id_key
on public.creator_payouts (boost_invite_id);

drop policy if exists "restaurant creates own transactions" on public.transactions;
drop policy if exists "restaurant updates own transactions" on public.transactions;

create policy "restaurant creates own transactions" on public.transactions
for insert with check (
  exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = transactions.boost_id
      and r.owner_id = auth.uid()
  )
);

create policy "restaurant updates own transactions" on public.transactions
for update using (
  exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = transactions.boost_id
      and r.owner_id = auth.uid()
  )
)
with check (
  exists (
    select 1
    from public.boosts b
    join public.restaurants r on r.id = b.restaurant_id
    where b.id = transactions.boost_id
      and r.owner_id = auth.uid()
  )
);

create or replace function public.approve_creator_submission(target_invite_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  selected_invite public.boost_invites%rowtype;
  selected_boost public.boosts%rowtype;
  eligible_invite_count integer;
  payout_amount integer;
begin
  select *
  into selected_invite
  from public.boost_invites
  where id = target_invite_id;

  if not found then
    raise exception 'Invite not found';
  end if;

  select *
  into selected_boost
  from public.boosts
  where id = selected_invite.boost_id;

  if not found then
    raise exception 'Boost not found';
  end if;

  if not (
    public.is_admin()
    or exists (
      select 1
      from public.restaurants r
      where r.id = selected_boost.restaurant_id
        and r.owner_id = auth.uid()
    )
  ) then
    raise exception 'Not allowed to approve this submission';
  end if;

  if selected_invite.status not in ('post_submitted', 'verified') then
    raise exception 'Only submitted content can be approved';
  end if;

  select greatest(1, count(*))
  into eligible_invite_count
  from public.boost_invites
  where boost_id = selected_invite.boost_id
    and status in ('accepted', 'post_submitted', 'verified');

  payout_amount :=
    greatest(
      0,
      round((selected_boost.budget_cents * 0.70) / eligible_invite_count)::integer
    );

  update public.boost_invites
  set status = 'verified',
      responded_at = now()
  where id = target_invite_id;

  insert into public.creator_payouts (
    boost_invite_id,
    amount_cents,
    status,
    admin_notes
  )
  values (
    target_invite_id,
    payout_amount,
    'pending',
    'Auto-created after restaurant content approval. Stripe Connect deferred for MVP.'
  )
  on conflict (boost_invite_id) do update
  set amount_cents = excluded.amount_cents,
      status = 'pending',
      admin_notes = excluded.admin_notes;
end;
$$;
