---
name: read-gdx-with-r
description: Inspect and query GAMS Data Exchange (.gdx) files in R using the gamstransfer package. Use for symbol inventories, record previews, filters, aggregates, and stacking records from several scenario files.
---

# Read GAMS GDX files with R

Use R GAMS Transfer (`gamstransfer`) for all GDX reads and base R for analysis. Reuse loaded records for follow-up queries.

1. If the symbol is unknown, read metadata with `container$read(path, records = FALSE)`. List symbols and their domains without loading records. Do not report record counts from a metadata-only container, which reports zero records. For record counts per symbol without loading records, run `gdxdump <path> symbols` and use them to decide what to load.
2. If the symbols are known, pass their names together to `container$read(path, symbols = symbols)`. Read one file per container. Use the returned symbols' `records` data frames. An empty symbol can have `NULL` records.
3. A preview limits the displayed rows, not the read. GAMS Transfer loads the whole selected symbol. If the selected records do not fit in memory, ask for a smaller GDX extract. For many files, summarize each file before stacking if you only need summaries.

Use the [R recipes](references/recipes.md) for inventories, bounded output, and reading several scenarios.

## Numeric values in R

`gamstransfer` maps GAMS special values as follows. In the table, `sv` is `gamstransfer::SpecialValues` and `x` is a numeric record column.

| GAMS value | R representation       | Exact test       |
| ---------- | ---------------------- | ---------------- |
| `EPS`      | `-0.0` (negative zero) | `sv$isEps(x)`    |
| `NA`       | `NA_real_`             | `sv$isNA(x)`     |
| `UNDF`     | `NaN`                  | `sv$isUndef(x)`  |
| `+INF`     | `Inf`                  | `sv$isPosInf(x)` |
| `-INF`     | `-Inf`                 | `sv$isNegInf(x)` |

Base R `is.na()` matches both `NA` and `NaN`. `is.finite()` includes `EPS` but excludes `NA`, `UNDF`, and both infinities. Report the exclusions for a finite-only summary. If you need the exact special-value labels after arithmetic or export, record them before transforming the values.

An absent parameter tuple evaluates to zero in GAMS. It is not a stored `NA`, `UNDF`, or `EPS` record. Variable and equation defaults depend on the symbol type and attribute. Keep domain labels as labels, not numeric keys. Each record data frame has one column per domain, named after the domain (`uni` for `*`, with `_1`, `_2`, … suffixes for repeated names), then `value` for parameters, `element_text` for sets, or `level`, `marginal`, `lower`, `upper`, `scale` for variables and equations.
