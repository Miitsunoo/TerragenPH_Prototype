# TerraGenPH

TerraGenPH is a Flutter prototype for comparing storefront locations in
Valenzuela City for almost any kind of small business. It includes a heatmap of
scored city blocks, side-by-side site comparison, adjustable site-scoring
priorities, saved sites and listings, and nearby commercial-space listings.
The app has four tabs, as in the HTML mockup: Map, Compare, Model and Saved.

See [SYSTEM_FLOW.md](SYSTEM_FLOW.md) for the website, Firebase, and mobile-app
data flow.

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

The heatmap, compare and model pages are built from those answers. Tap the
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
- **Foot traffic comes from more than schools.** Markets, factories, housing
  clusters, health facilities, churches, transport terminals, offices, malls,
  parks, government offices and construction sites also bring customers. How
  much each counts depends on the business (for example construction sites
  count fully for a hardware store and housing clusters for a sari-sari store).
  Schools count by the product's student demand, so a student-heavy product
  leans on schools and others lean on other places. The Model page lists the
  sources for the chosen business and lets you switch kinds on or off.
- **Hazard screening.** Dumpsites, sewage plants or creeks, chemical or
  industrial plants and flood-prone areas are checked against each block's
  centre. Each business has two distances per hazard: a block closer than the
  first is ruled out (hatched on the map, no score, never picked as the best site), and
  one closer than the second gets a caution and 85% of its score. The sheet for
  a block lists the hazards and their distances. The Hazards chip on the map and
  the switch on the Model page turn screening on and off. After screening the
  best remaining block is still scored 100.
- **Compare.** The block sheet has a Compare button. Up to three blocks go to
  the Compare tab, which shows them side by side (overall score, verdict, the
  three factors, hazards, traffic sources, rivals, open lots and what is
  nearby), highlights the best value in each row and explains the differences
  in plain sentences. Top 3 picks and Saved sites fill the tab in one tap. The
  counting and wording live in `lib/site_compare.dart`.
- With a preferred barangay, its best block is the top pick, and blocks
  outside it stay dimmer and fade with distance. A barangay too small to
  contain a block falls back to its nearest blocks.
- **There is no Ranking tab.** The map's best-site button (the target icon under the zoom buttons) jumps to the
  highest-scoring block that is not ruled out, and Compare's Top 3 picks fills
  the comparison with the three best blocks.
- **Saved** has three tabs: Sites (with your ratings), Listings (saved from a
  block's Commercial space sheet) and Inquiries (sent or unsent, which you can
  unsend, send again or delete). Saved sites are kept on the device; saved
  listings and inquiries last for the current session, as in the mockup.
- **How to use** is a short guide at the bottom of the Model page.

The competitor, space-fit, student-demand, foot-traffic weights and hazard
distances are prototype assumptions, not measured data or verified rules. The
hazard distances and locations need to be checked with city zoning, the health
office and flood maps (the DOH rule the mockup cites is 25 m from dumpsites,
cesspools, lagoons, chemical or manufacturing plants and sewage plants for
groceries and sari-sari stores). The weights and distances are in
`lib/site_context.dart`.

The map boundaries and sample school, business, lot, foot-traffic source
(`trafficSources`) and hazard (`hazards`) records are bundled in
`assets/city_data.json`. When the website's `infrastructure` records are
available, each record is classified from its OSM tags, amenity, subcategory or
name (see `classifyInfrastructure`). A kind found there replaces the bundled
sample points of that kind; kinds it has no records for keep the samples. OSM
has no flood-prone areas, so those stay as samples until a real flood map is
added. The point-of-interest records are prototype data, not
verified city-office listings. The website's Firestore snapshot also carries the
complete `osm_infrastructure` records and their optional grid mapping metadata.
The app stores these records separately from its school, business, and lot
collections and also uses them for the foot-traffic and hazard layers.

The mobile map uses OpenStreetMap tiles beneath its existing scored-cell and
point-of-interest overlays. It needs an internet connection to load the map;
the visible OpenStreetMap attribution links to the copyright page.

Run the app with `flutter run`. The demo sign-in is:

- Email: `maria.santos@gmail.com`
- Password: `password`

Run the tests with `flutter test`.
