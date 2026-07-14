# Urgent Care Mapping — Los Angeles County

Datasets and a Shiny map of urgent care clinics across all of LA County, split by
Department of Public Health Service Planning Area (SPA). Grew out of a Santa Monica
pilot; the county data now lives entirely in `la_county/`.

## Files

- `la_county/` — eight per-SPA CSVs (140 clinics) plus `la_county/README.md`
  documenting method, coverage, and data-quality flags. This is the single source
  of truth for the clinic data.
- `la_county/la_county_boundary.geojson` — LA County boundary polygon (OpenStreetMap
  via Nominatim), drawn as an outline layer under the markers.
- `app.R` — single-file Shiny app; run with `shiny::runApp()` from this folder. It
  reads every `la_county/spa*.csv` file and combines them.

## Running the app

```r
install.packages(c("shiny", "leaflet", "dplyr"))  # once, if missing
shiny::runApp()
```

The app has a `leaflet` map (LA County boundary outline, marker clustering, colored by
the largest chains with an "Other / independent" catch-all), sidebar filters for
region/SPA, parent company, walk-in vs. appointment, and pediatric services, and two
reactive summary tabs (counts by chain and by region). Markers update via
`leafletProxy` so the base map isn't rebuilt on every filter change.

## Data conventions

- Missing values are literal `NA` (never blank strings or "N/A").
- `dup_flag = TRUE` marks likely duplicate/stale listings rather than dropping them;
  the app hides flagged rows by default (sidebar checkbox to include).
- `walk_in` is a clean categorical; nuances (membership, occupational focus) are in
  `notes`.
- Geocoding method is per-row in `geocode_method` (mostly `census_batch_tiger`, with
  `osm_nominatim` fallback). Reproducible in R via `tidygeocoder`.

See `la_county/README.md` for the full coverage write-up, SPA assignment logic, and
flags (Carbon Health bankruptcy, MinuteClinic closures, Exer/UrgentMED merger, etc.).
