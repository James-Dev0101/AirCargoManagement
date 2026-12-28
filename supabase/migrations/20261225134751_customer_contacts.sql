-- Names match the shipper / consignee fields already stored on air waybills.
-- Keep the identity immutable. Only the contact details are editable.
create table public.customer_contacts (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (length(name) between 1 and 120 and name ~ '[^[:space:]]'),
  phone text not null default '' check (length(phone) <= 40),
  email text not null default '' check (length(email) <= 254),
  notes text not null default '' check (length(notes) <= 1000)
);
create unique index customer_contacts_owner_name on public.customer_contacts
  (owner_id, lower(trim(regexp_replace(name, '[[:space:]]+', ' ', 'g'))));

alter table public.customer_contacts enable row level security;
revoke all on public.customer_contacts from public, anon, authenticated;
grant select on public.customer_contacts to authenticated;
grant insert(name,phone,email,notes) on public.customer_contacts to authenticated;
grant update(phone,email,notes) on public.customer_contacts to authenticated;
create policy read_contacts on public.customer_contacts for select to authenticated
  using (owner_id = (select auth.uid()));
create policy add_contacts on public.customer_contacts for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy edit_contacts on public.customer_contacts for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));
