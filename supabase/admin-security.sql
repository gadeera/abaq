-- Abaq: protect the stock table.
-- Run this once in Supabase: Dashboard -> SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- After it runs:
--   * Anyone can READ stock (the shop needs it).
--   * Customers can only LOWER stock, through deduct_stock(), when they order.
--   * Only users listed in public.admins can set stock (the admin page).
--
-- To make yourself an admin, first create your user in
-- Authentication -> Users -> Add user, then run (with your own email):
--   insert into public.admins (user_id)
--   select id from auth.users where email = 'YOUR_EMAIL_HERE';
-- Do not commit your email to this public repository.

-- 1. Who is an admin
create table if not exists public.admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);
alter table public.admins enable row level security;
-- No policies on admins: nobody can read or change it from the website.

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.admins where user_id = auth.uid());
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;

-- 2. One stock row per product (needed by the admin page's save).
--    If this fails, the table has duplicate product_id rows: delete the extra rows first.
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'stock_product_id_key'
  ) then
    alter table public.stock add constraint stock_product_id_key unique (product_id);
  end if;
end $$;

-- 3. Row level security on stock
alter table public.stock enable row level security;

drop policy if exists "stock: anyone can read" on public.stock;
create policy "stock: anyone can read"
  on public.stock for select
  using (true);

drop policy if exists "stock: admins can insert" on public.stock;
create policy "stock: admins can insert"
  on public.stock for insert
  to authenticated
  with check (public.is_admin());

drop policy if exists "stock: admins can update" on public.stock;
create policy "stock: admins can update"
  on public.stock for update
  to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists "stock: admins can delete" on public.stock;
create policy "stock: admins can delete"
  on public.stock for delete
  to authenticated
  using (public.is_admin());

-- Remove any older policies that let everyone write. List them with:
--   select policyname, cmd, roles from pg_policies where tablename = 'stock';
-- and drop any that are not one of the four above.

-- 4. Customers lower stock only through this function
create or replace function public.deduct_stock(p_product_id int, p_qty int)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  new_qty int;
begin
  if p_qty is null or p_qty < 1 or p_qty > 20 then
    raise exception 'invalid quantity';
  end if;
  update public.stock
     set qty = greatest(qty - p_qty, 0)
   where product_id = p_product_id
  returning qty into new_qty;
  return new_qty;
end;
$$;
revoke all on function public.deduct_stock(int, int) from public;
grant execute on function public.deduct_stock(int, int) to anon, authenticated;
