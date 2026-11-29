-- Owner bisa update pesanan (nama, catatan, status).
-- Jalankan sekali di Supabase → SQL Editor.

drop policy if exists "Owner can update orders" on public.orders;
create policy "Owner can update orders"
on public.orders for update
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'owner'
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'owner'
  )
);

drop policy if exists "Owner can update order items" on public.order_items;
create policy "Owner can update order items"
on public.order_items for update
to authenticated
using (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'owner'
  )
)
with check (
  exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'owner'
  )
);
