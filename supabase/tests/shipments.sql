-- Run as the database owner. No user or shipment is retained.
begin;
insert into auth.users(id) values ('033946b9-9f49-49c7-9b84-4b8691896030'),('033946b9-9f49-49c7-9b84-4b8691896031');
set local role authenticated;
set local request.jwt.claim.sub = '033946b9-9f49-49c7-9b84-4b8691896030';
insert into public.shipments (awb,origin,destination,shipper,consignee,description,pieces,weight_kg,eta) values ('123-12345678','RGN','BKK','Sample','Test','Books',3,20,current_date);
do $$ begin
  begin
    update public.shipments set status='delivered';
    raise exception 'skipped milestones';
  exception when raise_exception then
    if sqlerrm <> 'Invalid shipment transition' then raise; end if;
  end;
end $$;
update public.shipments set status='accepted';
update public.shipments set status='in_transit';
update public.shipments set status='arrived';
update public.shipments set status='delivered';
do $$ begin
  if (select count(*) from public.shipments where jsonb_array_length(history)=5 and status='delivered') <> 1 then raise exception 'bad history'; end if;
end $$;
set local request.jwt.claim.sub = '033946b9-9f49-49c7-9b84-4b8691896031';
do $$ begin
  if exists(select from public.shipments)
     or has_table_privilege('anon','public.shipments','select')
     or has_column_privilege('authenticated','public.shipments','history','update')
  then raise exception 'shipment isolation failed'; end if;
end $$;
select count(*) as visible_to_second_account,has_table_privilege('anon','public.shipments','select') as anon_read,has_column_privilege('authenticated','public.shipments','history','update') as can_forge_history from public.shipments;
rollback;
