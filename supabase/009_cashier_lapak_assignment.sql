-- 009_cashier_lapak_assignment.sql
-- Owner can assign/reassign cashier accounts to one of the operational lapaks.
create or replace function public.list_staff_with_location()
returns table(id uuid,email text,full_name text,role text,location_id uuid,location_name text)
language plpgsql security definer set search_path = ''
as $$
begin
  perform public.assert_owner();
  return query
  select p.id,u.email::text,p.full_name,p.role,p.location_id,l.name
  from public.profiles p
  join auth.users u on u.id=p.id
  left join public.locations l on l.id=p.location_id
  order by case when p.role='owner' then 0 else 1 end,coalesce(p.full_name,u.email::text);
end;
$$;

create or replace function public.assign_kasir_location(p_user_id uuid,p_location_id uuid)
returns void language plpgsql security definer set search_path = ''
as $$
begin
  perform public.assert_owner();
  if not exists(select 1 from public.profiles where id=p_user_id and role='kasir') then
    raise exception 'Akun kasir tidak ditemukan';
  end if;
  if p_location_id is null or not exists(select 1 from public.locations where id=p_location_id) then
    raise exception 'Lapak tidak valid';
  end if;
  update public.profiles set location_id=p_location_id,updated_at=now()
  where id=p_user_id and role='kasir';
end;
$$;

revoke all on function public.list_staff_with_location() from public,anon;
grant execute on function public.list_staff_with_location() to authenticated;
revoke all on function public.assign_kasir_location(uuid,uuid) from public,anon;
grant execute on function public.assign_kasir_location(uuid,uuid) to authenticated;
