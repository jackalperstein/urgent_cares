# LA County Urgent Care — SPA-level datasets

Eight CSVs, one per Los Angeles County DPH **Service Planning Area (SPA)**, covering
urgent care clinics across the whole county (all cities and unincorporated areas, not
just City-of-LA jurisdiction). Same schema as the Santa Monica pilot.

## Files (187 clinics total)

| File | SPA | Region | Clinics |
|------|-----|--------|---------|
| `spa1_antelope_valley_urgent_care.csv` | 1 | Antelope Valley | 9 |
| `spa2_san_fernando_valley_urgent_care.csv` | 2 | San Fernando Valley | 39 |
| `spa3_san_gabriel_valley_urgent_care.csv` | 3 | San Gabriel Valley | 26 |
| `spa4_metro_urgent_care.csv` | 4 | Metro LA | 22 |
| `spa5_west_urgent_care.csv` | 5 | West | 35 |
| `spa6_south_urgent_care.csv` | 6 | South | 10 |
| `spa7_east_urgent_care.csv` | 7 | East | 19 |
| `spa8_south_bay_urgent_care.csv` | 8 | South Bay / Harbor | 27 |

Schema is identical (16 columns). Santa Monica clinics from the original pilot are
included here in SPA 5. `la_county_boundary.geojson` (the county outline used by the
app) also lives in this folder.

Count history: an initial pass produced 140 clinics; a second, deeper independent
sweep (round 2) added 32 (140→172); a third pass added the 12 LA County DHS
public/county-run facilities (172→184); a fourth pass added 3 user-supplied Beverly
Hills clinics and corrected one address error (184→187) — see "Coverage" below.

## How clinics were assigned to a SPA

Cities were mapped to SPAs using the **LA County DPH authoritative city→SPA table**
(UCLA School of Public Health reproduction of the county chart). The City of Los
Angeles itself spans SPAs 2, 4, 5, 6, and 8, so LA-city addresses were assigned by
neighborhood/location (e.g., Hollywood→4, Westwood→5, Northridge→2, Watts→6,
San Pedro→8). A handful of border neighborhoods are judgment calls — verify SPA
for anything near a boundary if it matters for your analysis.

## Geocoding (to reproduce in R)

Per-row method is in `geocode_method`:
- `census_batch_tiger` (172 of 187) — US Census batch geocoder, TIGER street-range
  interpolation. Equivalent to `tidygeocoder::geocode(method = "census")` run as a
  single batch upload. Block-accurate, not rooftop.
- `osm_nominatim` (11) — OpenStreetMap Nominatim fallback for Census non-matches
  (including a few suite-suffixed addresses resolved via free-form query).
- `osm_nominatim_building` (4) — precise building matches carried over from the
  Santa Monica pilot.

## Coverage — read before using

**Chains: comprehensive-ish, but not infallible.** Locations were pulled from official
chain locators: Exer (~52, the dominant operator — absorbed the former UrgentMED
network in Nov 2023), Concentra (~20), Carbon Health (12), UCLA Health Immediate Care
(11), AME Medical Group (~9), Cedars-Sinai (4), Pomona Valley Health Centers (3), AFC,
AP Urgent Care, Providence, Kaiser, PIH Health, and others. Note: the round-2 sweep
found that even "chain" coverage had gaps (a Concentra location in Valencia and the
entire AME Medical Group were initially missed), so treat chain coverage as
high-but-not-guaranteed.

**Independents: substantially expanded, still not guaranteed exhaustive.** This is the
honest limitation. A user found a clinic (YourMD, Pico-Robertson) missing from the
first pass, which prompted a second, systematic directory + city sweep across every
SPA. That round 2 added 32 clinics — including whole operators (AME Medical Group,
Pomona Valley Health Centers, AP Urgent Care) — which tells you the first pass was
materially undercounting. The dataset is now much stronger, but the same method that
found 32 more would likely find additional single-location independents if pushed
further; directory pages (Solv, Yelp) paginate and hide many addresses. **For a
provably complete census, the right tool is the Google Places API** (Text/Nearby
Search for "urgent care" over a grid of the county, reconciled against these records) —
web-search enumeration converges slowly and cannot guarantee completeness. Thinnest
remaining areas: SPA 1 (Antelope Valley) and SPA 6 (South).

