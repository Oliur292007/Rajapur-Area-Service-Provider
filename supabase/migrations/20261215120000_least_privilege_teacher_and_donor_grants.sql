-- Least-privilege grants for public directory contact tables.
-- RLS does not apply to TRUNCATE, so authenticated roles must never receive it.
revoke all privileges on table public.teachers from anon;
grant select on table public.teachers to anon;

revoke all privileges on table public.teacher_public_contacts from anon;
grant select on table public.teacher_public_contacts to anon;

revoke truncate on table public.teachers, public.teacher_public_contacts, public.blood_donors from anon, authenticated;
