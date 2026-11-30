# Pre-policy county background (2022)
# Original spreadsheets are retained unchanged under descriptive filenames.
library(tidyverse)
library(readxl)

county_names <- c("新北市", "臺北市", "桃園市", "臺中市", "臺南市", "高雄市",
                  "宜蘭縣", "新竹縣", "苗栗縣", "彰化縣", "南投縣", "雲林縣",
                  "嘉義縣", "屏東縣", "臺東縣", "花蓮縣", "澎湖縣", "基隆市",
                  "新竹市", "嘉義市", "金門縣", "連江縣")
read_raw <- function(path, sheet) {
  read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
             .name_repair = "minimal")
}
normalize_county <- function(x) str_remove_all(x, "[[:space:]　]")

# ---- 1. Extract December 2022 population by age and sex ----
p <- read_raw("data/raw/county_background/population_by_age_sex_2022.xls", "12")
age_cols <- which(str_detect(coalesce(as.character(p[4, ]), ""), "^[0-9]+$"))
stopifnot(identical(as.integer(as.character(p[4, age_cols])), 0:99),
          as.character(p[3, ncol(p)]) == "100+")
age_cols <- c(age_cols, ncol(p))
population_age <- map_dfr(seq(5, 77, by = 3), function(i) {
  county <- normalize_county(p[[1]][i + 1])
  if (!county %in% county_names) return(NULL)
  map_dfr(0:2, function(j) {
    tibble(county = county, date = as.Date("2022-12-31"),
           sex = c("all", "male", "female")[j + 1],
           age = c(as.character(0:99), "100+"),
           population = as.integer(as.character(p[i + j, age_cols])))
  })
})
stopifnot(nrow(population_age) == 22 * 3 * 101, !anyNA(population_age))
population_totals <- population_age |>
  filter(sex == "all") |>
  group_by(county) |>
  summarise(pop_2022_end = sum(population), .groups = "drop")
write_csv(population_age, "data/reference/county_background/population_by_age_sex_2022_end.csv")

# ---- 2. Extract county land area and population density for 2022 ----
d <- read_raw("data/raw/county_background/land_area_population_density_annual.xls", "111")
# Rows 5-28 contain the county summary; later rows repeat county names
# as township-section headings.
d <- d[1:28, ]
density <- tibble(county = normalize_county(d[[1]]),
                  pop_2022_end = suppressWarnings(as.numeric(d[[2]])),
                  area_km2 = suppressWarnings(as.numeric(d[[3]])),
                  density_pre = suppressWarnings(as.numeric(d[[4]]))) |>
  filter(county %in% county_names)
stopifnot(nrow(density) == 22, !anyNA(density),
          all(abs(density$density_pre - density$pop_2022_end / density$area_km2) < 1e-6),
          all(inner_join(density, population_totals, by = "county")$pop_2022_end.x ==
              inner_join(density, population_totals, by = "county")$pop_2022_end.y))
write_csv(density, "data/reference/county_background/land_area_population_density_2022_end.csv")

# ---- 3. Extract registered vehicle stocks from December 2022 ----
v <- read_raw("data/raw/county_background/registered_motor_vehicles_2022_end.xlsx", "Sheet1")
stopifnot(identical(as.character(v[4, 3:12]), as.character(v[4, 14:23])),
          identical(as.character(v[4, 3:12]), as.character(v[4, 25:34])),
          identical(as.character(v[5, 2:34]), as.character(v[6, 2:34])))
vehicles <- tibble(county = as.character(v[4, 3:12]),
                   total_motor_vehicles = as.numeric(as.character(v[6, 3:12])),
                   passenger_cars = as.numeric(as.character(v[6, 14:23])),
                   motorcycles = as.numeric(as.character(v[6, 25:34])))
stopifnot(nrow(vehicles) == 10, !anyNA(vehicles), !anyDuplicated(vehicles$county))
write_csv(vehicles, "data/reference/county_background/registered_motor_vehicles_2022_end.csv")
