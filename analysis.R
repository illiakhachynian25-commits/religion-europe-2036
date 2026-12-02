# ==============================================================================
# Religion in Europe, 2036 — Spain (EVS Trend File 1981-2017, ZA7503)
# ==============================================================================

# Install packages if needed:
# install.packages(c("haven", "dplyr", "tidyr", "ggplot2", "readr"))

library(haven)
library(dplyr)
library(tidyr)
library(ggplot2)
library(readr)

dir.create("results", showWarnings = FALSE)

# 1. LOAD DATA -----------------------------------------------------------------
# Adjust filename if you downloaded .dta (use read_dta) or a different version
# raw <- readRDS("Trends_VS_1981_2022_Rds_v4_1.rds")
raw <- Trends_VS_1981_2022_Rds_v4_1

# Filter to Spain (ISO 3166-1 numeric code S003 == 724)
# Replace negative GESIS missing codes (< 0) with NA
clean_neg <- function(x) {
  x <- as.numeric(x)
  ifelse(x < 0, NA_real_, x)
}

spain <- raw %>%
  filter(as.numeric(S003) == 724) %>%
  transmute(
    wave_year = as.numeric(S020),
    weight    = ifelse(is.na(as.numeric(S017)) | as.numeric(S017) <= 0, 1, as.numeric(S017)),
    birth_yr  = clean_neg(X002),
    # Believing: F063 (Importance of God, 1-10 scale: 6-10 = High/Yes, 1-5 = Low/No)
    believe   = ifelse(clean_neg(F063) >= 6 & clean_neg(F063) <= 10, 1,
                       ifelse(clean_neg(F063) >= 1 & clean_neg(F063) <= 5, 0, NA_real_)),
    # Belonging: F025 (Religious denomination: >0 = Belongs, 0 = Do not belong)
    belong    = ifelse(clean_neg(F025) > 0, 1,
                       ifelse(clean_neg(F025) == 0, 0, NA_real_)),
    # Practising: F028 (Attend services: 1-3 = at least once a month, 4-8 = less often/never)
    practise  = ifelse(clean_neg(F028) %in% c(1, 2, 3), 1,
                       ifelse(clean_neg(F028) %in% c(4, 5, 6, 7, 8), 0, NA_real_))
  ) %>%
  filter(!is.na(birth_yr), birth_yr >= 1910, birth_yr <= 2005) %>%
  mutate(
    cohort = floor(birth_yr / 10) * 10
  )

# Helper for weighted mean (%)
w_pct <- function(x, w) {
  ok <- !is.na(x) & !is.na(w)
  if (sum(ok) < 20) return(NA_real_) # drop tiny cohort cells
  100 * sum(x[ok] * w[ok]) / sum(w[ok])
}

# 2. CALCULATE BY WAVE AND BY COHORT -------------------------------------------
by_wave <- spain %>%
  group_by(wave_year) %>%
  summarise(
    n        = n(),
    believe  = w_pct(believe, weight),
    belong   = w_pct(belong, weight),
    practise = w_pct(practise, weight),
    .groups  = "drop"
  )

by_cohort_wave <- spain %>%
  group_by(wave_year, cohort) %>%
  summarise(
    n        = n(),
    pop_w    = sum(weight),
    believe  = w_pct(believe, weight),
    belong   = w_pct(belong, weight),
    practise = w_pct(practise, weight),
    .groups  = "drop"
  )

write_csv(by_wave, "results/spain_by_wave.csv")
write_csv(by_cohort_wave, "results/spain_by_cohort_wave.csv")

print(by_wave)

