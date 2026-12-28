create table public.shipments (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  awb text not null check (awb ~ '^[0-9]{3}-[0-9]{8}$'),
  origin text not null check (origin ~ '^[A-Z]{3}$'),
  destination text not null check (destination ~ '^[A-Z]{3}$' and destination <> origin),
  shipper text not null check (length(trim(shipper)) between 1 and 120),
  consignee text not null check (length(trim(consignee)) between 1 and 120),
  description text not null check (length(trim(description)) between 1 and 180),
  flight text not null default '' check (length(flight) <= 12),
  pieces integer not null check (pieces between 1 and 999999),
  weight_kg numeric(10,2) not null check (weight_kg > 0 and weight_kg <= 99999999.99),
  eta date not null,
  status text not null default 'booked'
    check (status in ('booked','accepted','in_transit','arrived','delivered','cancelled')),
  history jsonb not null default '[]',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(owner_id, awb)
);
create index shipments_owner_updated on public.shipments(owner_id, updated_at desc, id);
alter table public.shipments enable row level security;
revoke all on public.shipments from public, anon, authenticated;
grant select on public.shipments to authenticated;
grant insert(awb,origin,destination,shipper,consignee,description,flight,pieces,weight_kg,eta)
  on public.shipments to authenticated;
grant update(awb,origin,destination,shipper,consignee,description,flight,pieces,weight_kg,eta,status)
  on public.shipments to authenticated;

create policy read_own on public.shipments for select to authenticated
  using (owner_id = (select auth.uid()));
create policy book_own on public.shipments for insert to authenticated
  with check (owner_id = (select auth.uid()));
create policy change_own on public.shipments for update to authenticated
  using (owner_id = (select auth.uid()))
  with check (owner_id = (select auth.uid()));

-- Only the database writes timestamps and the ordered milestone log.
create function public.record_shipment_status() returns trigger
language plpgsql security invoker set search_path = '' as $$
begin
  new.updated_at := clock_timestamp();
  if tg_op = 'UPDATE' then
    if old.status in ('cancelled','delivered') then
      raise exception 'This shipment is closed';
    end if;
    if new.status = old.status then return new; end if;
    if not (
      (old.status = 'booked' and new.status in ('accepted','cancelled')) or
      (old.status = 'accepted' and new.status in ('in_transit','cancelled')) or
      (old.status = 'in_transit' and new.status = 'arrived') or
      (old.status = 'arrived' and new.status = 'delivered')
    ) then raise exception 'Invalid shipment transition'; end if;
  end if;
  new.history := new.history || jsonb_build_array(
    jsonb_build_object('status',new.status,'at',new.updated_at));
  return new;
end;
$$;
revoke execute on function public.record_shipment_status() from public, anon, authenticated;
create trigger shipment_status before insert or update on public.shipments
  for each row execute function public.record_shipment_status();
