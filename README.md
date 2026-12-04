# TerraGenPH

TerraGenPH is a Flutter prototype for comparing storefront locations in
Valenzuela City for almost any kind of small business. It includes a heatmap of
scored city blocks, barangay rankings, adjustable site-scoring priorities, saved
locations, and nearby commercial-space listings.

## Search setup

After signing in, the app asks for:

1. **Business type** (required): browse 10 categories or search across all of
   them. There are 62 types, plus **Other business** for anything not listed.
   - Food & drink: carinderia, milk tea, bakery, fast food, snack stall, coffee,
     restaurant, dessert, barbecue, juice bar, catering, bar & grill
   - Retail & shops: sari-sari, mini grocery, market stall, clothing, school
     supplies, gadgets, hardware, pet shop, gifts, water refilling, appliances,
     flowers, LPG
   - Personal & business services: laundry, salon, printing, internet cafe,
     payment center, repair, tailoring, spa, photo studio, courier, travel
   - Health & wellness: pharmacy, clinic, diagnostic lab, optical, veterinary, gym
   - Education & childcare: tutorial center, daycare, arts school, skills school
   - Automotive: auto repair, motorcycle shop, car wash, vulcanizing
   - Lodging & property: dormitory, transient house, apartments, function hall
   - Industrial & office: workshop, warehouse, logistics hub, co-working, recycling
   - Entertainment: billiards & arcade, karaoke, kids play place
2. **Product or service** (required): pick a suggestion or type your own.
3. **Preferred location** (optional): a barangay, or "Anywhere in Valenzuela".

The heatmap, ranking and model pages are built from those answers. Tap the
banner at the top of the map to edit them. The type catalog is in
`lib/business_catalog.dart` and the scoring rules are in
`lib/business_profile.dart` and `lib/site_scoring.dart`:

- Stores that sell similar products count as stronger competition (for example,
  other milk tea shops for a milk tea shop). Dark diamonds on the map are direct
  competitors. The bundled store data lists food stores only, so non-food
  businesses count those stores lightly (15% by default) as general crowding.
  Add other store types to the data and list them in a type's `competitors` to
  make competition specific for that business.
- Commercial-space types that suit the business are weighted higher.
- Products popular with students give school proximity more weight.
- With a preferred barangay, its best block is the top pick, and blocks
  outside it stay dimmer and fade with distance. A barangay too small to
  contain a block falls back to its nearest blocks.
- **Other locations are always offered.** Under Ranking, the preferred
  barangay's best blocks come first, followed by "Other locations to consider":
  up to five strong blocks outside it, one per barangay, ranked by their
  city-wide score and shown with their distance from the preferred barangay.
  They are outlined on the map (and open from the "Other locations" chip), and
  their sheet shows the city-wide score because the heatmap itself dims blocks
  outside the preferred barangay.

The competitor, space-fit and student-demand values are prototype
assumptions, not measured data.

The map boundaries and sample school, business, and lot records are bundled in
`assets/city_data.json`. The point-of-interest records are prototype data, not
verified city-office listings. The website's Firestore snapshot also carries the
complete `osm_infrastructure` records and their optional grid mapping metadata.
The app stores these records separately from its existing school, business, and
lot collections; this does not change the map, scoring, or other app behavior.

Run the app with `flutter run`. The demo sign-in is:

- Email: `maria.santos@gmail.com`
- Password: `password`

Run the tests with `flutter test`.