# 3. FORECASTING ENGINE (COHORT-REPLACEMENT + PERIOD RANGE) --------------------
# Projects from a given training subset to a target_year
forecast_religion <- function(df_train, target_year) {
  latest_yr <- max(df_train$wave_year)
  horizon   <- target_year - latest_yr
  
  # Latest observed rates per cohort
  latest_cohorts <- df_train %>%
    filter(wave_year == latest_yr) %>%
    select(cohort, pop_w, believe, belong, practise) %>%
    filter(!is.na(believe), !is.na(belong), !is.na(practise))
  
  # Average within-cohort annual drift (period effect) across waves
  drift <- df_train %>%
    arrange(cohort, wave_year) %>%
    group_by(cohort) %>%
    filter(n() >= 2) %>%
    summarise(
      d_believe  = (last(believe)  - first(believe))  / (last(wave_year) - first(wave_year)),
      d_belong   = (last(belong)   - first(belong))   / (last(wave_year) - first(wave_year)),
      d_practise = (last(practise) - first(practise)) / (last(wave_year) - first(wave_year)),
      .groups = "drop"
    ) %>%
    summarise(
      believe  = mean(d_believe,  na.rm = TRUE),
      belong   = mean(d_belong,   na.rm = TRUE),
      practise = mean(d_practise, na.rm = TRUE)
    )
  
  # Average inter-cohort step (change per 10-year younger cohort in latest wave)
  latest_sorted <- latest_cohorts %>% arrange(cohort)
  step_10yr <- tibble(
    believe  = mean(diff(latest_sorted$believe),  na.rm = TRUE),
    belong   = mean(diff(latest_sorted$belong),   na.rm = TRUE),
    practise = mean(diff(latest_sorted$practise), na.rm = TRUE)
  )
  
  # Build target adult population cohorts (aged ~18 to ~85 in target_year)
  min_c <- floor((target_year - 85) / 10) * 10
  max_c <- floor((target_year - 18) / 10) * 10
  target_cohorts <- seq(min_c, max_c, by = 10)
  
  youngest_obs <- max(latest_cohorts$cohort)
  youngest_row <- latest_cohorts %>% filter(cohort == youngest_obs)
  
  # Simple demographic age-structure weights (roughly flat across working-age, tapering at 75+)
  proj <- tibble(cohort = target_cohorts) %>%
    left_join(latest_cohorts, by = "cohort") %>%
    mutate(
      age_mid = target_year - (cohort + 5),
      demo_w  = case_when(
        age_mid < 25 ~ 0.8,
        age_mid <= 65 ~ 1.0,
        age_mid <= 75 ~ 0.8,
        TRUE ~ 0.45
      ),
      decades_newer = pmax(0, (cohort - youngest_obs) / 10)
    )
  
  clamp <- function(x) pmin(100, pmax(0, x))
  
  # Three scenarios:
  # Upper: Pure cohort replacement (existing cohorts stable, new cohorts = youngest observed)
  # Central: Cohort replacement + inter-cohort drop for new cohorts + half period drift
  # Lower: Cohort replacement + inter-cohort drop + full period drift across all cohorts
  calc_dim <- function(col_name) {
    obs_val  <- proj[[col_name]]
    y_val    <- youngest_row[[col_name]]
    c_step   <- step_10yr[[col_name]]
    p_drift  <- drift[[col_name]]
    
    upper_c   <- ifelse(!is.na(obs_val), obs_val, y_val)
    central_c <- ifelse(!is.na(obs_val),
                        obs_val + 0.5 * p_drift * horizon,
                        y_val + c_step * proj$decades_newer)
    lower_c   <- ifelse(!is.na(obs_val),
                        obs_val + p_drift * horizon,
                        y_val + c_step * proj$decades_newer + p_drift * horizon)
    
    tibble(
      dimension = col_name,
      lower     = sum(clamp(lower_c)   * proj$demo_w) / sum(proj$demo_w),
      central   = sum(clamp(central_c) * proj$demo_w) / sum(proj$demo_w),
      upper     = sum(clamp(upper_c)   * proj$demo_w) / sum(proj$demo_w)
    )
  }
  
  bind_rows(calc_dim("believe"), calc_dim("belong"), calc_dim("practise"))
}

# 4. SELF-TEST (BACK-CAST 2017 USING 1981-2008) --------------------------------
latest_wave <- max(by_wave$wave_year)
train_backcast <- by_cohort_wave %>% filter(wave_year < latest_wave)

backcast_pred <- forecast_religion(train_backcast, latest_wave)

actual_latest <- by_wave %>%
  filter(wave_year == latest_wave) %>%
  pivot_longer(c(believe, belong, practise), names_to = "dimension", values_to = "actual") %>%
  select(dimension, actual)

backcast_eval <- backcast_pred %>%
  left_join(actual_latest, by = "dimension") %>%
  mutate(
    error_pp = central - actual,
    in_range = actual >= lower & actual <= upper
  )

write_csv(backcast_eval, "results/backcast_2017_evaluation.csv")
print(backcast_eval)

# 5. FORECAST TO 2036 (USING ALL WAVES) ----------------------------------------
forecast_2036 <- forecast_religion(by_cohort_wave, 2036)
write_csv(forecast_2036, "results/forecast_2036.csv")
print(forecast_2036)

# 6. CHARTS --------------------------------------------------------------------
# Chart 1: Historical Trends + 2036 Forecast Range
hist_long <- by_wave %>%
  pivot_longer(c(believe, belong, practise), names_to = "dimension", values_to = "pct")

p1 <- ggplot() +
  geom_line(data = hist_long, aes(x = wave_year, y = pct, color = dimension), linewidth = 1.1) +
  geom_point(data = hist_long, aes(x = wave_year, y = pct, color = dimension), size = 2.5) +
  geom_errorbar(data = forecast_2036,
                aes(x = 2036, ymin = lower, ymax = upper, color = dimension),
                width = 1.5, linewidth = 1) +
  geom_point(data = forecast_2036,
             aes(x = 2036, y = central, color = dimension), size = 3, shape = 18) +
  scale_y_continuous(limits = c(0, 100), labels = function(x) paste0(x, "%")) +
  labs(
    title = "Religion in Spain (1990–2011) and 2036 Forecast Range",
    subtitle = "Believing (God), Belonging (Denomination), and Practising (Monthly+ Attendance)",
    x = "Year", y = "Share of Adult Population (%)", color = "Dimension",
    caption = "Source: WVS Trend File 1981–2022 (v4.1). 2036 bars show Lower–Central–Upper scenarios."
  ) +
  theme_minimal(base_size = 12)

ggsave("results/spain_trend_and_forecast_2036.png", p1, width = 8.5, height = 5, dpi = 300)

# Chart 2: Cohort Profiles in Latest Wave
cohort_long <- by_cohort_wave %>%
  filter(wave_year == latest_wave, !is.na(believe)) %>%
  pivot_longer(c(believe, belong, practise), names_to = "dimension", values_to = "pct")

p2 <- ggplot(cohort_long, aes(x = factor(cohort), y = pct, color = dimension, group = dimension)) +
  geom_line(linewidth = 1.1) +
  geom_point(size = 2.5) +
  scale_y_continuous(limits = c(0, 100), labels = function(x) paste0(x, "%")) +
  labs(
    title = paste0("Generational Divide in Spain (", latest_wave, ")"),
    x = "Birth Cohort (Decade)", y = "Share (%)", color = "Dimension",
    caption = "Source: WVS Trend File 1981–2022 (v4.1)"
  ) +
  theme_minimal(base_size = 12)

ggsave("results/spain_cohorts_latest.png", p2, width = 8, height = 4.8, dpi = 300)