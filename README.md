# TerraGenPH

TerraGenPH is a Flutter prototype for comparing storefront locations in
Valenzuela City for small and start-up businesses. It includes a heatmap of
scored city blocks, side-by-side site comparison, adjustable site-scoring
priorities, saved sites and listings, owner inquiries, and nearby
commercial-space listings.
The app follows the research walkthrough (Walkthrough/Process - App) and has
five tabs: **Map, Compare, Message, Saved and Profile**.

## Sign in

Log in, create an account, or use **Forgot password?** (prototype: there is no
backend yet, so no email is sent. You confirm the account email and choose a new
password).

## Search setup

After signing in, the app asks for:

1. **Business type** (required): pick one of the 14 types from the walkthrough
   or search (search also matches the items each type sells). **Other business**
   is there for anything typed in.
   Eatery / Karinderya / Food Stall, Café / Beverage Kiosk, Sari-Sari Store /
   Convenience Store, Mini-Grocery / General Merchandise, Bakery / Bakeshop,
   Pharmacy / Drugstore, Water Refilling / LPG Retail, Hardware & Construction
   Supply, Auto & Motorcycle Parts / Repair, School & Office Supplies /
   Printing, Laundry & Garment Care, Salon / Barbershop / Wellness, Electronics
   & Gadget Shop, Pet Supplies & Feeds Store.
2. **Items to be sold** (required): you can sell several. Tap the recommended
   items for that type, or tap **Select all** when you sell everything listed
   (it becomes **Clear all**). You can also type your own items with the add
   button. Typed items are kept when you use Select all or Clear all. The
   student demand used for schools is the average across your items.
3. **Preferred location**: a barangay, or "Anywhere in Valenzuela".

The heatmap and compare pages are built from those answers. Tap the banner at
the top of the map to edit them (the heatmap regenerates). The type catalog is
in `lib/business_catalog.dart` and the scoring rules are in
`lib/business_profile.dart`, `lib/site_context.dart` and `lib/site_scoring.dart`.

## The tabs

- **Map.** Shows the heatmap. The legend chips are Customer infra, Competitors
  (same business type counts as a competitor), Available space and Hazards.
  Tapping a block gives its suitability rating, what the grid contains (nearby
  infra, competitors, available space), and buttons to **Save site**,
  **Compare this site** and **Available space**. Available space lists the
  nearby listings with the price, location, owner, contact, a picture, and Save
  and Send inquiry buttons. The sliders button on the map opens **Scoring and
  safety** (the old Model page): factor weights, which places count as customer
  infrastructure, hazard screening and a how-to guide.
- **Listings (storefronts only, for now).** Each available space is a
  storefront for lease. Its card has swipeable pictures, the exact address,
  rent, size and main features. **View details** opens the full page: pictures,
  exact address, a description, features, lease details (floors, lease term,
  advance and deposit, availability) and the owner's name, email, contact
  number and any social media (tap one to copy it). The same details are in the
  Message tab (Space info) and the Saved tab (Saved listings).
- **Compare.** Kept simple: a score card for each block (A, B, C; the best one
  is outlined), one bar per factor (foot traffic, low competition, space
  availability; longer is better), any hazard warnings and a short **Decision
  recommendation**. **See full comparison** opens the detailed table (nearby
  infra, competitors, available space, hazards and more, with the best value in
  each row highlighted). **Save analysis** saves the compared blocks to Saved
  sites and **Add location** goes back to the map to pick another block. To
  compare, pick a candidate site, browse the map again, and tap Compare this
  site on one or two more. Top 3 picks fills it in one tap.
- **Message.** Inquiries you sent to space owners (sent or unsent, with unsend,
  send again and delete) and a Space info view with the details of each space.
- **Saved.** Saved listings and saved sites. Saved sites (with your ratings) are
  kept on the device; saved listings and inquiries last for the current session.
- **Profile.** Update your account, notifications, sign out or delete.

## How the heatmap scores a block

- Stores that sell similar products count as stronger competition (for example,
  other milk tea shops for a café). Dark diamonds on the map are direct
  competitors. The bundled store data lists food stores only, so non-food
  businesses count those stores lightly (15% by default) as general crowding.
  Add other store types to the data and list them in a type's `competitors` to
  make competition specific for that business.
- Commercial-space types that suit the business are weighted higher.
- **Customer infrastructure comes from more than schools.** Markets, factories,
  housing clusters, health facilities, churches, transport terminals, offices,
  malls, parks, government offices and construction sites also bring customers.
  How much each counts depends on the business (for example construction sites
  count fully for hardware and housing clusters for a sari-sari store). Schools
  count by the product's student demand. You can switch kinds on or off under
  Scoring and safety.
- **Hazard screening.** Dumpsites, sewage plants or creeks, chemical or
  industrial plants and flood-prone areas are checked against each block's
  centre. Each business has two distances per hazard: a block closer than the
  first is ruled out (hatched on the map, no score, never picked as the best
  site), and one closer than the second gets a caution and 85% of its score.
  The block sheet lists the hazards and their distances. The Hazards chip on the
  map and the switch under Scoring and safety turn screening on and off. After
  screening the best remaining block is still scored 100.
- With a preferred barangay, its best block is the top pick, and blocks outside
  it stay dimmer and fade with distance. A barangay too small to contain a block
  falls back to its nearest blocks.
- There is no Ranking tab. The map's best-site button (the target icon under the
  zoom buttons) jumps to the highest-scoring block that is not ruled out.

The competitor, space-fit, student-demand, foot-traffic weights and hazard
distances are prototype assumptions, not measured data or verified rules. The
hazard distances and locations need to be checked with city zoning, the health
office and flood maps (the DOH rule the mockup cites is 25 m from dumpsites,
cesspools, lagoons, chemical or manufacturing plants and sewage plants for
groceries and sari-sari stores). The weights and distances are in
`lib/site_context.dart`.

The 24 bundled listings are made-up storefronts. Each has `address`, `owner`,
`email`, `contact`, optional `socials` (platform to handle), `description`,
`features`, `details` (lease terms) and `photos`. The three sample pictures are
in `assets/listings/` (add or replace pictures there and list them in each
listing's `photos`; web links work too, and a drawn storefront shows when a
picture is missing). Listings are marked `sample` and say so on the details
page. The website's listing records may carry the same fields (`contact` or
`phone`, `email`, `address`, `description`, `photoUrl` or `photos`).

For now only storefronts are listed (`storefrontOnly` in `lib/site_data.dart`):
website listings of other types such as corner lots or stalls are left out, and
the business types' space-type fit is switched off (`preferredLots` is empty).
Set `storefrontOnly` to false and fill in `preferredLots` to bring them back.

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

Run the app with `flutter run`. The demo sign-in is:

- Email: `maria.santos@gmail.com`
- Password: `password`

Run the tests with `flutter test`.
