---
name: run-gams
description: Run GAMS models (.gms) and diagnose the run. Use to execute a model, check whether it solved, or locate compilation, execution, solver, and model-status failures.
---

# Run GAMS models

Run every model through the wrapper script. It runs GAMS from the model folder with the log sent to a file (`lo=2 ll=0 ide=1`), then prints a summary of a few lines:

```bash
bash <skill-dir>/scripts/run_gams.sh path/to/model.gms [extra GAMS parameters]
```

The script needs `bash`, `awk`, `sed`, and `rg`. On Windows, run it with Git Bash: from PowerShell, call `& "C:\Program Files\Git\bin\bash.exe" <skill-dir>/scripts/run_gams.sh ...`. A bare `bash` may start WSL, where Windows GAMS is not on the path.

Pass extra parameters as `key=value`, for example `lp=highs`, `--scenario=high`, or `gdx=out.gdx`. The script writes `<name>.log` and `<name>.lst` next to the model and exits with the GAMS exit code.

## Read the summary

The run succeeded only if the status is `Normal completion` and the summary reports zero abnormal solves. Exit code 0 still allows failed solves, such as an infeasible model or a solver license limit.

| Summary line       | Meaning                                                                                                                                                                                                                                      |
| -----------------  | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `compile error:`   | `file:line:col` is the exact source location, include files included. Fix the first error first: later errors are often consequences.                                                                                                        |
| `execution error:` | `line N` counts lines after include expansion, so it is not a line in any source file. Use the `source:` line under it, which is `file:line` of the failing statement. If no `source:` line appears, search the `statement` text yourself.   |
| `log (xN):`        | Other log messages, such as license and solver errors.                                                                                                                                                                                       |
| `abnormal solve:`  | A solve with solver status other than 1 or model status other than 1, 2, 8, 15, 16, or 17. It gives the model, the solver, the `solve` statement line, the loop indices, and the listing line of the solve summary.                          |
| `solves:`          | Counts of each solver/model status pair, and totals.                                                                                                                                                                                         |

## Look further only with narrow searches

The listing and log can be very long, and harnesses cut long command output. Start from the listing line the summary gives and read a small window, for example `sed -n '30110,30140p' model.lst`. Search with anchored patterns and bounded output (`rg -n -m 5`, `| head`), or count with `rg -c`. Lines from `display` statements can be thousands of characters long, so cut them (`cut -c1-300`).

Useful listing patterns:

- `^\*\*\*\* ` marks errors and status lines. On large listings, combine it with a more specific word.
- `^ +L O O P S` precedes each solve or display inside a loop and names the loop indices.
- `S O L V E      S U M M A R Y` starts each solve summary.
- `^ *N  ` is line `N` of the echoed source, numbered after include expansion.
