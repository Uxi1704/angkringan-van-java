-- 011_production_rollout.sql
-- Apply once to the established Production project after the pre-release backup.
-- Additive, transactional rollout: preserve all existing orders, order items, menus and stock quantities.
-- Do not import QA data or run seed migrations against Production.

-- Source: supabase/008_security_lapak_isolation.sql
-- 008_security_lapak_isolation.sql
-- Apply to QA first. Enforces role + lapak boundaries at the database layer.
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create or replace function private.current_user_role()
returns text language sql stable security definer set search_path = ''
as $$ select p.role from public.profiles p where p.id=(select auth.uid()) limit 1; $$;
create or replace function private.current_user_location_id()
returns uuid language sql stable security definer set search_path = ''
as $$ select p.location_id from public.profiles p where p.id=(select auth.uid()) limit 1; $$;
revoke all on function private.current_user_role() from public,anon;
revoke all on function private.current_user_location_id() from public,anon;
grant execute on function private.current_user_role() to authenticated;
grant execute on function private.current_user_location_id() to authenticated;

-- Profile role/location are not self-editable. A user may update only full_name.
drop policy if exists "Users can read own profile" on public.profiles;
drop policy if exists "Users can update own profile" on public.profiles;
drop policy if exists "Users can update their own profile" on public.profiles;
drop policy if exists "Profiles readable by self" on public.profiles;
drop policy if exists "Users can update own display name" on public.profiles;
create policy "Profiles readable by self" on public.profiles for select to authenticated
using ((select auth.uid())=id);
create policy "Users can update own display name" on public.profiles for update to authenticated
using ((select auth.uid())=id) with check ((select auth.uid())=id);
revoke all on table public.profiles from anon;
revoke insert,delete,truncate,references,trigger on table public.profiles from authenticated;
revoke update on table public.profiles from authenticated;
grant select on table public.profiles to authenticated;
grant update(full_name) on table public.profiles to authenticated;

-- Owner sees all menus; cashier sees global menus and their assigned lapak only.
drop policy if exists "Menus are viewable by authenticated users" on public.menus;
drop policy if exists "Owner and assigned cashier read menus" on public.menus;
create policy "Owner and assigned cashier read menus" on public.menus for select to authenticated
using (
  (select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir'
    and (location_id is null or location_id=(select private.current_user_location_id())))
);

-- Orders are tenant-scoped. Owner sees all; cashier sees assigned lapak only.
drop policy if exists "Users can view own location orders" on public.orders;
drop policy if exists "Owner sees all and cashier sees assigned lapak orders" on public.orders;
create policy "Owner sees all and cashier sees assigned lapak orders" on public.orders for select to authenticated
using (
  (select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir'
    and location_id=(select private.current_user_location_id()))
);
drop policy if exists "Kasir can insert orders" on public.orders;
drop policy if exists "Owner or cashier inserts permitted lapak orders" on public.orders;
create policy "Owner or cashier inserts permitted lapak orders" on public.orders for insert to authenticated
with check (
  (select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir'
    and location_id=(select private.current_user_location_id())
    and kasir_id=(select auth.uid()))
);

-- Item visibility follows parent order RLS.
-- Remove legacy permissive policies before applying parent-order visibility.
drop policy if exists "Order items viewable by authenticated" on public.order_items;
drop policy if exists "Kasir can insert order items" on public.order_items;
drop policy if exists "Order items visible through permitted parent order" on public.order_items;
create policy "Order items visible through permitted parent order" on public.order_items for select to authenticated
using (exists(select 1 from public.orders o where o.id=order_items.order_id));
drop policy if exists "Order items insert only for permitted parent order" on public.order_items;
create policy "Order items insert only for permitted parent order" on public.order_items for insert to authenticated
with check (exists(
  select 1 from public.orders o where o.id=order_items.order_id
  and ((select private.current_user_role())='owner'
    or ((select private.current_user_role())='kasir'
      and o.location_id=(select private.current_user_location_id())
      and o.kasir_id=(select auth.uid())))
));

