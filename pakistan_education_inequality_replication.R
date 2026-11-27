# ==============================================================================
# Pakistan Educational Inequality & Gender Parity: Quantitative Replication in R
# Author:  Muhammad Ahmed (M.Phil. Sociology, University of the Punjab)
# ORCID:   https://orcid.org/0009-0007-6807-745X
# SSRN:    https://papers.ssrn.com/sol3/cf_dev/AbsByAuth.cfm?per_id=13193148
# Date:    27 November 2026
# Runtime: R >= 4.2 (100% Cloud-Ready for Google Colab R Runtime & GitHub/OSF)
# ==============================================================================
#
# PURPOSE:
#   Reproducible quantitative sociology workflow demonstrating:
#   1. Programmatic API data ingestion (World Bank WDI South Asia panel, 2000-2024)
#   2. Sub-national Pakistan educational stratification (PBS HIES 2024-25 & ASER 2021)
#   3. Publication-grade ggplot2 visualizations
#   4. Two-Way Fixed Effects (TWFE) panel regression with cluster-robust SEs (fixest)
#   5. Pre-registered Difference-in-Differences (DiD) / Event-Study estimation
#      template for ASER Pakistan / PSLM district microdata (2022 Floods shock)
#
# DATA INTEGRITY STATEMENT:
#   Zero fabricated or synthetic observations are used in any empirical estimate.
#   Macro panel data are fetched live from the official World Bank WDI API.
#   Sub-national figures are transcribed verbatim from published PBS/Economic
#   Survey 2024-25 and ASER Pakistan 2021 reports (full citations in README.md).
# ==============================================================================

# --- 0. Package Setup (Auto-installs cleanly in Google Colab R runtime) -------
required_pkgs <- c("tidyverse", "jsonlite", "fixest", "modelsummary", "scales")
new_pkgs <- required_pkgs[!(required_pkgs %in% installed.packages()[, "Package"])]
if (length(new_pkgs) > 0) {
  install.packages(new_pkgs, repos = "https://cloud.r-project.org", quiet = TRUE)
}
invisible(lapply(required_pkgs, library, character.only = TRUE))

dir.create("outputs", showWarnings = FALSE, recursive = TRUE)

# --- 1. Live World Bank WDI API Ingestion (South Asia Panel, 2000-2024) -------
fetch_wdi <- function(indicator, countries = "PAK;BGD;IND;LKA", date_range = "2000:2024") {
  url <- sprintf(
    "https://api.worldbank.org/v2/country/%s/indicator/%s?format=json&per_page=1000&date=%s",
    countries, indicator, date_range
  )
  raw <- jsonlite::fromJSON(url, flatten = TRUE)
  if (length(raw) < 2 || is.null(raw[[2]])) {
    stop("No data returned for indicator: ", indicator)
  }
  tibble::as_tibble(raw[[2]]) |>
    transmute(
      iso3c   = countryiso3code,
      country = country.value,
      year    = as.integer(date),
      value   = as.numeric(value)
    )
}

indicators <- c(
  lit_female   = "SE.ADT.LITR.FE.ZS",  # Adult female literacy rate (% ages 15+)
  lit_male     = "SE.ADT.LITR.MA.ZS",  # Adult male literacy rate (% ages 15+)
  gpi_pri_sec  = "SE.ENR.PRSC.FM.ZS",  # Primary & secondary enrollment GPI (F/M)
  edu_gdp_pct  = "SE.XPD.TOTL.GD.ZS",  # Govt expenditure on education (% of GDP)
  comp_female  = "SE.PRM.CMPT.FE.ZS",  # Primary completion rate, female (%)
  comp_male    = "SE.PRM.CMPT.MA.ZS"   # Primary completion rate, male (%)
)

message("Fetching live World Bank WDI South Asia panel (PAK, BGD, IND, LKA)...")
panel_list <- imap(indicators, ~ fetch_wdi(.x) |> rename(!!.y := value))

south_asia_panel <- reduce(panel_list, full_join, by = c("iso3c", "country", "year")) |>
  arrange(iso3c, year) |>
  mutate(
    lit_gender_gap  = lit_male - lit_female,       # Percentage-point male advantage
    comp_gender_gap = comp_male - comp_female,     # Primary completion gender gap
    is_pakistan     = if_else(iso3c == "PAK", "Pakistan", "South Asia Peers"),
    post_covid      = as.integer(year >= 2020),
    post_2022_flood = as.integer(year >= 2022)
  )

