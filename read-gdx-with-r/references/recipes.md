# R GAMS Transfer recipes

Source [the helpers](../scripts/read-gdx.R) once as described in [the skill](../SKILL.md). Set `path` to the absolute path of a GDX file.

## Inventory without records

```r
domains <- gdx_inventory(path)
print(head(domains, 20L))
```

The list maps symbol names to domain names. Metadata-only reads report zero records. For stored counts, run `gdxdump "$path" symbols` in the shell and inspect the `Records` column.

## Read and summarize selected symbols

Read one or more symbols together. A missing symbol raises an error. For this example, replace `production` with a numeric parameter name. For variables and equations, inspect `names(records)` and select the needed attribute, such as `level` or `marginal`.

```r
data_by_symbol <- gdx_read(path, "production")
records <- data_by_symbol[[1L]]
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

The finite sum includes `EPS` as zero. The four nonfinite counts explain which records the sum excludes. When the parameter has no finite records, the example reports `NA` instead of a sum of zero.

## Read several scenarios

Give each path a unique scenario label and specify the symbols once.

```r
stacked <- gdx_read_scenarios(
  paths = c(baseline = "/path/to/baseline.gdx", reform = "/path/to/reform.gdx"),
  symbols = c("production", "prices")
)
```

Each file is read once. `stacked$production` and `stacked$prices` contain the rows from each scenario, with factor columns converted to character and labels in `scenario`. The helper rejects inconsistent column names or order and an existing `scenario` column.

Empty scenarios contribute no rows. If all scenarios are empty for a symbol, its entry is `NULL`. If the stack would exceed available memory, call `gdx_read()` separately for each file and retain only summaries.
