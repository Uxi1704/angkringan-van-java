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
