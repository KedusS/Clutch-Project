# Shot Success When It Matters Most — Interactive Clutchness Toolkit (WNBA)

**Team:** Kedus Sineshaw, Ken Zheng  
**Course:** Final Design Project — Sports, Tech & Learning

This repo contains:
- **Shiny front end** (`app.R`) to let a user choose what “clutch” means (time window, margin cutoff, seasons, FG-only vs all shots, min attempts, Q4 vs endgame rules, etc.).
- **Reusable analysis script** (`02_clutch_analysis.R`) that can be sourced standalone.
- **One-time setup** (`01_setup.R`) to install packages & set CRAN.
- **README** (this file).

## Quick Start (Interactive)
1. Install R (4.3+ recommended) and RTools (Windows) if needed.
2. Open R (or VS Code / RStudio) in this folder.
3. Run:
   ```r
   source("01_setup.R")  # one-time
   shiny::runApp("app.R")
   ```
4. Use the controls in the left panel to define “clutch” and hit **Run**. Download the CSVs from the app.

## Quick Start (Script Only)
Edit params at the top of `02_clutch_analysis.R`, then:
```r
source("02_clutch_analysis.R")
```
Outputs will appear in the project root.

## Definitions (default in app)
- **Late_Tight (Q4+OT):** last 3:00 of Q4 and last 3:00 of any OT period **while margin ≤ 5**.
- **Normal:** everything else in 2nd half/OT.
- **Metric:** Δpp = 100 × (pct_Late_Tight − pct_Normal).
- **Labels:** Clutch (Δ≥+5), Anti-clutch (Δ≤−5), Steady otherwise.
- **No smoothing** by default.

## Notes
- Data from **wehoop** (SportsDataverse, ESPN source). Names join uses ESPN `athlete_id` from player box scores.
- Small-N volatility is real; consider setting a **Min Late Tight attempts** (e.g., 8–10).
- Toggle **Field Goals Only** to exclude free throws.
- Try **Endgame rule** instead of **Q4+OT** to define clutch as last N seconds **before final buzzer**.

## Files
- `01_setup.R` — install packages, set CRAN mirror if needed.
- `02_clutch_analysis.R` — parameterized analysis function `run_clutch(...)` and example call.
- `app.R` — Shiny UI/server; interactive analysis and downloads.
- `data/` — placeholder for any derived exports you want to keep.

## Acknowledgments
- SportsDataverse for R — **wehoop**.
