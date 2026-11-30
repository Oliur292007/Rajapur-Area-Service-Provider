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

revoke all on public.manager_service_providers from public, anon;
grant select on public.manager_service_providers to authenticated;


-- Keep the existing section-manager audit trail consistent for every newly managed table.
create or replace function public.log_section_manager_change()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
 v_target_type text; v_target_id uuid; v_row_id uuid; v_old jsonb; v_new jsonb; v_teacher_id uuid; v_place_type text;
begin
 v_row_id:=coalesce((to_jsonb(new)->>'id')::uuid,(to_jsonb(old)->>'id')::uuid);
 if tg_table_name='teacher_public_contacts' then
  v_row_id:=coalesce((to_jsonb(new)->>'teacher_id')::uuid,(to_jsonb(old)->>'teacher_id')::uuid);
 end if;
 if tg_table_name in ('transport_operators','bus_routes','bus_schedules') then
  v_target_type:='transport_operator';
  if tg_table_name='transport_operators' then v_target_id:=v_row_id;
  elsif tg_table_name='bus_routes' then v_target_id:=coalesce((to_jsonb(new)->>'operator_id')::uuid,(to_jsonb(old)->>'operator_id')::uuid);
  else select r.operator_id into v_target_id from public.bus_routes r where r.id=coalesce((to_jsonb(new)->>'route_id')::uuid,(to_jsonb(old)->>'route_id')::uuid); end if;
 elsif tg_table_name in ('educational_institutions','teachers','teacher_public_contacts') then
  v_target_type:='educational_institution';
  if tg_table_name='educational_institutions' then v_target_id:=v_row_id;
  elsif tg_table_name='teachers' then v_target_id:=coalesce((to_jsonb(new)->>'institution_id')::uuid,(to_jsonb(old)->>'institution_id')::uuid);
  else v_teacher_id:=coalesce((to_jsonb(new)->>'teacher_id')::uuid,(to_jsonb(old)->>'teacher_id')::uuid); select t.institution_id into v_target_id from public.teachers t where t.id=v_teacher_id; end if;
 elsif tg_table_name='emergency_contacts' then
  v_target_type:='emergency_contacts'; v_target_id:='00000000-0000-4000-8000-000000000001'::uuid;
 elsif tg_table_name='places' then
  v_place_type:=coalesce(to_jsonb(new)->>'place_type',to_jsonb(old)->>'place_type');
  if v_place_type='important_location' then v_target_type:='important_locations'; v_target_id:='00000000-0000-4000-8000-000000000003'::uuid;
  else v_target_type:='places_heritage'; v_target_id:='00000000-0000-4000-8000-000000000002'::uuid; end if;
 elsif tg_table_name='area_statistics' then
  v_target_type:='area_information'; v_target_id:='00000000-0000-4000-8000-000000000004'::uuid;
 elsif tg_table_name='services' then
  v_target_type:='local_services'; v_target_id:='00000000-0000-4000-8000-000000000005'::uuid;
 else
  v_target_type:='organization';
  if tg_table_name='organizations' then v_target_id:=v_row_id;
  else v_target_id:=coalesce((to_jsonb(new)->>'organization_id')::uuid,(to_jsonb(old)->>'organization_id')::uuid); end if;
 end if;
 v_old:=case when tg_op in ('UPDATE','DELETE') then to_jsonb(old) else null end;
 v_new:=case when tg_op in ('INSERT','UPDATE') then to_jsonb(new) else null end;
 insert into public.section_manager_audit_logs(actor_user_id,target_type,target_id,table_name,row_id,action,old_data,new_data)
 values(auth.uid(),v_target_type,v_target_id,tg_table_name,v_row_id,tg_op,v_old,v_new);
 if tg_op='DELETE' then return old; else return new; end if;
end;
$function$;

drop trigger if exists section_manager_audit_emergency_contacts on public.emergency_contacts;
create trigger section_manager_audit_emergency_contacts after insert or update or delete on public.emergency_contacts for each row execute function public.log_section_manager_change();
drop trigger if exists section_manager_audit_places on public.places;
create trigger section_manager_audit_places after insert or update or delete on public.places for each row execute function public.log_section_manager_change();
drop trigger if exists section_manager_audit_area_statistics on public.area_statistics;
create trigger section_manager_audit_area_statistics after insert or update or delete on public.area_statistics for each row execute function public.log_section_manager_change();
drop trigger if exists section_manager_audit_services on public.services;
create trigger section_manager_audit_services after insert or update or delete on public.services for each row execute function public.log_section_manager_change();
