# 02_clutch_analysis.R — parameterized pipeline (Baseline = ALL non-clutch shots)
suppressPackageStartupMessages({
  library(wehoop)
  library(dplyr)
  library(tidyr)
  library(readr)
})

# Define a runner that returns a list of data frames
run_clutch <- function(
  seasons      = 2020:2024,
  margin_cut   = 5,
  time_cut_s   = 180,
  min_attempts = 0,
  fg_only      = FALSE,
  window_mode  = c("Q4+OT", "Endgame"),  # "Q4+OT" = last 3:00 of Q4 and any OT; "Endgame" = last 3:00 before final buzzer
  label_cut_pp = 5
) {
  window_mode <- match.arg(window_mode)

  # 1) Load PBP
  pbp <- wehoop::load_wnba_pbp(seasons = seasons)

  # 2) Buckets
  shots <- pbp %>%
    filter(shooting_play) %>%
    mutate(
      margin = abs(home_score - away_score)
    )

  if (fg_only) {
    shots <- shots %>% filter(score_value %in% c(2,3))
  }

  if (window_mode == "Q4+OT") {
    shots <- shots %>%
      mutate(
        qtr_late_tight =
          ((period == 4) & end_quarter_seconds_remaining <= time_cut_s & margin <= margin_cut) |
          ((period > 4)  & end_quarter_seconds_remaining <= time_cut_s & margin <= margin_cut),
        is_late_tight = qtr_late_tight,
        made = score_value > 0
      )
  } else { # Endgame
    shots <- shots %>%
      mutate(
        endgame_late_tight = (end_game_seconds_remaining <= time_cut_s & margin <= margin_cut),
        is_late_tight = endgame_late_tight,
        made = score_value > 0
      )
  }

  # 3) Summarize per player using a single Baseline = ALL non-Late_Tight shots
  player_metrics <- shots %>%
    group_by(athlete_id_1) %>%
    summarise(
      attempts_Late_Tight   = sum(is_late_tight, na.rm = TRUE),
      makes_Late_Tight      = sum(made & is_late_tight, na.rm = TRUE),
      attempts_Baseline     = sum(!is_late_tight, na.rm = TRUE),
      makes_Baseline        = sum(made & !is_late_tight, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(
      pct_Late_Tight = if_else(attempts_Late_Tight > 0, makes_Late_Tight / attempts_Late_Tight, 0),
      pct_Baseline   = if_else(attempts_Baseline   > 0, makes_Baseline   / attempts_Baseline,   0)
    )

  labeled <- player_metrics %>%
    mutate(
      delta_pp = 100 * (pct_Late_Tight - pct_Baseline),
      label = case_when(
        attempts_Late_Tight >= min_attempts & delta_pp >=  label_cut_pp ~ "Clutch",
        attempts_Late_Tight >= min_attempts & delta_pp <= -label_cut_pp ~ "Anti-clutch",
        attempts_Late_Tight >= min_attempts                              ~ "Steady",
        TRUE                                                             ~ "Low sample"
      )
    ) %>%
    arrange(desc(delta_pp))

  # 4) Shot-type detail using the same Baseline
  by_type <- shots %>%
    mutate(
      shot_type = case_when(
        score_value == 3 ~ "3PT",
        score_value == 2 ~ "2PT",
        score_value == 1 ~ "FT",
        TRUE ~ "Other"
      )
    ) %>%
    filter(shot_type %in% c("2PT","3PT","FT")) %>%
    group_by(athlete_id_1, shot_type) %>%
    summarise(
      attempts_Late_Tight = sum(is_late_tight, na.rm = TRUE),
      makes_Late_Tight    = sum(made & is_late_tight, na.rm = TRUE),
      attempts_Baseline   = sum(!is_late_tight, na.rm = TRUE),
      makes_Baseline      = sum(made & !is_late_tight, na.rm = TRUE),
      .groups = "drop"
    ) %>%
    mutate(
      pct_Late_Tight = if_else(attempts_Late_Tight > 0, makes_Late_Tight / attempts_Late_Tight, 0),
      pct_Baseline   = if_else(attempts_Baseline   > 0, makes_Baseline   / attempts_Baseline,   0)
    )

  # 5) Names from ESPN box (IDs match)
  boxes <- wehoop::load_wnba_player_box(seasons = seasons)
  players_lu <- boxes %>%
    filter(!is.na(athlete_id), !is.na(athlete_display_name)) %>%
    arrange(athlete_id, desc(season), desc(game_date)) %>%
    group_by(athlete_id) %>%
    summarise(player_name = first(athlete_display_name), .groups = "drop") %>%
    transmute(athlete_id_1 = as.integer(athlete_id), player_name)

  labeled_with_names <- labeled %>%
    left_join(players_lu, by = "athlete_id_1") %>%
    relocate(player_name, .after = athlete_id_1)

  by_type_with_names <- by_type %>%
    left_join(players_lu, by = "athlete_id_1") %>%
    relocate(player_name, .after = athlete_id_1)

  list(
    labeled = labeled,
    labeled_with_names = labeled_with_names,
    by_type = by_type,
    by_type_with_names = by_type_with_names
  )
}