Closures found and excluded: CVS MinuteClinic (all ~25 SoCal locations, early 2024);
Adventist Health Urgent Care at 544 N Glendale Ave (their Verdugo Blvd location is
included instead).

**Public/county-run facilities: now included, previously a full blind spot.** A user
asked whether LA County DHS-operated urgent care was in the dataset — it was not. Added
all 12 facilities listed at
[dhs.lacounty.gov/our-services/urgent-care-services](https://dhs.lacounty.gov/our-services/urgent-care-services/):
9 Comprehensive/Regional Health Centers plus 3 hospital-affiliated Urgent Care Centers
(Harbor-UCLA, LA General, Olive View). These are safety-net facilities with
income-based sliding-scale fees; the 3 hospital-affiliated ones have a 24/7 ER on-site
but the *urgent care* itself keeps the specific hours listed. `parent_company` =
"LA County Dept. of Health Services (DHS)".

**On the ~350-clinic figure from lacountyhcc.org:** that page states "approximately 350
Urgent Care Centers within Los Angeles County" but provides no methodology, source, or
actual list — it's a healthcare-coalition membership page, not a directory. I could not
verify or reconcile against it, so treat it as an unsourced ballpark, not a benchmark.
If 350 is roughly accurate, this dataset (184) is capturing roughly half the county's
true clinic population, concentrated in the chain and mid-size-operator segment; the
gap is almost certainly further single-location independents (walk-in clinics run by
individual physicians or small local groups) that don't surface easily via web search
or directory aggregators. A Google Places API sweep remains the most direct way to
close that gap with something closer to ground truth.

**Round 4 (user-supplied clinics, Beverly Hills):** added Urgent Care 90210 /
Beverly Hills Concierge Doctor (9400 Brighton Way Ste 303), Dr. Farah VIP Urgent Care
(9229 Wilshire Blvd, appointment-based — walk-in availability unconfirmed), and Sollis
Health's Beverly Hills flagship (155 N San Vicente Blvd, open 24/7/365, membership
required — distinct from the existing Santa Monica Sollis location). Checking
Concentra's own site found no LA County locations beyond what was already in the
dataset. Checking RapidDoc's own site surfaced an **address error**: an earlier
third-party listing had given 3855 Wilshire Blvd Ste 110 for the Koreatown location;
RapidDoc's own homepage and location page both confirm 5600 Wilshire Blvd Unit A
(same phone number) — corrected in place rather than added as a duplicate.

## Data-quality flags to know

- **Carbon Health filed Chapter 11 bankruptcy (Feb 2026).** All 12 Carbon rows carry a
  note to verify open status — some may have closed.
- **CVS MinuteClinic** was excluded: CVS closed its ~25 SoCal MinuteClinics (incl. the
  Santa Monica one) in early 2024. No operating MinuteClinics remain in the county.
- **Concentra** is occupational-medicine + urgent care; `pediatric_services` = `no`.
- **Kaiser** locations are members-only (marked `appointment-required`, noted).
- **AME Medical Group / PIH Health:** 12472 Washington Blvd (Whittier) and 14359
  Pioneer Blvd (Norwalk) were reattributed from PIH/independent to AME Medical Group
  per Solv listings during round 2.
- **`dup_flag`** marks repeated street addresses within a SPA file.
- `NA` is used for all missing values. `hours` is `NA` for most rows — the pilot
  ("broad + verified core fields") scope captured hours only where readily available;
  chain hours are largely uniform and can be backfilled from the chain sites if needed.
- Excluded neighboring-county lookalikes that appear in LA searches (e.g., Anaheim,
  La Palma, Simi Valley, Thousand Oaks, La Habra) — these are Orange/Ventura county.

Compiled 2026-07-14 (rounds 2-4 same day).