write_csv(south_asia_panel, "outputs/south_asia_wdi_education_panel.csv")
message("Saved live panel: ", nrow(south_asia_panel), " country-year rows.")

# Missingness & summary audit (best practice for transparent replication)
missing_audit <- south_asia_panel |>
  group_by(country) |>
  summarise(
    n_years        = n(),
    obs_gpi        = sum(!is.na(gpi_pri_sec)),
    obs_edu_gdp    = sum(!is.na(edu_gdp_pct)),
    obs_comp_fem   = sum(!is.na(comp_female)),
    mean_gpi       = round(mean(gpi_pri_sec, na.rm = TRUE), 3),
    mean_edu_gdp   = round(mean(edu_gdp_pct, na.rm = TRUE), 2),
    .groups = "drop"
  )
print(missing_audit)

# --- 2. Verified Sub-National Pakistan Dataset (PBS HIES 2024-25 & ASER 2021) -
# Source A: Pakistan Bureau of Statistics (PBS) HIES 2024-25 / Economic Survey 2024-25
pk_provincial_literacy <- tibble::tribble(
  ~province,      ~overall_lit, ~male_lit, ~female_lit,
  "Punjab",       68,           75,        62,
  "Sindh",        58,           68,        47,
  "KP",           58,           NA_real_,  NA_real_,
  "Balochistan",  49,           NA_real_,  NA_real_,
  "Pakistan",     63,           73,        54
) |>
  mutate(gender_gap_pp = male_lit - female_lit)

# Source B: ASER Pakistan 2021 National Rural Report (Class 5 Learning Competencies, %)
aser_2021_class5 <- tibble::tribble(
  ~region,        ~urdu_story_pct, ~arithmetic_div_pct, ~english_sent_pct,
  "ICT",          74,              NA_real_,            62,
  "AJK",          72,              72,                  86,
  "Punjab",       68,              69,                  73,
  "GB",           52,              61,                  65,
  "KP",           50,              50,                  NA_real_,
  "National",     55,              51,                  56
)

write_csv(pk_provincial_literacy, "outputs/pakistan_provincial_literacy_2024_25.csv")
write_csv(aser_2021_class5, "outputs/aser_pakistan_2021_class5.csv")

# --- 3. Publication-Grade Visualizations (ggplot2, 300 DPI) -------------------
theme_academic <- theme_minimal(base_size = 12) +
  theme(
    plot.title       = element_text(face = "bold", color = "#1B365D", size = 13),
    plot.subtitle    = element_text(color = "#475569", size = 10),
    plot.caption     = element_text(color = "#64748B", size = 8.5, hjust = 0),
    panel.grid.minor = element_blank(),
    legend.position  = "bottom",
    legend.title     = element_blank()
  )

# Figure 1: South Asia Gender Parity Index (GPI) Trajectory (2000-2024)
p1 <- south_asia_panel |>
  filter(!is.na(gpi_pri_sec)) |>
  ggplot(aes(x = year, y = gpi_pri_sec, color = country, linewidth = (iso3c == "PAK"))) +
  geom_hline(yintercept = 1.0, linetype = "dashed", color = "#64748B", linewidth = 0.6) +
  geom_vline(xintercept = 2020, linetype = "dotted", color = "#94A3B8", linewidth = 0.7) +
  geom_line() +
  geom_point(size = 1.8) +
  scale_linewidth_manual(values = c("TRUE" = 1.3, "FALSE" = 0.7), guide = "none") +
  scale_color_manual(values = c(
    "Pakistan" = "#B91C1C", "Bangladesh" = "#0F766E",
    "India" = "#1D4ED8", "Sri Lanka" = "#64748B"
  )) +
  labs(
    title    = "Gender Parity in Primary & Secondary Enrollment Across South Asia (2000-2024)",
    subtitle = "Dashed line = exact gender parity (GPI = 1.00); dotted vertical line = COVID-19 onset (2020)",
    x        = "Year",
    y        = "Gender Parity Index (Female / Male)",
    caption  = "Source: World Bank World Development Indicators (SE.ENR.PRSC.FM.ZS), fetched programmatically."
  ) +
  theme_academic

ggsave("outputs/fig1_south_asia_gpi_trends.png", p1, width = 9, height = 5.5, dpi = 300)

