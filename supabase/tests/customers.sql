begin;
insert into auth.users(id) values ('033946b9-9f49-49c7-9b84-4b8691896030'),('033946b9-9f49-49c7-9b84-4b8691896031');
set local role authenticated;
set local request.jwt.claim.sub = '033946b9-9f49-49c7-9b84-4b8691896030';
insert into public.customer_contacts(name,phone,email,notes) values ('Sample Trade','','','');
update public.customer_contacts set phone='123',notes='Demo';
do $$ begin
  if (select count(*) from public.customer_contacts where phone='123') <> 1 then raise exception 'edit failed'; end if;
  begin
    insert into public.customer_contacts(name) values ('  sample   TRADE  ');
    raise exception 'duplicate accepted';
  exception when unique_violation then null;
  end;
end $$;
set local request.jwt.claim.sub = '033946b9-9f49-49c7-9b84-4b8691896031';
do $$ begin
  if exists(select from public.customer_contacts)
    or has_table_privilege('anon','public.customer_contacts','select')
    or has_column_privilege('authenticated','public.customer_contacts','owner_id','update')
  then raise exception 'customer isolation failed'; end if;
  update public.customer_contacts set phone='456';
  if found then raise exception 'cross-account edit'; end if;
end $$;
insert into public.customer_contacts(name) values ('Sample Trade');
select count(*) as own_records from public.customer_contacts;
rollback;
