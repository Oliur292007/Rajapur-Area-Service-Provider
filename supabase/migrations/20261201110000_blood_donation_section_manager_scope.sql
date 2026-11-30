-- Blood Donation section manager scope.
-- Managers receive access only through an explicit section_manager_assignments row.
-- Public donor records must be active, verified, and explicitly opted in.

create index if not exists section_manager_blood_donation_scope_idx
  on public.section_manager_assignments (user_id, target_type, target_id)
  where is_active = true and target_type = 'blood_donation';

drop policy if exists "Public can view opted-in active donors" on public.blood_donors;
create policy "Public can view opted-in verified active donors"
on public.blood_donors for select to anon, authenticated
using (is_active = true and consent_public_contact = true and verified_at is not null);

drop policy if exists "Assigned blood donation managers read donors" on public.blood_donors;
create policy "Assigned blood donation managers read donors"
on public.blood_donors for select to authenticated
using (
  exists (
    select 1 from public.section_manager_assignments a
    where a.user_id = (select auth.uid())
      and a.target_type = 'blood_donation'
      and a.target_id = '00000000-0000-4000-8000-000000000006'::uuid
      and a.is_active
      and coalesce((a.permissions->>'view')::boolean, false)
  )
);

drop policy if exists "Assigned blood donation managers add donors" on public.blood_donors;
create policy "Assigned blood donation managers add donors"
on public.blood_donors for insert to authenticated
with check (
  exists (
    select 1 from public.section_manager_assignments a
    where a.user_id = (select auth.uid())
      and a.target_type = 'blood_donation'
      and a.target_id = '00000000-0000-4000-8000-000000000006'::uuid
      and a.is_active
      and coalesce((a.permissions->>'add')::boolean, false)
  )
  and (is_active = false or (consent_public_contact = true and verified_at is not null))
);

drop policy if exists "Assigned blood donation managers edit donors" on public.blood_donors;
create policy "Assigned blood donation managers edit donors"
on public.blood_donors for update to authenticated
using (
  exists (
    select 1 from public.section_manager_assignments a
    where a.user_id = (select auth.uid())
      and a.target_type = 'blood_donation'
      and a.target_id = '00000000-0000-4000-8000-000000000006'::uuid
      and a.is_active
      and coalesce((a.permissions->>'edit')::boolean, false)
  )
)
with check (
  exists (
    select 1 from public.section_manager_assignments a
    where a.user_id = (select auth.uid())
      and a.target_type = 'blood_donation'
      and a.target_id = '00000000-0000-4000-8000-000000000006'::uuid
      and a.is_active
      and coalesce((a.permissions->>'edit')::boolean, false)
  )
  and (is_active = false or (consent_public_contact = true and verified_at is not null))
);

drop policy if exists "Assigned blood donation managers delete donors" on public.blood_donors;
create policy "Assigned blood donation managers delete donors"
on public.blood_donors for delete to authenticated
using (
  exists (
    select 1 from public.section_manager_assignments a
    where a.user_id = (select auth.uid())
      and a.target_type = 'blood_donation'
      and a.target_id = '00000000-0000-4000-8000-000000000006'::uuid
      and a.is_active
      and coalesce((a.permissions->>'delete')::boolean, false)
  )
);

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
 elsif tg_table_name='blood_donors' then
  v_target_type:='blood_donation'; v_target_id:='00000000-0000-4000-8000-000000000006'::uuid;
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

drop trigger if exists section_manager_audit_blood_donors on public.blood_donors;
create trigger section_manager_audit_blood_donors
after insert or update or delete on public.blood_donors
for each row execute function public.log_section_manager_change();
