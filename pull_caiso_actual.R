library(readr)
library(dplyr)

pull_oasis <- function(queryname, market_run_id, start, end, extra = "", chunk_days = 28, tries = 3) {
  starts <- seq(as.Date(start), as.Date(end) - 1, by = paste(chunk_days, "days"))
  out <- list()
  failed <- c()
  for (i in seq_along(starts)) {
    s <- starts[i]
    e <- min(s + chunk_days, as.Date(end))
    url <- paste0(
      "https://oasis.caiso.com/oasisapi/SingleZip?queryname=", queryname,
      "&market_run_id=", market_run_id, "&resultformat=6&version=1",
      "&startdatetime=", format(s, "%Y%m%d"), "T08:00-0000",
      "&enddatetime=", format(e, "%Y%m%d"), "T08:00-0000", extra
    )
    got <- FALSE
    for (k in 1:tries) {
      message("Pulling ", s, " to ", e, if (k > 1) paste0(" (try ", k, ")") else "")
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
          out[[length(out) + 1]] <- read_csv(unz(tmp, csv[1]), show_col_types = FALSE)
          message("  OK")
          got <- TRUE
        } else {
          txt <- paste(readLines(unz(tmp, files[1]), warn = FALSE), collapse = "")
          err <- regmatches(txt, regexpr("ERR_DESC>[^<]*", txt))
          message("  No data: ", if (length(err) > 0) sub("ERR_DESC>", "", err) else files[1])
        }
      }
      Sys.sleep(5 * k)
      if (got) break
    }
    if (!got) failed <- c(failed, paste(s, "to", e))
  }
  df <- bind_rows(out)
  df <- df[!duplicated(df[, c("INTERVALSTARTTIME_GMT", "TAC_AREA_NAME", "XML_DATA_ITEM")]), ]
  df <- arrange(df, INTERVALSTARTTIME_GMT, TAC_AREA_NAME)
  if (length(failed) == 0) {
    message("All chunks pulled OK")
  } else {
    message("FAILED chunks:\n", paste(failed, collapse = "\n"))
  }
  df
}

load_fcst <- pull_oasis("SLD_FCST", "ACTUAL", "2010-01-01", "2026-12-02")

expected <- as.numeric(difftime(
  as.POSIXct("2026-12-02 08:00", tz = "UTC"),
  as.POSIXct("2010-01-01 08:00", tz = "UTC"),
  units = "hours"
))
actual <- sum(load_fcst$TAC_AREA_NAME == "CA ISO-TAC")
message("CA ISO-TAC hours: ", actual, " of ", expected)

write_csv(load_fcst, "caiso_load_actual.csv.gz")