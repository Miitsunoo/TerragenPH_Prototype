# TerraGenPH System Flow

## System overview

```mermaid
flowchart LR
  subgraph Website["TerragenPH website"]
    People["BPLO admin / space owner"]
    Browser["Browser UI<br/>public/index.html + app.js"]
    PHP["PHP front controller + API<br/>session and role checks"]
    Admin["Admin portal<br/>map data, scoring, heatmap, reports, users"]
    Owner["Owner portal<br/>profile, commercial listings, inquiries"]
    MySQL[("MySQL<br/>website source of truth")]
    Sync["Firebase sync service<br/>server-side service account"]

    People --> Browser
    Browser <-->|"JSON requests / responses"| PHP
    PHP -->|"admin role"| Admin
    PHP -->|"owner role"| Owner
    Admin <-->|"read / update"| MySQL
    Owner <-->|"read / update"| MySQL
    MySQL -->|"public map, listings, scoring data"| Sync
    Admin -->|"manual sync or configured data-change sync"| Sync
  end

  subgraph Cloud["Firebase"]
    Snapshot[("Cloud Firestore<br/>publicData/mobileBootstrap<br/>sanitized read-only snapshot")]
  end
  Sync -->|"write snapshot"| Snapshot

  subgraph Mobile["Flutter mobile app"]
    App["App launch"]
    Bundled["Bundled assets<br/>map geometry and fallback sample data"]
    Load["CityData loader<br/>merge bundled + remote data"]
    Setup["Prototype sign-in<br/>business type, product, optional barangay"]
    Score["Local site scoring<br/>TOPSIS, traffic sources, competition,<br/>lots and hazard screening"]
    Tabs["Map · Compare · Model · Saved"]
    Local["On-device / session state<br/>saved sites persist locally;<br/>saved listings and inquiries are session-only"]

    App --> Bundled
    Snapshot -->|"read on app load"| Load
    Bundled --> Load
    Load --> Setup --> Score --> Tabs
    Tabs <-->|"adjust weights, reach, traffic kinds, hazards"| Score
    Tabs --> Local
  end
```

## Website request and data flow

1. The browser loads the single-page interface from `public/`; API requests go
   through `/api/*` to the PHP front controller.
2. PHP handles sign-in, session checks, and role-based access. Admin and owner
   requests are served from the same API but receive role-specific bootstrap
   data and permissions.
3. Admin changes and owner listing/profile/inquiry actions are stored in MySQL.
   The admin can also generate heatmaps and manage scoring settings.
4. When Firebase sync is configured, relevant public-data changes can trigger
   a sync; an admin can also request one manually.
5. The sync service builds a public snapshot and writes it to
   `publicData/mobileBootstrap`. It includes map/scoring data, schools, food
   stores, infrastructure, and public commercial listings. It excludes
   accounts, private contact details, and inquiries.

## Mobile analysis flow

1. On launch, the app loads bundled map geometry and fallback data, then reads
   the Firestore snapshot and merges the current website data into `CityData`.
2. The prototype sign-in and account state are currently local to the app; they
   do not authenticate against the website's PHP sessions.
3. The user chooses a business type, product/service, and optional preferred
   barangay. These choices select business-specific foot-traffic sources,
   competition assumptions, and hazard rules.
4. The app classifies available OSM infrastructure into foot-traffic sources
   or hazards. When remote records cover a kind, they replace that kind's
   bundled sample points; otherwise the fallback samples remain.
5. `SiteScorer` calculates block scores locally using schools, weighted
   competitors, open lots, selected traffic sources, and optional hazard
   screening. The Map presents the heatmap and selected-block details.
6. Users can add up to three blocks to Compare, adjust scoring controls in
   Model, and save sites. The app does not fetch scores from the website API.

## Integration boundaries

- MySQL is the website's source of truth. The mobile app does not connect to
  MySQL or call the website API; it reads the public Firestore document.
- Firestore client rules allow reading that public snapshot but prohibit client
  writes. Only the website's server-side sync service updates it.
- The mobile app's demo authentication is not website authentication.
- Mobile inquiries are real: the app creates a document in the Firestore
  `inquiries` collection (create-only rules). The website pulls pending
  documents with its service account, stores them in MySQL (name, email and
  phone encrypted) and flags them `imported`. They appear in the owner's
  inquiry list the next time the portal loads (at most every 30 seconds), or
  on demand through `POST /api/mobile/inquiries/pull` (admin). An inquiry can
  be unsent only until it has been imported.
- Chat: after an inquiry is sent, the user and the space owner exchange
  messages. App messages go to the Firestore `inquiryMessages` collection
  (create-only) and are imported into MySQL by the same pull. The website
  publishes each conversation to `threads/{inquiry document ID}` (read-only
  for clients, `get` only) whenever it changes, and the app listens to that
  document. The portal refreshes itself every 20 seconds, so messages are
  near-real-time but not instant: the app's messages reach the owner only
  when a portal session is open (or an admin runs the pull).
- Saved mobile sites use device storage. Saved commercial listings and inquiry
  state are kept in the current app session.
