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
  on conflict (id) do update
  set
    email = excluded.email,
    role = coalesce(public.users.role, excluded.role),
    updated_at = now();

  return new;
end;
$$;
