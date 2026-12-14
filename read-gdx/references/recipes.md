# R GAMS Transfer recipes

Run these blocks in an R session, or save the needed blocks in order and run the script with `Rscript`. Set `path` to the absolute path of a GDX file.

## Inventory without records

```r
meta <- gamstransfer::Container$new()
meta$read(path, records = FALSE)
symbols <- meta$listSymbols()
print(symbols)
if (length(symbols)) {
  print(setNames(
    lapply(meta$getSymbols(symbols), function(s) s$domainNames),
    symbols
  ))
}
```

This inventory shows names and domains. It does not show how many records the file stores for each symbol: `numberRecords` is zero in a metadata-only container. To get the stored record counts without loading records, run `gdxdump` from the shell:

```sh
gdxdump "$path" symbols
```

The `Records` column gives the count for each symbol.

## Read and summarize selected symbols

Use this helper for one or more symbols in the same file. It returns one list entry per requested symbol. If a requested symbol is absent, the read fails rather than treating it as empty.

```r
read_records <- function(path, symbols) {
  stopifnot(length(symbols) > 0L, !anyDuplicated(tolower(symbols)))
  container <- gamstransfer::Container$new()
  container$read(path, symbols = symbols)
  records <- container$getSymbols(symbols)
  setNames(lapply(records, function(s) s$records), symbols)
}
```

Set `symbol` to a numeric parameter name. For variables and equations, inspect `names(records)` and select the needed attribute, such as `level` or `marginal`.

```r
records <- read_records(path, symbol)[[1L]]
if (!is.null(records)) {
  print(head(records, 10L))
}
values <- if (is.null(records)) numeric() else records[["value"]]
stopifnot(is.numeric(values))
sv <- gamstransfer::SpecialValues
finite <- is.finite(values)
print(data.frame(
  stored_records = length(values),
  eps = sum(sv$isEps(values)),
  missing = sum(sv$isNA(values)),
  undefined = sum(sv$isUndef(values)),
  positive_infinity = sum(sv$isPosInf(values)),
  negative_infinity = sum(sv$isNegInf(values)),
  finite_sum = if (any(finite)) sum(values[finite]) else NA_real_
))
```

The finite sum includes `EPS` as zero. The four nonfinite counts explain which records the sum excludes. When the parameter has no finite records, the example reports `NA` for the summary instead of reporting a sum of zero.

## Read several scenarios

Set `paths` to a named character vector of absolute GDX paths, with a unique scenario label for each. Set `symbols` to the names to read from every file. The code stops if a symbol's columns, which are named after its domains, differ across scenarios. This example reads the selected symbols together once per file and stacks each symbol separately.

```r
stopifnot(
  length(paths) > 0L,
  length(names(paths)) == length(paths),
  !anyNA(names(paths)),
  all(nzchar(names(paths))),
  !anyDuplicated(names(paths))
)
by_file <- lapply(paths, read_records, symbols = symbols)
stacked <- setNames(
  lapply(symbols, function(symbol) {
    parts <- lapply(by_file, `[[`, symbol)
    parts <- Filter(Negate(is.null), parts)
    if (!length(parts)) {
      return(NULL)
    }
    schema <- names(parts[[1L]])
    stopifnot(!"scenario" %in% schema)
    parts <- Map(
      function(records, scenario) {
        stopifnot(identical(names(records), schema))
        factors <- vapply(records, is.factor, logical(1))
        records[factors] <- lapply(records[factors], as.character)
        records$scenario <- rep(scenario, nrow(records))
        records
      },
      parts,
      names(parts)
    )
    do.call(rbind, unname(parts))
  }),
  symbols
)
```

An empty scenario contributes no rows. If every scenario is empty for a symbol, its entry in `stacked` is `NULL`. If the stacked data will not fit in memory, summarize each file inside the `lapply()` call and keep only those summaries.
