-- Lets signed-in users delete their own account from the app.
-- Runs with the owner's rights because clients cannot write to auth.users;
-- auth.uid() limits it to the caller.
create or replace function public.delete_account()
returns void
language sql
security definer
set search_path = ''
as $$
  delete from auth.users where id = (select auth.uid());
$$;

revoke execute on function public.delete_account() from public, anon;
grant execute on function public.delete_account() to authenticated;
