# shellcheck shell=bash
# Eloquent. Models make SQL; everything after that is a pipeline of small programs over
# tab-separated text with a header row:
#
#   Post::all | where status = published | orderBy votes desc | take 3

declare -gA RELATIONS=()

# model Post posts
model() {
  local name=$1 table=$2
  eval "
    $name::table()  { printf '%s' $table; }
    $name::all()    { DB::select 'SELECT * FROM $table ORDER BY id'; }
    $name::count()  { DB::statement 'SELECT COUNT(*) FROM $table'; }
    $name::create() { DB::insert $table \"\$@\"; }
    $name::find() {
      local __out
      __out=\$(DB::select \"SELECT * FROM $table WHERE id = \$(DB::quote \"\$1\")\")
      [[ \$__out == *\$'\\n'* ]] || return 1
      printf '%s\\n' \"\$__out\"
    }
  "
}

# hasMany comments Comment post_id
hasMany() {
  RELATIONS[$1]="$2 $3"
}

# The column number of $1 in the header line $2.
column_index() {
  local -a cols
  local i
  fields cols "$2"
  for i in "${!cols[@]}"; do
    [[ ${cols[i]} == "$1" ]] && { echo $((i + 1)); return; }
  done
  echo "Unknown column [$1]." >&2
  return 1
}

# where status = published   |   where votes '>' 100   |   where title like bash
where() {
  local col=$1 op=$2 val=${3-}
  (( $# == 2 )) && { op='='; val=$2; }
  awk -F '\t' -v col="$col" -v op="$op" -v val="$val" '
    NR == 1 {
      for (i = 1; i <= NF; i++) if ($i == col) c = i
      if (!c) { print "Unknown column [" col "]." > "/dev/stderr"; exit 2 }
      print; next
    }
    {
      v = $c
      if      (op == "=")    keep = (v == val)
      else if (op == "!=")   keep = (v != val)
      else if (op == ">")    keep = (v + 0 >  val + 0)
      else if (op == ">=")   keep = (v + 0 >= val + 0)
      else if (op == "<")    keep = (v + 0 <  val + 0)
      else if (op == "<=")   keep = (v + 0 <= val + 0)
      else if (op == "like") keep = index(tolower(v), tolower(val)) > 0
      else { print "Unknown operator [" op "]." > "/dev/stderr"; exit 2 }
      if (keep) print
    }'
}

# orderBy votes desc
# `read` takes the header line off first. On a pipe, read takes one byte at a time,
# so it never swallows input that belongs to the next program: sort gets the rest.
orderBy() {
  local col=$1 dir=${2:-asc} header idx first
  local -a flags=(-s -t $'\t')
  IFS= read -r header || return 0
  printf '%s\n' "$header"
  idx=$(column_index "$col" "$header")
  local rows
  rows=$(cat)
  [[ -n $rows ]] || return 0
  first=$(head -n 1 <<< "$rows" | cut -f "$idx")
  [[ $first =~ ^-?[0-9]+(\.[0-9]+)?$ ]] && flags+=(-g)
  [[ $dir == desc ]] && flags+=(-r)
  sort "${flags[@]}" -k "$idx,$idx" <<< "$rows"
}

take()  { head -n $(( $1 + 1 )); }                     # head exits early: upstream gets SIGPIPE
skip()  { local header; IFS= read -r header || return 0; printf '%s\n' "$header"; tail -n +$(( $1 + 1 )); }
first() { take 1; }
count() { tail -n +2 | wc -l; }

# only id title votes: keep some columns. (It can't be called select:
# select is a Bash keyword, for building menus.)
only() {
  awk -F '\t' -v OFS='\t' -v want="$*" '
    NR == 1 {
      n = split(want, names, " ")
      for (i = 1; i <= NF; i++) index_of[$i] = i
      for (j = 1; j <= n; j++) {
        if (!(names[j] in index_of)) { print "Unknown column [" names[j] "]." > "/dev/stderr"; exit 2 }
        cols[j] = index_of[names[j]]
      }
    }
    { line = $cols[1]; for (j = 2; j <= n; j++) line = line OFS $cols[j]; print line }'
}

# pluck title
pluck() {
  local header idx
  IFS= read -r header || return 0
  idx=$(column_index "$1" "$header")
  cut -f "$idx"
}

# withCount comments: a LEFT JOIN ... GROUP BY, done with uniq -c and join.
# join needs both sides sorted the same way (as text, not numbers), so there's a sort on each.
withCount() {
  local relation=$1 model fk header
  read -r model fk <<< "${RELATIONS[$relation]}"
  IFS= read -r header || return 0
  printf '%s\t%s_count\n' "$header" "$relation"
  join -t $'\t' -a 1 -e 0 -o auto \
    <(sort -t $'\t' -k 1,1) \
    <("$model::all" | pluck "$fk" | sort | uniq -c | awk -v OFS='\t' '{ print $2, $1 }')
}

# Pretty output for tinker.
table() { column -t -s $'\t'; }

# [{"id":"1","title":"..."}]
toJson() {
  jq -R -s -c 'split("\n") | map(select(length > 0) | split("\t"))
    | .[0] as $h | .[1:] | map([$h, .] | transpose | map({key: .[0], value: .[1]}) | from_entries)'
}