-- Cashier retains stock entry but only for their assigned location.
drop policy if exists "Stocks readable" on public.stocks;
drop policy if exists "Stocks writable" on public.stocks;
drop policy if exists "Owner sees all stock and cashier sees assigned lapak" on public.stocks;
drop policy if exists "Owner or cashier inserts stock in permitted lapak" on public.stocks;
drop policy if exists "Owner or cashier updates stock in permitted lapak" on public.stocks;
drop policy if exists "Owner or cashier deletes stock in permitted lapak" on public.stocks;
create policy "Owner sees all stock and cashier sees assigned lapak" on public.stocks for select to authenticated
using ((select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir' and location_id=(select private.current_user_location_id())));
create policy "Owner or cashier inserts stock in permitted lapak" on public.stocks for insert to authenticated
with check ((select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir'
    and location_id=(select private.current_user_location_id())
    and exists(select 1 from public.menus m where m.id=stocks.menu_id
      and (m.location_id is null or m.location_id=stocks.location_id))));
create policy "Owner or cashier updates stock in permitted lapak" on public.stocks for update to authenticated
using ((select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir' and location_id=(select private.current_user_location_id())))
with check ((select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir'
    and location_id=(select private.current_user_location_id())
    and exists(select 1 from public.menus m where m.id=stocks.menu_id
      and (m.location_id is null or m.location_id=stocks.location_id))));
-- Stock records can only be removed by Owner (Cashier can still edit assigned stock).
drop policy if exists "Owner or cashier deletes stock in permitted lapak" on public.stocks;
drop policy if exists "Owner deletes stock" on public.stocks;
create policy "Owner deletes stock" on public.stocks for delete to authenticated
using ((select private.current_user_role())='owner');

-- Stock audit trail; direct writes are denied to app roles.
create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  stock_id uuid,
  location_id uuid not null references public.locations(id),
  menu_id uuid not null references public.menus(id),
  previous_quantity integer,
  new_quantity integer not null,
  quantity_delta integer not null,
  change_reason text not null default 'manual' check(change_reason in ('manual','sale','initial')),
  changed_by uuid references auth.users(id),
  changed_at timestamptz not null default now()
);
create index if not exists stock_movements_location_changed_at_idx on public.stock_movements(location_id,changed_at desc);
create index if not exists stock_movements_menu_changed_at_idx on public.stock_movements(menu_id,changed_at desc);
alter table public.stock_movements enable row level security;
revoke all on table public.stock_movements from anon,authenticated;
grant select on table public.stock_movements to authenticated;
drop policy if exists "Owner and cashier read stock movements for permitted lapak" on public.stock_movements;
create policy "Owner and cashier read stock movements for permitted lapak" on public.stock_movements for select to authenticated
using ((select private.current_user_role())='owner'
  or ((select private.current_user_role())='kasir' and location_id=(select private.current_user_location_id())));

create or replace function private.audit_stock_change()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare v_reason text;
begin
  v_reason:=coalesce(nullif(current_setting('app.stock_change_reason',true),''),'manual');
  if tg_op='INSERT' then
    insert into public.stock_movements(stock_id,location_id,menu_id,previous_quantity,new_quantity,quantity_delta,change_reason,changed_by)
    values(new.id,new.location_id,new.menu_id,null,new.quantity,new.quantity,'initial',(select auth.uid()));
    return new;
  end if;
  if old.quantity is distinct from new.quantity then
    insert into public.stock_movements(stock_id,location_id,menu_id,previous_quantity,new_quantity,quantity_delta,change_reason,changed_by)
    values(new.id,new.location_id,new.menu_id,old.quantity,new.quantity,new.quantity-old.quantity,
      case when v_reason='sale' then 'sale' else 'manual' end,(select auth.uid()));
  end if;
  return new;
end;
$$;
revoke all on function private.audit_stock_change() from public,anon,authenticated;
drop trigger if exists stocks_audit_changes on public.stocks;
create trigger stocks_audit_changes after insert or update of quantity on public.stocks
for each row execute function private.audit_stock_change();

-- Server-side checkout checks role + assigned lapak before deducting stock.
create or replace function public.place_order(
  p_location_id uuid,p_customer_name text,p_ordered_at timestamptz,p_items jsonb,p_note text default null
) returns uuid language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid:=(select auth.uid()); v_role text; v_assigned_location uuid;
  v_order uuid; v_total integer:=0; v_item jsonb; v_menu public.menus%rowtype;
  v_qty integer; v_left integer; v_unit text; v_note text; v_kasir text;
begin
  if v_uid is null then raise exception 'Harus masuk dulu'; end if;
  select p.role,p.location_id,left(coalesce(nullif(btrim(p.full_name),''),nullif(split_part(u.email,'@',1),''),'Kasir'),80)
  into v_role,v_assigned_location,v_kasir
  from public.profiles p left join auth.users u on u.id=p.id where p.id=v_uid;
  if v_role is null then raise exception 'Profil belum ada'; end if;
  if v_role not in ('owner','kasir') then raise exception 'Role tidak diizinkan'; end if;
  if p_location_id is null or not exists(select 1 from public.locations l where l.id=p_location_id) then raise exception 'Lapak tidak valid'; end if;
  if v_role='kasir' and v_assigned_location is distinct from p_location_id then
    raise exception 'Kasir hanya dapat membuat pesanan untuk lapak yang ditugaskan';
  end if;
  if p_customer_name is null or length(btrim(p_customer_name))=0 then raise exception 'Isi nama pelanggan'; end if;
  if p_items is null or jsonb_typeof(p_items)<>'array' or jsonb_array_length(p_items)=0 then raise exception 'Pilih minimal satu menu'; end if;
  v_note:=nullif(left(btrim(coalesce(p_note,'')),300),'');
  perform set_config('app.stock_change_reason','sale',true);
  for v_item in select value from jsonb_array_elements(p_items) loop
    v_qty:=(v_item->>'quantity')::integer;
    if v_qty is null or v_qty<=0 then raise exception 'Jumlah tidak valid'; end if;
    select * into v_menu from public.menus where id=(v_item->>'menu_id')::uuid and is_active=true;
    if not found then raise exception 'Menu tidak ditemukan'; end if;
    if v_menu.location_id is not null and v_menu.location_id is distinct from p_location_id then raise exception '% bukan menu lapak ini',v_menu.name; end if;
    select s.quantity into v_left from public.stocks s where s.location_id=p_location_id and s.menu_id=v_menu.id for update;
    v_unit:=coalesce(nullif(btrim(v_menu.unit),''),'tusuk');
    if v_left is null then raise exception '% belum punya stok di lapak ini',v_menu.name; end if;
    if v_left<v_qty then raise exception '% tersisa % %',v_menu.name,v_left,v_unit; end if;
    update public.stocks set quantity=quantity-v_qty,updated_at=now() where location_id=p_location_id and menu_id=v_menu.id;
    v_total:=v_total+v_menu.price*v_qty;
  end loop;
  insert into public.orders(location_id,kasir_id,kasir_name,total,status,customer_name,ordered_at,note)
  values(p_location_id,v_uid,v_kasir,v_total,'completed',btrim(p_customer_name),coalesce(p_ordered_at,now()),v_note)
  returning id into v_order;
  for v_item in select value from jsonb_array_elements(p_items) loop
    v_qty:=(v_item->>'quantity')::integer;
    select * into v_menu from public.menus where id=(v_item->>'menu_id')::uuid;
    insert into public.order_items(order_id,menu_id,menu_name,price,quantity,subtotal)
    values(v_order,v_menu.id,v_menu.name,v_menu.price,v_qty,v_menu.price*v_qty);
  end loop;
  return v_order;
end;
$$;
revoke all on function public.place_order(uuid,text,timestamptz,jsonb,text) from public,anon;
grant execute on function public.place_order(uuid,text,timestamptz,jsonb,text) to authenticated;

-- Existing owner-only account-management RPCs must never be anonymous.
revoke execute on function public.assert_owner() from public,anon,authenticated;
revoke execute on function public.create_kasir(text,text,text) from public,anon;
grant execute on function public.create_kasir(text,text,text) to authenticated;
revoke execute on function public.list_staff() from public,anon;
grant execute on function public.list_staff() to authenticated;
revoke execute on function public.rename_kasir(uuid,text) from public,anon;
grant execute on function public.rename_kasir(uuid,text) to authenticated;
revoke execute on function public.reset_kasir_password(uuid,text) from public,anon;
grant execute on function public.reset_kasir_password(uuid,text) to authenticated;

create index if not exists orders_location_created_at_idx on public.orders(location_id,created_at desc);
create index if not exists order_items_order_id_idx on public.order_items(order_id);
create index if not exists stocks_location_menu_idx on public.stocks(location_id,menu_id);

-- The Data API grants are explicit. Anonymous users cannot access operational tables.
revoke all on table public.profiles, public.menus, public.orders, public.order_items, public.stocks
from anon;

notify pgrst, 'reload schema';

-- Source: supabase/009_cashier_lapak_assignment.sql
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

-- Source: supabase/008_cancel_order_restore_stock.sql
-- Mengembalikan stok otomatis saat Owner membatalkan pesanan.
-- Jalankan sekali di Supabase QA → SQL Editor sebelum menguji fitur pembatalan.
-- Migrasi ini aman untuk data yang sudah ada; tidak mengubah pesanan lama.

alter table public.stock_movements
  drop constraint if exists stock_movements_change_reason_check;

alter table public.stock_movements
  add constraint stock_movements_change_reason_check
  check (
    change_reason = any (
      array['manual'::text, 'sale'::text, 'initial'::text, 'cancel_reversal'::text]
    )
  );

create or replace function private.audit_stock_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_reason text;
begin
  v_reason := coalesce(nullif(current_setting('app.stock_change_reason', true), ''), 'manual');

  if tg_op = 'INSERT' then
    insert into public.stock_movements (
      stock_id, location_id, menu_id, previous_quantity, new_quantity,
      quantity_delta, change_reason, changed_by
    ) values (
      new.id, new.location_id, new.menu_id, null, new.quantity,
      new.quantity, 'initial', (select auth.uid())
    );
    return new;
  end if;

  if old.quantity is distinct from new.quantity then
    insert into public.stock_movements (
      stock_id, location_id, menu_id, previous_quantity, new_quantity,
      quantity_delta, change_reason, changed_by
    ) values (
      new.id, new.location_id, new.menu_id, old.quantity, new.quantity,
      new.quantity - old.quantity,
      case
        when v_reason in ('sale', 'cancel_reversal') then v_reason
        else 'manual'
      end,
      (select auth.uid())
    );
  end if;

  return new;
end;
$function$;

create or replace function private.restore_stock_on_order_cancel()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_role text;
  v_item record;
  v_rows integer;
begin
  if old.status = 'cancelled' and new.status is distinct from 'cancelled' then
    raise exception 'Pesanan yang sudah dibatalkan tidak dapat diaktifkan kembali';
  end if;

  if old.status is distinct from 'cancelled'
     and new.status = 'cancelled'
     and old.status = 'completed' then
    select p.role
      into v_role
    from public.profiles p
    where p.id = (select auth.uid());

    if v_role is distinct from 'owner' then
      raise exception 'Hanya Owner yang dapat membatalkan pesanan';
    end if;

    if not exists (
      select 1 from public.order_items oi where oi.order_id = new.id
    ) then
      raise exception 'Rincian pesanan kosong; pembatalan dibatalkan';
    end if;

    if exists (
      select 1
      from public.order_items oi
      where oi.order_id = new.id
        and oi.menu_id is null
    ) then
      raise exception 'Pesanan lama tidak memiliki referensi menu lengkap; stok perlu diperiksa manual';
    end if;

    perform set_config('app.stock_change_reason', 'cancel_reversal', true);

    for v_item in
      select oi.menu_id, sum(oi.quantity)::integer as quantity
      from public.order_items oi
      where oi.order_id = new.id
      group by oi.menu_id
    loop
      update public.stocks s
      set quantity = s.quantity + v_item.quantity,
          updated_at = now()
      where s.location_id = new.location_id
        and s.menu_id = v_item.menu_id;

      get diagnostics v_rows = row_count;
      if v_rows <> 1 then
        raise exception 'Stok untuk salah satu menu pesanan tidak ditemukan; pembatalan dibatalkan';
      end if;
    end loop;
  end if;

  return new;
end;
$function$;

drop trigger if exists orders_restore_stock_on_cancel on public.orders;

create trigger orders_restore_stock_on_cancel
after update of status on public.orders
for each row
execute function private.restore_stock_on_order_cancel();

-- Source: supabase/009_checkout_authorization_consistency.sql
-- Samakan fungsi checkout repo dengan pengamanan yang sudah diuji di QA.
-- Kasir hanya dapat checkout untuk lapak yang terpasang pada profilnya.
-- Owner tetap dapat checkout pada kedua lapak.

create or replace function public.place_order(
  p_location_id uuid,
  p_customer_name text,
  p_ordered_at timestamptz,
  p_items jsonb,
  p_note text default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid := (select auth.uid());
  v_role text;
  v_assigned_location uuid;
  v_order uuid;
  v_total integer := 0;
  v_item jsonb;
  v_menu public.menus%rowtype;
  v_qty integer;
  v_left integer;
  v_unit text;
  v_note text;
  v_kasir text;
begin
  if v_uid is null then
    raise exception 'Harus masuk dulu';
  end if;

  select p.role, p.location_id, left(coalesce(
    nullif(btrim(p.full_name), ''),
    nullif(split_part(u.email, '@', 1), ''),
    'Kasir'
  ), 80)
  into v_role, v_assigned_location, v_kasir
  from public.profiles p
  left join auth.users u on u.id = p.id
  where p.id = v_uid;

  if v_role is null then
    raise exception 'Profil belum ada';
  end if;
  if v_role not in ('owner', 'kasir') then
    raise exception 'Role tidak diizinkan';
  end if;
  if p_location_id is null or not exists (
    select 1 from public.locations l where l.id = p_location_id
  ) then
    raise exception 'Lapak tidak valid';
  end if;
  if v_role = 'kasir' and v_assigned_location is distinct from p_location_id then
    raise exception 'Kasir hanya dapat membuat pesanan untuk lapak yang ditugaskan';
  end if;
  if p_customer_name is null or length(btrim(p_customer_name)) = 0 then
    raise exception 'Isi nama pelanggan';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then
    raise exception 'Pilih minimal satu menu';
  end if;

  v_note := nullif(left(btrim(coalesce(p_note, '')), 300), '');
  perform set_config('app.stock_change_reason', 'sale', true);

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty := (v_item->>'quantity')::integer;
    if v_qty is null or v_qty <= 0 then
      raise exception 'Jumlah tidak valid';
    end if;

    select * into v_menu
    from public.menus
    where id = (v_item->>'menu_id')::uuid
      and is_active = true;

    if not found then
      raise exception 'Menu tidak ditemukan';
    end if;
    if v_menu.location_id is not null and v_menu.location_id is distinct from p_location_id then
      raise exception '% bukan menu lapak ini', v_menu.name;
    end if;

    select s.quantity into v_left
    from public.stocks s
    where s.location_id = p_location_id
      and s.menu_id = v_menu.id
    for update;

    v_unit := coalesce(nullif(btrim(v_menu.unit), ''), 'tusuk');
    if v_left is null then
      raise exception '% belum punya stok di lapak ini', v_menu.name;
    end if;
    if v_left < v_qty then
      raise exception '% tersisa % %', v_menu.name, v_left, v_unit;
    end if;

    update public.stocks
    set quantity = quantity - v_qty,
        updated_at = now()
    where location_id = p_location_id
      and menu_id = v_menu.id;

    v_total := v_total + v_menu.price * v_qty;
  end loop;

  insert into public.orders (
    location_id, kasir_id, kasir_name, total, status,
    customer_name, ordered_at, note
  ) values (
    p_location_id, v_uid, v_kasir, v_total, 'completed',
    btrim(p_customer_name), coalesce(p_ordered_at, now()), v_note
  )
  returning id into v_order;

  for v_item in select value from jsonb_array_elements(p_items)
  loop
    v_qty := (v_item->>'quantity')::integer;
    select * into v_menu
    from public.menus
    where id = (v_item->>'menu_id')::uuid;

    insert into public.order_items (
      order_id, menu_id, menu_name, price, quantity, subtotal
    ) values (
      v_order, v_menu.id, v_menu.name, v_menu.price,
      v_qty, v_menu.price * v_qty
    );
  end loop;

  return v_order;
end;
$function$;

revoke all on function public.place_order(uuid, text, timestamptz, jsonb, text) from public, anon;
grant execute on function public.place_order(uuid, text, timestamptz, jsonb, text) to authenticated;

notify pgrst, 'reload schema';

-- Source: supabase/010_production_policy_hardening.sql
-- 010_production_policy_hardening.sql
-- Idempotent access-policy repair and stock opening-balance history.
-- Does not update or delete existing orders, order items, menus, profiles, or stock rows.

drop policy if exists "Order items viewable by authenticated" on public.order_items;
drop policy if exists "Kasir can insert order items" on public.order_items;
drop policy if exists "Order items visible through permitted parent order" on public.order_items;
create policy "Order items visible through permitted parent order"
on public.order_items for select to authenticated
using (exists (select 1 from public.orders o where o.id = order_items.order_id));
drop policy if exists "Order items insert only for permitted parent order" on public.order_items;
create policy "Order items insert only for permitted parent order"
on public.order_items for insert to authenticated
with check (exists (
  select 1 from public.orders o
  where o.id = order_items.order_id
    and ((select private.current_user_role()) = 'owner'
      or ((select private.current_user_role()) = 'kasir'
        and o.location_id = (select private.current_user_location_id())
        and o.kasir_id = (select auth.uid())))
));
drop policy if exists "Owner or cashier deletes stock in permitted lapak" on public.stocks;
drop policy if exists "Owner deletes stock" on public.stocks;
create policy "Owner deletes stock"
on public.stocks for delete to authenticated
using ((select private.current_user_role()) = 'owner');
revoke all on table public.profiles, public.menus, public.orders, public.order_items, public.stocks from anon;

-- This records an opening balance at rollout; it does not fabricate prior stock movement history.
insert into public.stock_movements (
  stock_id, location_id, menu_id, previous_quantity, new_quantity,
  quantity_delta, change_reason, changed_by, changed_at
)
select s.id, s.location_id, s.menu_id, null, s.quantity, s.quantity, 'initial', null, now()
from public.stocks s
where not exists (
  select 1 from public.stock_movements sm
  where sm.stock_id = s.id and sm.change_reason = 'initial' and sm.previous_quantity is null
);

notify pgrst, 'reload schema';


-- Existing Cashier assignment: use verified historical transaction-to-lapak mapping.
-- Saka has 204 orders exclusively at VANJAVA65; Wahyu has 1 order exclusively at ARJUNA85.
do $assignment$
declare
  v_van uuid := '32c971d0-c1d8-4d23-9c89-a37f1dbfa19a'::uuid;
  v_arjuna uuid := '370afc17-2dd5-4ab3-a45a-44bf8fb7982b'::uuid;
  v_saka uuid := '5ca57996-8cbe-4bb1-8121-f0e8731d382a'::uuid;
  v_wahyu uuid := '99a4ab9b-b66f-4529-b7a7-191eec6c696d'::uuid;
begin
  if not exists (select 1 from public.locations where id=v_van and name='Angkringan VANJAVA65')
     or not exists (select 1 from public.locations where id=v_arjuna and name='Angkringan ARJUNA85') then
    raise exception 'Production lapak identifiers changed; aborting assignment.';
  end if;
  if not exists (select 1 from public.profiles where id=v_saka and role='kasir' and full_name='Saka' and location_id is null)
     or not exists (select 1 from public.profiles where id=v_wahyu and role='kasir' and full_name='Wahyu' and location_id is null) then
    raise exception 'Production Cashier profiles changed or already assigned; review before applying rollout.';
  end if;
  if (select count(*) from public.orders where kasir_id=v_saka) <> 204
     or exists (select 1 from public.orders where kasir_id=v_saka and location_id is distinct from v_van) then
    raise exception 'Saka transaction history no longer matches the verified VANJAVA65 assignment.';
  end if;
  if (select count(*) from public.orders where kasir_id=v_wahyu) <> 1
     or exists (select 1 from public.orders where kasir_id=v_wahyu and location_id is distinct from v_arjuna) then
    raise exception 'Wahyu transaction history no longer matches the verified ARJUNA85 assignment.';
  end if;
  update public.profiles set location_id=v_van, updated_at=now()
    where id=v_saka and role='kasir' and location_id is null;
  if not found then raise exception 'Could not assign Saka to VANJAVA65.'; end if;
  update public.profiles set location_id=v_arjuna, updated_at=now()
    where id=v_wahyu and role='kasir' and location_id is null;
  if not found then raise exception 'Could not assign Wahyu to ARJUNA85.'; end if;
end;
$assignment$;

-- Explicit Data API grants for the new movement table; all row access remains RLS-scoped.
grant select on table public.stock_movements to authenticated;
revoke all on table public.stock_movements from anon;
notify pgrst, 'reload schema';
