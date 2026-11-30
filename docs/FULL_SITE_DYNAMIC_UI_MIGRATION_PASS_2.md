# Full Website Dynamic UI Migration — Pass 2

## Modern About page
- Replaced the legacy `about.html` redirect with a complete page using the shared app header, footer, responsive styles, theme preference and language preference.
- The page loads active directory categories directly from Supabase.
- Category names and descriptions are localized in Bangla and English.
- Navigation links to Emergency now point directly to the dynamic category route rather than an intermediate legacy URL.

## Not-found experience
- Added a responsive bilingual `404.html` page.
- It reuses the global light/dark/system preference and Bangla/English preference.
- It provides direct links to Home, Healthcare, Education and Transport.
- Uses the same developer credit and primary navigation identity.

## Compatibility routing
- `about.html` has been removed from the legacy redirect map.
- The other legacy root pages continue to route to the current category experience.
- Existing source archive and original legacy assets remain untouched.

## Live data inventory
Current live directory category pages read from Supabase tables. The current inventory shows that several content tables are still empty:
- `listings`: 0
- `places`: 14 active records (7 heritage/natural/religious/cultural records and 7 important-location names)
- `emergency_contacts`: 6 active records
- `area_statistics`: 0
- `blood_donors`: 0
- `services`: 0
These are not filled with invented or unverified data. A later admin content-management workflow is needed to add and verify genuine records.

## Deployment
- Changes committed directly to `main`.
- Production deployment is intentionally deferred until the Vercel daily deployment limit resets, as requested.
- No user manager-account QA or CRUD testing was performed.

## Verified legacy content restored
- Restored and activated seven heritage records: Bishkhali River, Khanbari Mosque Complex, Saturia Zamindar Bari, Galua Paka Mosque, Rajapur Shital Pati Craft, Rajapur Weaving Industry and Rajapur Pan Baraj Heritage.
- Restored seven Important Locations names from the archived page as active `important_location` records. These are name-only because the archived source did not provide verified addresses, phones or coordinates.
- Restored six active emergency contact rows from the verified legacy emergency page:
  - Rajapur Police Station: +8801320154123 (alternate +8801320154128)
  - Fire Service: +8801901023957
  - Local ambulance: +8801776882026, +8801962418597 and +8801716506169
  - National emergency number: 999
  - Health service contact recorded in the archived ambulance section: 16263
- The Important Locations category now combines published listings with active `places` records whose type is `important_location`.
- Emergency card titles and heritage place types support Bangla/English; call links and map links are rendered where the relevant data exists.
- Fixed malformed newline escapes in `assets/js/category.js` and ensured generic cards display alternate contacts and map links.
- Blood donor data, doctor schedules, transport schedules and incomplete area statistics were not activated.
- Verified database counts: 14 active places and 6 active emergency contact rows.
