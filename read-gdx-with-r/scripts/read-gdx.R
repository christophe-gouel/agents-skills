# Return domain names by symbol without loading records.
gdx_inventory <- function(path) {
  container <- gamstransfer::Container$new()
  container$read(path, records = FALSE)
  symbols <- container$listSymbols()
  if (!length(symbols)) {
    return(list())
  }
  setNames(
    lapply(container$getSymbols(symbols), function(s) s$domainNames),
    symbols
  )
}

# Read all requested symbols together, retaining NULL entries for empty symbols.
gdx_read <- function(path, symbols) {
  stopifnot(
    is.character(symbols),
    length(symbols) > 0L,
    !anyNA(symbols),
    all(nzchar(symbols)),
    !anyDuplicated(tolower(symbols))
  )
  container <- gamstransfer::Container$new()
  container$read(path, symbols = symbols)
  setNames(
    lapply(container$getSymbols(symbols), function(s) s$records),
    symbols
  )
}

# Stack each symbol separately, using the names of paths as scenario labels.
gdx_read_scenarios <- function(paths, symbols) {
  labels <- names(paths)
  stopifnot(
    is.character(paths),
    length(paths) > 0L,
    !anyNA(paths),
    all(nzchar(paths)),
    !is.null(labels),
    !anyNA(labels),
    all(nzchar(labels)),
    !anyDuplicated(labels)
  )
  by_file <- lapply(paths, gdx_read, symbols = symbols)
  stack <- function(symbol) {
    parts <- Filter(Negate(is.null), lapply(by_file, `[[`, symbol))
    if (!length(parts)) {
      return(NULL)
    }
    schema <- names(parts[[1L]])
    if ("scenario" %in% schema) {
      stop(symbol, " already has a scenario column")
    }
    parts <- Map(
      function(records, label) {
        if (!identical(names(records), schema)) {
          stop("Incompatible columns for ", symbol, " in scenario ", label)
        }
        factors <- vapply(records, is.factor, logical(1))
        records[factors] <- lapply(records[factors], as.character)
        records$scenario <- rep(label, nrow(records))
        records
      },
      parts,
      names(parts)
    )
    result <- do.call(rbind, unname(parts))
    if (nrow(result)) result else NULL
  }
  setNames(lapply(symbols, stack), symbols)
}
