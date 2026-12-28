alter table public.shipments
  add column shipper_phone text check (length(shipper_phone) <= 40),
  add column shipper_address text check (length(shipper_address) <= 500);

grant insert (shipper_phone, shipper_address), update (shipper_phone, shipper_address)
  on public.shipments to authenticated;
