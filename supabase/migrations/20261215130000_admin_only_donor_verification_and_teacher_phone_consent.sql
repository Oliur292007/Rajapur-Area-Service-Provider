-- Restrict donor verification to trusted administrators and enforce teacher phone consent at read time.
-- Donor managers may manage donor records, but must not self-verify them.
create or replace function public.guard_blood_donor_verification()
returns trigger
language plpgsql
set search_path = ''
as $function$
declare
  v_is_admin boolean;
begin
  v_is_admin := coalesce((select auth.jwt())->'app_metadata'->>'role' = 'admin', false);

  if tg_op = 'INSERT' then
    if new.verified_at is not null and not v_is_admin then
      raise exception 'Only an administrator can verify a blood donor';
    end if;
  elsif tg_op = 'UPDATE' then
    if new.verified_at is distinct from old.verified_at and not v_is_admin then
      raise exception 'Only an administrator can change donor verification';
    end if;
  end if;

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$function$;

drop trigger if exists guard_blood_donor_verification on public.blood_donors;
create trigger guard_blood_donor_verification
before insert or update of verified_at on public.blood_donors
for each row execute function public.guard_blood_donor_verification();

drop policy if exists "Public can read consented teacher contacts" on public.teacher_public_contacts;
create policy "Public can read consented teacher contacts"
on public.teacher_public_contacts
for select to anon, authenticated
using (
  exists (
    select 1
    from public.teachers t
    join public.educational_institutions i on i.id = t.institution_id
    where t.id = teacher_public_contacts.teacher_id
      and t.is_active = true
      and t.consent_public_phone = true
      and (i.is_public = true or i.is_active = true)
  )
);