# Figure 2: ASER Pakistan 2021 Class 5 Foundational Learning Stratification
p2 <- aser_2021_class5 |>
  pivot_longer(cols = ends_with("_pct"), names_to = "domain", values_to = "pct") |>
  filter(!is.na(pct)) |>
  mutate(
    domain = recode(domain,
      urdu_story_pct     = "Local Language (Story)",
      arithmetic_div_pct = "Arithmetic (2-Digit Division)",
      english_sent_pct   = "English (Sentences)"
    ),
    region = fct_reorder(region, pct, .fun = mean, .desc = TRUE)
  ) |>
  ggplot(aes(x = region, y = pct, fill = domain)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.68) +
  geom_text(aes(label = paste0(pct, "%")),
            position = position_dodge(width = 0.75), vjust = -0.4, size = 3.1) +
  scale_fill_manual(values = c("#1B365D", "#2C5E8A", "#0F766E")) +
  scale_y_continuous(limits = c(0, 100), labels = scales::percent_format(scale = 1)) +
  labs(
    title    = "Regional Stratification in Class 5 Foundational Learning (ASER Pakistan 2021)",
    subtitle = "Share of Class 5 students demonstrating Grade 2 benchmark competencies",
    x        = "Province / Region",
    y        = "Proficiency Rate (%)",
    caption  = "Source: ASER Pakistan 2021 National Rural Survey Report."
  ) +
  theme_academic

ggsave("outputs/fig2_aser2021_regional_learning.png", p2, width = 9, height = 5.5, dpi = 300)

# --- 4. Two-Way Fixed Effects (TWFE) Panel Regressions (fixest) ---------------
reg_df <- south_asia_panel |>
  filter(!is.na(gpi_pri_sec), !is.na(edu_gdp_pct))

m1_ols  <- feols(gpi_pri_sec ~ edu_gdp_pct, data = reg_df, vcov = ~iso3c)
m2_fe   <- feols(gpi_pri_sec ~ edu_gdp_pct | iso3c + year, data = reg_df, vcov = ~iso3c)

reg_comp <- south_asia_panel |>
  filter(!is.na(comp_female), !is.na(edu_gdp_pct))

m3_comp <- feols(comp_female ~ edu_gdp_pct | iso3c + year, data = reg_comp, vcov = ~iso3c)

modelsummary::modelsummary(
  list(
    "Pooled OLS (GPI)"     = m1_ols,
    "TWFE (GPI)"           = m2_fe,
    "TWFE (Fem. Complete)" = m3_comp
  ),
  stars   = c("*" = .1, "**" = .05, "***" = .01),
  gof_map = c("nobs", "r.squared", "within.r.squared"),
  output  = "outputs/table1_twfe_south_asia_education.md"
)
message("Exported regression table to outputs/table1_twfe_south_asia_education.md")

# --- 5. Reusable Difference-in-Differences (DiD) Template for Microdata -------
# NOTE: Ready to execute once district-level ASER Pakistan (2019, 2021, 2023)
#       or PBS PSLM microdata + PDNA 2022 flood-exposure shapefile/CSV are loaded.
#       No synthetic microdata are generated here to preserve 100% data fidelity.
run_flood_did_template <- function(microdata_csv_path) {
  df <- readr::read_csv(microdata_csv_path, show_col_types = FALSE)
  # Expected columns:
  #   district_id, wave_year (2019, 2021, 2023), child_literacy_score,
  #   flood_exposed (0/1 or continuous PDNA school-damage share),
  #   female (0/1), mother_primary_edu (0/1), wealth_quintile (1-5), urban (0/1)

  # Baseline Two-Way Fixed Effects DiD (district + wave fixed effects, clustered at district)
  did_base <- fixest::feols(
    child_literacy_score ~ i(wave_year, flood_exposed, ref = 2021) +
      female + mother_primary_edu + factor(wealth_quintile) + urban |
      district_id + wave_year,
    data = df,
    vcov = ~district_id
  )

  # Triple-Difference (DDD) Heterogeneity by Gender & Maternal Education
  did_hetero <- fixest::feols(
    child_literacy_score ~ i(wave_year, flood_exposed, ref = 2021) * female +
      i(wave_year, flood_exposed, ref = 2021) * mother_primary_edu +
      factor(wealth_quintile) + urban |
      district_id + wave_year,
    data = df,
    vcov = ~district_id
  )

  list(baseline_did = did_base, heterogeneity_ddd = did_hetero)
}

# --- 6. Reproducibility Manifest ----------------------------------------------
writeLines(capture.output(sessionInfo()), "outputs/session_info_R.txt")
message("Replication pipeline finished cleanly. Outputs saved in ./outputs/")
