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
