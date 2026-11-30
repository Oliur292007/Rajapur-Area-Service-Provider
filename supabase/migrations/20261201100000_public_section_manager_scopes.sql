-- Scoped manager CRUD for the five public directory sections.
-- Section assignments use stable sentinel UUIDs, not content-row identifiers.
create index if not exists section_manager_assignments_scope_idx
  on public.section_manager_assignments (target_type, target_id, user_id)
  where is_active = true;

do $$
declare
  scope record;
  action text;
  policy_name text;
  permission_key text;
  predicate text;
  policy_expr text;
begin
  for scope in
    select * from (values
      ('emergency_contacts','emergency_contacts','00000000-0000-4000-8000-000000000001','Emergency Contacts','true'),
      ('places','places_heritage','00000000-0000-4000-8000-000000000002','Heritage Places','place_type <> ''important_location'''),
      ('places','important_locations','00000000-0000-4000-8000-000000000003','Important Locations','place_type = ''important_location'''),
      ('area_statistics','area_information','00000000-0000-4000-8000-000000000004','Area Information','true'),
      ('services','local_services','00000000-0000-4000-8000-000000000005','Local Services','exists (select 1 from public.service_providers p where p.id = services.provider_id and p.verification_status = ''verified'' and p.is_active = true)')
    ) as s(table_name,target_type,target_id,display_name,row_filter)
  loop
    foreach action in array array['select','insert','update','delete'] loop
      permission_key := case action when 'select' then 'view' when 'insert' then 'add' when 'update' then 'edit' else 'delete' end;
      policy_name := case action when 'select' then 'Assigned managers read ' when 'insert' then 'Assigned managers insert ' when 'update' then 'Assigned managers update ' else 'Assigned managers delete ' end || lower(scope.display_name);
      predicate := format(
        'exists (select 1 from public.section_manager_assignments a where a.user_id = (select auth.uid()) and a.target_type = %L and a.target_id = %L::uuid and a.is_active and coalesce((a.permissions->>%L)::boolean, false))',
        scope.target_type, scope.target_id, permission_key
      );
      policy_expr := '(' || scope.row_filter || ') and (' || predicate || ')';
      execute format('drop policy if exists %I on public.%I', policy_name, scope.table_name);
      if action = 'select' then
        execute format('create policy %I on public.%I for select to authenticated using (%s)', policy_name, scope.table_name, policy_expr);
      elsif action = 'insert' then
        execute format('create policy %I on public.%I for insert to authenticated with check (%s)', policy_name, scope.table_name, policy_expr);
      elsif action = 'update' then
        execute format('create policy %I on public.%I for update to authenticated using (%s) with check (%s)', policy_name, scope.table_name, policy_expr, policy_expr);
      else
        execute format('create policy %I on public.%I for delete to authenticated using (%s)', policy_name, scope.table_name, policy_expr);
      end if;
    end loop;
  end loop;
end $$;

-- Managers can choose only verified, active service providers when adding a service.
drop policy if exists "Assigned managers read verified service providers" on public.service_providers;
create policy "Assigned managers read verified service providers"
on public.service_providers for select to authenticated
using (
  verification_status='verified' and is_active=true and exists (
    select 1 from public.section_manager_assignments a
    where a.user_id=(select auth.uid())
      and a.target_type='local_services'
      and a.target_id='00000000-0000-4000-8000-000000000005'::uuid
      and a.is_active and coalesce((a.permissions->>'view')::boolean,false)
  )
);

create or replace view public.manager_service_providers
with (security_invoker=true)
as
select id,business_name
from public.service_providers
where verification_status='verified' and is_active=true;

grant select on public.manager_service_providers to authenticated;
