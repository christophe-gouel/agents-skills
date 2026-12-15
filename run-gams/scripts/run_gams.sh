#!/usr/bin/env bash
# Run a GAMS model with the log sent to a file, then print a compact summary.
# Usage: run_gams.sh <model.gms> [extra GAMS parameters...]
# Writes <name>.log and <name>.lst next to the model. Requires gams and rg.
set -u

if [ $# -lt 1 ] || [ ! -f "$1" ]; then
  echo "usage: run_gams.sh <model.gms> [extra GAMS parameters...]" >&2
  exit 64
fi

dir=$(cd "$(dirname "$1")" && pwd)
file=$(basename "$1")
name=${file%.*}
shift
log="$dir/$name.log"
lst="$dir/$name.lst"
max=5

# GAMS resolves $include relative to the working directory: run from the model folder.
# Relative lf/o names avoid POSIX-to-Windows path conversion under Git Bash.
cd "$dir" || exit 1
gams "$file" lo=2 ll=0 ide=1 lf="$name.log" o="$name.lst" "$@" >/dev/null 2>&1
rc=$?

# Drop ide=1 markers and Windows carriage returns.
strip() { sed -E 's/\[(ERR|LST|FIL):[^]]*\]//g; s/\r$//'; }

echo "exit code: $rc"
echo "log: $log"
echo "listing: $lst"
status=$(rg -m1 '^\*\*\* Status:' "$log" | strip)
echo "${status:-*** Status: (none: see the log)}"

# Compilation errors: file:line:col from the ide=1 marker, message from the next line.
awk -v max="$max" '
  { sub(/\r$/, "") }
  /^\*\*\* Error [0-9]+ in .*\[ERR:/ {
    n++
    if (n <= max) {
      code = $3
      # Marker: [ERR:"<file>",<line>,<col>]; the file may contain ":" (C:\...) or spaces.
      match($0, /\[ERR:"[^"]*",[0-9]+,[0-9]+\]/)
      m = substr($0, RSTART + 6, RLENGTH - 7)
      f = m; sub(/",[0-9]+,[0-9]+$/, "", f)
      lc = substr(m, length(f) + 3); split(lc, p, ",")
      getline msg; sub(/\r$/, "", msg); sub(/^ +/, "", msg)
      printf "compile error: %s:%s:%s: Error %s: %s\n", f, p[1], p[2], code, msg
      # Print the source line once per file and line.
      key = f SUBSEP p[1]
      if (!(key in shown)) {
        shown[key] = 1; i = 0; src = ""
        while ((getline l < f) > 0) if (++i == p[1]) { src = l; break }
        close(f)
        sub(/\r$/, "", src); sub(/^[ \t]+/, "", src)
        if (src != "") printf "  source: %s\n", src
      }
    }
  }
  END { if (n > max) printf "compile error: ... %d more\n", n - max }
' "$log"

# Execution errors: "line N" counts lines after include expansion. Show the echoed
# statement and search for it in the source files listed in the include summary.
# File names are everything after the sixth column, so they may contain spaces.
files=()
while IFS= read -r f; do [ -f "$f" ] && files+=("$f"); done < <(
  awk '{ sub(/\r$/, "") }
    /^Include File Summary/ { s = 1 }
    s && $3 ~ /^(INPUT|INCLUDE|BATINCLUDE|LIBINCLUDE|SYSINCLUDE)$/ {
      sub(/^ *[0-9]+ +[0-9]+ +[A-Z]+ +[0-9]+ +[0-9]+ +[0-9]+ +/, ""); print
    }' "$lst" | sort -u
)
rg '^\*\*\* Error at line [0-9]+' "$log" | strip | head -n "$max" | while IFS= read -r err; do
  echo "execution error: ${err#\*\*\* }"
  n=$(sed -E 's/^\*\*\* Error at line ([0-9]+).*/\1/' <<<"$err")
  stmt=$(rg -m1 "^ {0,5}$n  " "$lst" | sed -E 's/\r$//; s/^ *[0-9]+  //; s/[[:space:]]+$//')
  if [ -n "$stmt" ]; then
    echo "  statement (listing line $n): $stmt"
    [ ${#files[@]} -gt 0 ] && rg -nF -m3 --with-filename -- "$stmt" "${files[@]}" | sed 's/^/  source: /' | head -n 3
  fi
done
nexec=$(rg -c '^\*\*\* Error at line' "$log")
[ "${nexec:-0}" -gt "$max" ] && echo "execution error: ... $((nexec - max)) more"

# Other *** lines (license, solver, system messages), deduplicated.
rg '^\*\*\* ' "$log" | strip |
  rg -v '^\*\*\* (Status:|Error [0-9]+ in |Error at line |This solver runs with a community license)' |
  sort | uniq -c | sort -rn | head -n "$max" | sed -E 's/^ *([0-9]+) /log (x\1): /'

# Solves: status counts and the first abnormal solves with model, line, and loop indices.
awk -v max="$max" '
  { sub(/\r$/, "") }
  /^ +L O O P S/ { sub(/^ +L O O P S +/, ""); loop = $0; inloop = 1; next }
  inloop && /^ {20,}[^ ]+ +[^ ]+ *$/ { sub(/^ +/, ""); loop = loop ", " $0; next }
  { inloop = 0 }
  /^ +MODEL +[^ ]+ +OBJECTIVE/ { model = $2 }
  /^ +SOLVER +[^ ]+ +FROM LINE/ { solver = $2; from = $NF }
  /^\*\*\*\* SOLVER STATUS/ { ss = $4; sst = $0; sub(/^\*\*\*\* SOLVER STATUS +/, "", sst) }
  /^\*\*\*\* MODEL STATUS/ {
    ms = $4; mst = $0; sub(/^\*\*\*\* MODEL STATUS +/, "", mst)
    nsolve++
    count["solver " sst " / model " mst]++
    if (ss != 1 || ms !~ /^(1|2|8|15|16|17)$/) {
      bad++
      if (bad <= max) {
        where = (loop != "") ? " loop [" loop "]" : ""
        printf "abnormal solve: %s (%s, line %s)%s: solver %s, model %s, listing line %d\n", model, solver, from, where, sst, mst, NR
      }
    }
  }
  END {
    if (nsolve == 0) { print "solves: none"; exit }
    for (k in count) printf "solves: %d x %s\n", count[k], k
    if (bad > max) printf "abnormal solve: ... %d more\n", bad - max
    printf "solves: %d total, %d abnormal\n", nsolve, bad
  }
' "$lst" 2>/dev/null

exit "$rc"
