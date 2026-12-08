library(readr)
library(dplyr)

fetch_range <- function(queryname, market_run_id, s, e, extra, tries) {
  url <- paste0(
    "https://oasis.caiso.com/oasisapi/SingleZip?queryname=", queryname,
    "&market_run_id=", market_run_id, "&resultformat=6&version=1",
    "&startdatetime=", format(s, "%Y%m%d"), "T08:00-0000",
    "&enddatetime=", format(e, "%Y%m%d"), "T08:00-0000", extra
  )
  for (k in 1:tries) {
    message("Pulling ", market_run_id, " ", s, " to ", e, if (k > 1) paste0(" (try ", k, ")") else "")
    tmp <- tempfile(fileext = ".zip")
    ok <- tryCatch({
      download.file(url, tmp, mode = "wb", quiet = TRUE)
      TRUE
    }, error = function(err) {
      message("  Failed: ", conditionMessage(err))
      FALSE
    })
    if (ok) {
      files <- unzip(tmp, list = TRUE)$Name
      csv <- files[grepl("\\.csv$", files)]
      if (length(csv) > 0) {
        d <- read_csv(unz(tmp, csv[1]), show_col_types = FALSE)
        message("  OK")
        Sys.sleep(5)
        return(d)
      }
      txt <- paste(readLines(unz(tmp, files[1]), warn = FALSE), collapse = "")
      err <- regmatches(txt, regexpr("ERR_DESC>[^<]*", txt))
      message("  No data: ", if (length(err) > 0) sub("ERR_DESC>", "", err) else files[1])
    }
    Sys.sleep(5 * k)
  }
  NULL
}

pull_oasis <- function(queryname, market_run_id, start, end, extra = "", chunk_days = 28, tries = 3) {
  starts <- seq(as.Date(start), as.Date(end) - 1, by = paste(chunk_days, "days"))
  out <- list()
  failed <- c()
  for (i in seq_along(starts)) {
    s <- starts[i]
    e <- min(s + chunk_days, as.Date(end))
    d <- fetch_range(queryname, market_run_id, s, e, extra, tries)
    if (!is.null(d)) {
      out[[length(out) + 1]] <- d
    } else if (as.numeric(e - s) > 1) {
      message("  Splitting ", s, " to ", e, " into single days")
      days <- seq(s, e - 1, by = "day")
      for (j in seq_along(days)) {
        dd <- fetch_range(queryname, market_run_id, days[j], days[j] + 1, extra, tries)
        if (!is.null(dd)) {
          out[[length(out) + 1]] <- dd
        } else {
          failed <- c(failed, as.character(days[j]))
        }
      }
    } else {
      failed <- c(failed, paste(s, "to", e))
    }
  }
  df <- bind_rows(out)
  df <- df[!duplicated(df), ]
  df <- arrange(df, INTERVALSTARTTIME_GMT)
  if (length(failed) == 0) {
    message("All chunks pulled OK")
  } else {
    message("FAILED:\n", paste(failed, collapse = "\n"))
  }
  df
}

check_hours <- function(df, start, end) {
  all_hours <- seq(
    as.POSIXct(paste(start, "08:00"), tz = "UTC"),
    as.POSIXct(paste(end, "08:00"), tz = "UTC") - 3600,
    by = "hour"
  )
  missing <- all_hours[!all_hours %in% df$INTERVALSTARTTIME_GMT]
  message("Hours covered: ", length(all_hours) - length(missing), " of ", length(all_hours))
  if (length(missing) > 0) {
    message("Missing hours (UTC):\n", paste(format(head(missing, 50), "%Y-%m-%d %H:%M"), collapse = "\n"))
    if (length(missing) > 50) message("...and ", length(missing) - 50, " more")
  }
}

start <- "2023-08-01"
end <- "2026-12-02"

ren_dam <- pull_oasis("SLD_REN_FCST", "DAM", start, end)
check_hours(ren_dam, start, end)
write_csv(ren_dam, "caiso_renewables_dam.csv.gz")

ren_act <- pull_oasis("SLD_REN_FCST", "ACTUAL", start, end)
check_hours(ren_act, start, end)
write_csv(ren_act, "caiso_renewables_actual.csv.gz")