# Full Website Dynamic UI Migration — Pass 1

## Objective
Remove the inconsistent legacy page presentation and route old deep links into the current responsive, Supabase-backed category directory pages.

## Completed
- Added `assets/js/legacy-redirect.js` with explicit route mappings for the former static HTML pages.
- Added `assets/css/legacy-redirect.css` using the shared application design tokens and responsive layout.
- Replaced the legacy presentation on 37 old root-level HTML pages with a lightweight compatibility screen that routes visitors into the current dynamic category experience.
- Preserved familiar legacy URLs as compatibility entry points; links to old pages no longer render the old `main.css` / `main.js` UI.
- Mapped historical pages into live directory categories:
  - Healthcare: clinics, doctors and hospital pages.
  - Education: school, college and education pages.
  - Transport: operator pages and bus listings.
  - Blood Donation, Emergency Contacts, Important Locations, Places & Heritage and Rajapur Information.
- For named legacy pages, the original name/topic is passed as the category search query where appropriate.
- Existing legacy source content remains archived in the private Supabase staging tables; no old record is automatically published by this UI migration.
- Current modern pages (home, category, healthcare, institution, admin and manager) remain in place.
- All code committed directly to `main`; no branches created.

## Compatibility behavior
Legacy URLs redirect to `category.html?slug=<category>&q=<optional-search-term>`. The current category page reads the query string and applies the initial search. If JavaScript is unavailable, a styled fallback link remains visible.

## Not in this pass
- No legacy source record has been imported or published.
- No clinic, school, operator, doctor, donor, or schedule operational status has been changed.
- User-requested real-account manager CRUD testing remains for the user; no test manager account was created.
- The old `main.css` and `main.js` assets are retained for rollback/reference and are no longer loaded by the converted legacy pages.

## Next pass
- Audit remaining static content and internal links across all live templates.
- Ensure category and detail pages use a consistent header/footer, language and theme controls.
- Convert any remaining standalone content into database-driven records where a matching schema exists, without publishing unverified legacy data.


# Full Website Dynamic UI Migration — Pass 2

## Scope
Continue the responsive, Supabase-backed public-site audit after the legacy compatibility-page pass. Authentication and section-manager workflows were intentionally left unchanged.

## Code fixes
- Moved the Places & Heritage place-type label helper to module scope. The directory loader previously referenced a helper declared only inside the card renderer, which could throw a `ReferenceError` before heritage records were rendered.
- Fixed a literal escaped-newline sequence in `assets/js/about.js` that made the module invalid JavaScript.
- Updated homepage global search to query the privacy-safe `public_doctors` view rather than the underlying `doctors` table.
- Aligned transport global search visibility with the directory: include records marked public or active, while the UI still indicates verification status for inactive public operators.
- Hardened the PostgREST OR-search term sanitizer to neutralize commas as well as wildcard and filter syntax characters.

- Kept Places & Heritage and Important Locations place-type labels language-aware after toggling Bangla/English without requiring a page reload.

## Database verification
Read-only verification on 2026-11-30:
- Places: 14 active / 14 total.
- Emergency contacts: 6 active / 6 total.
- Area statistics: 0 records.
- Published general listings: 0.
- Published services: 0.

No fabricated data was added. Empty states remain the correct public behavior for categories with no published records.

## Security observations
- Public SELECT policies for places and emergency contacts are constrained to active rows.
- Public SELECT policy for listings is constrained to `status = 'published'`.
- Public SELECT policy for services is constrained to `status = 'published'`.
- Area statistics currently have a public SELECT policy; no records exist at this time.
- The global doctor search now uses the safe public view so phone visibility and listed-facility rules remain controlled by the view.

## Not included
- No changes to manager authentication, manager assignments, or manager CRUD.
- No Vercel deployment was triggered.
- No legacy data was bulk-published beyond the previously confirmed Places & Heritage and Emergency Contact records.

