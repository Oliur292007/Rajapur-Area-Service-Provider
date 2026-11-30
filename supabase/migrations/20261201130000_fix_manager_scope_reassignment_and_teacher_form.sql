-- Allow every supported manager scope in the assignment table.
-- The previous CHECK constraint still listed only the three original manager types,
-- which blocked assignments to newly introduced public-directory sections.
alter table public.section_manager_assignments
  drop constraint if exists section_manager_assignments_target_type_check;

alter table public.section_manager_assignments
  add constraint section_manager_assignments_target_type_check
  check (target_type = any (array[
    'transport_operator',
    'organization',
    'educational_institution',
    'emergency_contacts',
    'places_heritage',
    'important_locations',
    'area_information',
    'local_services',
    'blood_donation'
  ]::text[]));

-- Keep the composite unique key (user_id, target_type, target_id):
-- it permits one account to manage multiple categories/targets, while an upsert
-- reactivates a previously revoked assignment for the same exact target.
