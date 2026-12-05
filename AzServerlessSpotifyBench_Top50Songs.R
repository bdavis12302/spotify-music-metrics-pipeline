library(DBI)
library(dplyr)
library(ggplot2)
library(lubridate)

con <- dbConnect(
  odbc::odbc(),
  Driver   = "ODBC Driver 17 for SQL Server",  # change to 18 if that's what you have
  Server   = Sys.getenv("AZURE_SQL_SERVER"),
  Database = Sys.getenv("AZURE_SQL_DATABASE"),
  UID      = Sys.getenv("AZURE_SQL_USERNAME"),
  PWD      = Sys.getenv("AZURE_SQL_PASSWORD"),
  Encrypt  = "yes",
  timeout  = 60
)

dbGetQuery(con, "SELECT COUNT(*) AS plays FROM listening_history")

listening_history <- dbGetQuery(con, "SELECT * FROM listening_history")
dbDisconnect(con)
saveRDS(listening_history, "listening_history.rds")

glimpse(listening_history)
range(listening_history$played_at)

listening_history <- listening_history |>
  mutate(local_time = with_tz(played_at_utc, "America/Denver"),
         hour = hour(local_time))

ggplot(listening_history, aes(x = hour)) +
  geom_bar(fill = "#1DB954") +
  scale_x_continuous(breaks = 0:23) +
  labs(title = "When do I listen?", x = "Hour of day", y = "Plays")

top_artists <- listening_history |>
  mutate(duration_min = as.numeric(duration_min)) |>
  group_by(artist) |>
  summarise(minutes = sum(duration_min, na.rm = TRUE)) |>
  slice_max(minutes, n = 10)
print(top_artists)

# ggplot(top_artists, aes(x = n, y = reorder(artist, n))) +
#   geom_col(fill = "#1DB954") +
#   geom_text(aes(label = n), hjust = -0.2, size = 3.5) +
#   scale_x_continuous(expand = expansion(mult = c(0, 0.1))) +
#   labs(title = "My top 10 artists", x = "Plays", y = NULL) +
#   theme_minimal()

ggplot(top_artists, aes(x = minutes, y = reorder(artist, minutes))) +
  geom_col(fill = "#1DB954") +
  geom_text(aes(label = minutes), hjust = -0.2, size = 3.5) +
  scale_x_continuous(expand = expansion(mult = c(0, 0.1))) +
  labs(title = "My top 10 artists", x = "Minutes Listened", y = NULL) +
  theme_minimal()

heat <- listening_history |>
  mutate(local_time = with_tz(played_at_utc, "America/Denver"),
         day  = wday(local_time, label = TRUE),
         hour = hour(local_time)) |>
  count(day, hour)
glimpse(heat)

ggplot(heat, aes(x = hour, y = day, fill = n)) +
  geom_tile(color = "white") +
  scale_fill_gradient(low = "#e8f8ee", high = "#0b5d2a") +
  scale_x_continuous(breaks = seq(0, 23, 3)) +
  labs(title = "When do I listen?", x = "Hour of day (Mountain time)",
       y = NULL, fill = "Plays") +
  theme_minimal() +
  theme(panel.grid = element_blank())


weekly <- listening_history |>
  mutate(local_time = with_tz(played_at_utc, "America/Denver"),
         week = as.Date(floor_date(local_time, "week"))) |>
  group_by(week) |>
  summarise(minutes = sum(as.numeric(duration_min), na.rm = TRUE))
glimpse(weekly)

ggplot(weekly, aes(x = week, y = minutes)) +
  geom_line(color = "green", na.rm = TRUE)

ggplot(weekly, aes(x = week, y = minutes)) +
  geom_line(color = "#1DB954", linewidth = 1) +
  geom_point(color = "#1DB954", size = 2) +
  scale_x_date(date_breaks = "1 month", date_labels = "%b") +
  scale_y_continuous(labels = scales::comma, limits = c(0, NA)) +
  labs(title = "Minutes listened per week", x = NULL, y = "Minutes") +
  theme_minimal()




