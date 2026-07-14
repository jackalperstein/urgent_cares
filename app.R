# Urgent care clinic map - Los Angeles County
# Run from this folder (the RStudio project root) with shiny::runApp()
#
# Required packages -- install any that are missing:
#   install.packages(c("shiny", "leaflet", "dplyr"))

library(shiny)
library(leaflet)
library(dplyr)

# Read all per-SPA CSVs from la_county/ and tag each row with its region.
data_dir  <- "la_county"
spa_files <- list.files(data_dir, pattern = "^spa[0-9].*\\.csv$", full.names = TRUE)

region_from_file <- function(path) {
  base <- basename(path)
  num  <- sub("^spa([0-9]+)_.*", "\\1", base)
  slug <- sub("^spa[0-9]+_(.*)_urgent_care\\.csv$", "\\1", base)
  label <- tools::toTitleCase(gsub("_", " ", slug))
  paste0("SPA ", num, " - ", label)
}

clinics <- bind_rows(lapply(spa_files, function(f) {
  d <- read.csv(f, fileEncoding = "UTF-8", stringsAsFactors = FALSE)
  d$region <- region_from_file(f)
  d
}))

# dup_flag comes in as "TRUE"/"FALSE" text; coerce to logical for filtering.
clinics$dup_flag <- as.logical(clinics$dup_flag)

# LA County boundary outline (OpenStreetMap via Nominatim), read as a GeoJSON
# string. Drawn under the clinic markers to give geographic context.
county_boundary <- paste(
  readLines(file.path(data_dir, "la_county_boundary.geojson"), warn = FALSE),
  collapse = ""
)

# Regions sorted by SPA number for the filter.
region_levels <- clinics %>%
  distinct(region) %>%
  arrange(as.integer(sub("^SPA ([0-9]+).*", "\\1", region))) %>%
  pull(region)

# There are too many companies to give each a distinct color, so color the
# largest chains individually and lump the rest into "Other / independent".
chain_counts <- sort(table(clinics$parent_company), decreasing = TRUE)
top_chains   <- names(chain_counts)[seq_len(min(8, length(chain_counts)))]
clinics$chain_group <- ifelse(clinics$parent_company %in% top_chains,
                              clinics$parent_company, "Other / independent")
group_levels  <- c(sort(setdiff(unique(clinics$chain_group), "Other / independent")),
                   "Other / independent")
chain_palette <- colorFactor("Paired", domain = group_levels)

ui <- fluidPage(
  titlePanel("Urgent Care Clinics - Los Angeles County"),

  sidebarLayout(
    sidebarPanel(
      width = 3,

      # Filter by SPA region
      checkboxGroupInput(
        "regions", "Region (SPA)",
        choices  = region_levels,
        selected = region_levels
      ),

      # Filter by parent company. Empty selection = show all companies.
      selectizeInput(
        "companies", "Parent company / chain",
        choices  = sort(unique(clinics$parent_company)),
        selected = NULL, multiple = TRUE,
        options  = list(placeholder = "All companies")
      ),

      # Filter by walk-in vs appointment policy
      selectInput(
        "walk_in", "Walk-in vs. appointment",
        choices = c("All", sort(unique(clinics$walk_in)))
      ),

      # Filter by pediatric services
      selectInput(
        "peds", "Pediatric services",
        choices = c("All", sort(unique(clinics$pediatric_services)))
      ),

      # Flagged rows are likely duplicates or stale listings; hidden by default
      checkboxInput(
        "show_flagged", "Include flagged duplicate/stale listings",
        value = FALSE
      ),
      helpText("Colors mark the largest chains; smaller chains and independents",
               "share the \"Other / independent\" color. See the CSV notes column",
               "for per-clinic caveats (e.g. Carbon Health bankruptcy status).")
    ),

    mainPanel(
      width = 9,
      tabsetPanel(
        tabPanel(
          "Map",
          leafletOutput("clinic_map", height = "calc(100vh - 160px)")
        ),
        tabPanel(
          "Summary by chain",
          h4("Clinic counts by chain (active filters)"),
          tableOutput("chain_summary")
        ),
        tabPanel(
          "Summary by region",
          h4("Clinic counts by region (active filters)"),
          tableOutput("region_summary")
        )
      )
    )
  )
)

server <- function(input, output, session) {

  # Apply the sidebar filters to the dataset
  filtered <- reactive({
    d <- clinics %>% filter(region %in% input$regions)
    if (length(input$companies) > 0) d <- d %>% filter(parent_company %in% input$companies)
    if (input$walk_in != "All")      d <- d %>% filter(walk_in == input$walk_in)
    if (input$peds != "All")         d <- d %>% filter(pediatric_services == input$peds)
    if (!input$show_flagged)         d <- d %>% filter(!dup_flag)
    d
  })

  # Render the base map once; markers are added/updated via leafletProxy so the
  # tiles and legend aren't rebuilt on every filter change (matters at county scale).
  output$clinic_map <- renderLeaflet({
    leaflet(options = leafletOptions(preferCanvas = TRUE)) %>%
      addTiles() %>%
      # County boundary sits between the basemap and the clinic markers
      addGeoJSON(
        county_boundary,
        weight = 2, color = "#2c3e50", opacity = 0.8,
        fill = TRUE, fillColor = "#2c3e50", fillOpacity = 0.05,
        group = "County boundary"
      ) %>%
      setView(lng = -118.25, lat = 34.05, zoom = 9) %>%
      addLegend(
        position = "bottomright",
        pal      = chain_palette,
        values   = group_levels,
        title    = "Parent company"
      )
  })

  # Redraw markers when filters change. Markers live in the "clinics" group and
  # are cleared/re-added rather than rebuilding the whole map.
  observe({
    d <- filtered()
    proxy <- leafletProxy("clinic_map") %>% clearGroup("clinics")
    if (nrow(d) > 0) {
      proxy %>% addCircleMarkers(
        data = d, group = "clinics",
        lng = ~longitude, lat = ~latitude,
        radius = 8, weight = 2, opacity = 1, fillOpacity = 0.85,
        color = "white", fillColor = ~chain_palette(chain_group),
        clusterOptions = markerClusterOptions(),
        popup = ~paste0(
          "<b>", clinic_name, "</b><br/>",
          "Chain: ", parent_company, "<br/>",
          street_address, ", ", city, " ", zip, "<br/>",
          "Hours: ", hours, "<br/>",
          "Phone: ", phone
        )
      )
    }
  })

  # Reactive summary: clinic counts by chain under the active filters
  output$chain_summary <- renderTable({
    filtered() %>%
      count(parent_company, name = "clinics") %>%
      arrange(desc(clinics), parent_company)
  })

  # Reactive summary: clinic counts by region under the active filters
  output$region_summary <- renderTable({
    filtered() %>%
      count(region, name = "clinics") %>%
      arrange(region)
  })
}

shinyApp(ui, server)
