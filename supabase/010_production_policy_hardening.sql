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
