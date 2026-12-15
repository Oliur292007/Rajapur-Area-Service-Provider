-- Remove nonessential API-role privileges from public schema objects.
-- TRUNCATE bypasses RLS, so neither anon nor authenticated should have it.
revoke truncate on all tables in schema public from anon, authenticated;

-- Private manager assignment and audit tables are never exposed to anonymous clients.
revoke all privileges on table public.section_manager_assignments from anon;
revoke all privileges on table public.section_manager_audit_logs from anon;

-- Public directory backing tables/views are read-only for anonymous clients.
revoke all privileges on table public.doctor_public_contacts from anon;
grant select on table public.doctor_public_contacts to anon;

revoke all privileges on table public.educational_institutions from anon;
grant select on table public.educational_institutions to anon;

revoke all privileges on table public.public_doctors from anon;
grant select on table public.public_doctors to anon;

revoke all privileges on table public.public_doctor_schedules from anon;
grant select on table public.public_doctor_schedules to anon;

revoke all privileges on table public.public_teachers from anon;
grant select on table public.public_teachers to anon;
