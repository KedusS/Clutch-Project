# 01_setup.R — one-time setup
options(repos = c(CRAN = "https://cloud.r-project.org"))
install.packages(c(
  "wehoop","dplyr","tidyr","readr","ggplot2","DT","shiny"
))
message("Setup complete. You can now run the app with: shiny::runApp('app.R')")
