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

- **Map.** Shows an OpenStreetMap basemap with the heatmap overlaid. The legend
  chips are Customer infra, Competitors (same business type counts as a
  competitor), and Available space.
  Tapping a block gives its suitability rating, what the grid contains (nearby
  infra, competitors, available space), and buttons to **Save site**,
  **Compare this site** and **Available space**. Available space lists the
  nearby listings with the price, location, owner, contact, a picture, and Save
  and Send inquiry buttons. The sliders button on the map opens **Scoring
  settings** (the old Model page): factor weights, which places count as
  customer infrastructure, and a how-to guide.
- **Listings (storefronts only, for now).** Each available space is a
  storefront for lease. Its card has swipeable pictures, the exact address,
  rent, size and main features. **View details** opens the full page: pictures,
  exact address, a description, features, lease details (floors, lease term,
  advance and deposit, availability) and the owner's name, email, contact
  number and any social media (tap one to copy it). The same details are in the
  Message tab (Space info) and the Saved tab (Saved listings).
- **Compare.** Kept simple: a score card for each block (A, B, C; the best one
  is outlined), one bar per factor (foot traffic, low competition, space
  availability; longer is better), and a short **Decision recommendation**.
  **See full comparison** opens the detailed table (nearby infra, competitors,
  available space, and more, with the best value in each row highlighted).
  **Add location** goes back to the map to pick another block. To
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
  Scoring settings.
- With a preferred barangay, its best block is the top pick, and blocks outside
  it stay dimmer and fade with distance. A barangay too small to contain a block
  falls back to its nearest blocks.
- There is no Ranking tab. The map's best-site button (the target icon under the
  zoom buttons) jumps to the highest-scoring block.

The competitor, space-fit, student-demand and foot-traffic weights are
prototype assumptions, not measured data or verified rules. The weights are in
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

The map boundaries and sample school, business, lot, and foot-traffic source
(`trafficSources`) records are bundled in
`assets/city_data.json`. When the website's `infrastructure` records are
available, each record is classified from its OSM tags, amenity, subcategory or
name (see `classifyInfrastructure`). Only named website records are used: the
bundled sample points are dropped, even for kinds with no website records. The
point-of-interest records are prototype data, not verified city-office
listings. The website's Firestore snapshot also carries the
complete `osm_infrastructure` records and their optional grid mapping metadata.
The app stores these records separately from its school, business, and lot
collections and uses them for foot-traffic scoring.

Run the app with `flutter run`. The demo sign-in is:

- Email: `maria.santos@gmail.com`
- Password: `password`

Run the tests with `flutter test`.

## OpenStreetMap infrastructure

`assets/osm_infrastructure.json` holds 1,151 named places in Valenzuela City
exported from OpenStreetMap with Overpass Turbo. `CityData.load()` adds them to
the website's `infrastructure` list (a website record with the same OSM type and
ID wins), and they go through the same `classifyInfrastructure` rules. Refresh
the file by re-running the Overpass query and converting the GeoJSON export.
Data (c) OpenStreetMap contributors, available under the ODbL 1.0
(https://www.openstreetmap.org/copyright).
