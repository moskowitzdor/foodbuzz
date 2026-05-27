insert into public.users (id, email, role, onboarding_complete)
select
  id,
  coalesce(email, ''),
  coalesce((raw_user_meta_data ->> 'role')::public.user_role, 'restaurant'),
  false
from auth.users
on conflict (id) do nothing;
