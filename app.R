# app.R — Shiny front end (FULL LIST, NO CHART, Baseline = ALL non-clutch)
suppressPackageStartupMessages({
  library(shiny)
  library(dplyr)
  library(DT)
  source("02_clutch_analysis.R", local = TRUE)
})

ui <- fluidPage(
  titlePanel("Shot Success When It Matters Most — Interactive Clutchness (WNBA)"),
  sidebarLayout(
    sidebarPanel(
      sliderInput("season_min", "Start Season", min = 2017, max = 2025, value = 2020, step = 1, sep = ""),
      sliderInput("season_max", "End Season",   min = 2017, max = 2025, value = 2024, step = 1, sep = ""),
      radioButtons("window_mode", "Clutch Window Mode",
                   choices = c("Q4 + OT last 3:00" = "Q4+OT",
                               "Endgame last N seconds" = "Endgame"),
                   selected = "Q4+OT"),
      numericInput("time_cut", "Time cutoff (seconds)", value = 180, min = 30, max = 600, step = 30),
      numericInput("margin_cut", "Margin cutoff (≤ points)", value = 5, min = 1, max = 20, step = 1),
      checkboxInput("fg_only", "Field Goals Only (exclude FTs)", value = FALSE),
      numericInput("min_attempts", "Minimum Late_Tight attempts", value = 0, min = 0, max = 50, step = 1),
      numericInput("label_cut_pp", "Label threshold (± percentage points)", value = 5, min = 1, max = 30, step = 1),
      radioButtons("sort_mode", "Sort by",
                   choices = c("Δpp (desc)" = "delta_desc",
                               "Late_Tight attempts (desc)" = "late_n_desc",
                               "Player (A→Z)" = "name_asc"),
                   selected = "delta_desc"),
      actionButton("run_btn", "Run Analysis", class = "btn-primary")
    ),
    mainPanel(
      wellPanel(
        tags$h4("Baseline vs. Clutch"),
        tags$p(HTML("This app uses a single <b>Baseline</b>: <i>all non-Late_Tight shots</i> (first half + non-late parts of 2nd half/OT).")),
        tags$p(HTML("<b>Δpp</b> = <code>100 × (pct_Late_Tight − pct_Baseline)</code>. The default ±5 pp cutoff is a simple rule-of-thumb; adjust it (and min attempts) in the sidebar."))
      ),
      h4("All Players"),
      DTOutput("tbl_all"),
      br(),
      h4("Download Results"),
      downloadButton("dl_labels", "Download Labels (CSV)"),
      downloadButton("dl_bytype", "Download By Shot Type (CSV)")
    )
  )
)

server <- function(input, output, session) {
  params <- eventReactive(input$run_btn, ignoreInit = TRUE, {
    list(
      seasons = seq(input$season_min, input$season_max),
      margin_cut = input$margin_cut,
      time_cut_s = input$time_cut,
      min_attempts = input$min_attempts,
      fg_only = input$fg_only,
      window_mode = input$window_mode,
      label_cut_pp = input$label_cut_pp,
      sort_mode = input$sort_mode
    )
  }, ignoreNULL = FALSE)

  results <- reactive({
    p <- params()
    withProgress(message = "Running analysis...", value = 0.1, {
      res <- run_clutch(
        seasons = p$seasons,
        margin_cut = p$margin_cut,
        time_cut_s = p$time_cut_s,
        min_attempts = p$min_attempts,
        fg_only = p$fg_only,
        window_mode = p$window_mode,
        label_cut_pp = p$label_cut_pp
      )
      incProgress(0.8)
      res
    })
  })

  full_fmt <- reactive({
    p <- params()
    res <- results()$labeled_with_names
    validate(need(!is.null(res), "No results yet"))
    df <- res %>%
      mutate(across(starts_with("pct_"), ~round(.x*100, 1)),
             delta_pp = round(delta_pp, 1),
             player = coalesce(player_name, as.character(athlete_id_1))) %>%
      transmute(player,
                attempts_Baseline, pct_Baseline,
                attempts_Late_Tight, pct_Late_Tight,
                delta_pp, label)
    if (p$sort_mode == "delta_desc") {
      df <- df %>% arrange(desc(delta_pp))
    } else if (p$sort_mode == "late_n_desc") {
      df <- df %>% arrange(desc(attempts_Late_Tight))
    } else {
      df <- df %>% arrange(player)
    }
    df
  })

  output$tbl_all <- renderDT({
    df <- full_fmt()
    datatable(
      df,
      options = list(
        pageLength = 50,
        lengthMenu = c(25, 50, 100, 200, 500),
        scrollX = TRUE,
        dom = 'Bfrtip'
      )
    )
  })

  output$dl_labels <- downloadHandler(
    filename = function() sprintf("player_clutch_labels_with_names.csv"),
    content = function(file) {
      res <- results()$labeled_with_names
      readr::write_csv(res, file)
    }
  )

  output$dl_bytype <- downloadHandler(
    filename = function() sprintf("player_clutch_by_type_with_names.csv"),
    content = function(file) {
      res <- results()$by_type_with_names
      readr::write_csv(res, file)
    }
  )
}

shinyApp(ui, server)