## Remaining audit
- Browser-level smoke test of all nine categories in Bangla and English.
- Verify the live deployment after the user-authorized deployment window.
- Continue checking legacy pages and search result routing against each category's public query.


# Places subcategories and hospital listing — 2026-11-30

## Places & Heritage
- Added separate place categories: Heritage, Historical Places, Tourist Spots, Religious Places, Natural Places, Important Locations, and Other.
- Added category filter chips to the public Places & Heritage page, including per-category counts and combined text search.
- Added Bangla and English labels for every category.
- Added `historical_place` to the database `places.place_type` constraint; existing place records and categories were preserved.
- Replaced the free-text place type field in the Directory Admin editor with a category selector. Existing records can be re-categorized during edit; the Edge Function validates allowed values.
- Updated and deployed `public-directory-admin` Edge Function (version 4).

## Healthcare
- Added Rajapur Upazila Health Complex under the existing `hospital` organization category.
- Official DGHS Facility Registry identifies the facility in Rajapur, Jhalokathi, lists its address, official phone and email, and records its facility type as Upazila Health Complex: https://hris.mohfw.gov.bd/public/facility-registry/facilities/2020/profile
- The public directory displays it under the Hospital label. Existing clinic and hospital records were not changed.

## Verification notes
- Database insert was idempotent and returned one active, public hospital organization record.
- Public category filters derive counts from the currently returned active place records; no legacy or unverified place data was added.
- Vercel deployment status is checked separately after the GitHub commits.


# Places & Heritage dedicated detail pages — 2026-11-30

## Public directory behavior
- Removed Important Locations from the Places & Heritage category filter chips and counts.
- The Places & Heritage query now excludes `place_type = important_location`; those records remain available through the separate Important Locations category.
- Every active Places & Heritage card now links to its own detail URL: `place.html?id=<place UUID>`.
- Reclassified Saturia Zamindar Bari from Heritage to Historical Places; other existing records were retained in their existing classifications.

## Detail page
- Added a reusable, database-driven individual place page with category, name, summary, history, description, visitor information, opening hours, map, optional contact/website, cover image and gallery.
- Detail page only loads active records that are not Important Locations.
- Added optional structured place fields: `how_to_reach`, `best_time_to_visit`, `visitor_tips`, `facilities`, `cover_image_url`, and `gallery_urls`.
- Directory Admin can now edit these fields, including a JSON array of up to 20 HTTP(S) gallery image URLs. Existing fields for description, historical details, address, map coordinates and opening hours remain available.
- Updated the admin Edge Function to select, validate and save the new detail fields; deployed version 5.
- Empty optional details and images remain blank rather than being fabricated. Existing historical narratives are rendered as readable paragraphs.

## Existing public place records
- 7 active non-Important-Location places remain in Places & Heritage.
- 7 active Important Location records remain in their separate category.
- No place records were deleted.


# Place page visual redesign and visitor experiences — 2026-11-30

- Rebuilt the place detail template into a visual profile with a large photographic hero, structured history and visitor-information cards, a gallery, map, and a responsive visitor-experience area.
- Added Bangla content columns for place names, descriptions, history, address and visitor guidance. Existing verified active place records now have Bengali names and Bengali narrative content; the language toggle switches the actual database content, not only interface labels.
- Added CC BY-SA 4.0 Wikimedia Commons cover photographs for Bishkhali River, Galua Paka Mosque, Khanbari Mosque Complex and Saturia Zamindar Bari, with author/license/source attribution displayed on each page. The other heritage pages keep the image slot ready for verified photos rather than showing unrelated stock images.
- Added optional bilingual content and photo attribution fields to Directory Admin.
- Added `place_experiences` with public insert restricted to pending submissions, public read restricted to approved/published entries, 1–5 rating, visit date, visitor text and optional photo URL. RLS is enabled; visitors cannot publish or modify their own submissions.
- Visitor submissions remain pending until reviewed. No visitor personal contact information is collected.
