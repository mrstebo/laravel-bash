# shellcheck shell=bash
# Eloquent. Models make SQL; everything after that is a pipeline of small programs over
# tab-separated text with a header row:
#
#   Post::all | where status = published | orderBy votes desc | take 3

declare -gA RELATIONS=() FILLABLE=() ATTRIBUTES=() CASTS=()
declare -g CURRENT_MODEL=''

# A model file reads like a class body. model names the class, and everything after it,
# up to the next model, belongs to that class:
#
#   model Post posts
#   fillable title body status votes          # $fillable
#   attributes status=draft votes=0           # $attributes: the defaults
#   casts votes=integer                       # $casts
#   hasMany comments Comment post_id
model() {
  local name=$1 table=$2
  CURRENT_MODEL=$name
  eval "
    $name::table()  { printf '%s' $table; }
    $name::all()    { DB::select 'SELECT * FROM $table ORDER BY id'; }
    $name::count()  { DB::statement 'SELECT COUNT(*) FROM $table'; }
    $name::create() { model::create $name $table \"\$@\"; }
    $name::find() {
      local __out
      __out=\$(DB::select \"SELECT * FROM $table WHERE id = \$(DB::quote \"\$1\")\")
      [[ \$__out == *\$'\\n'* ]] || return 1
      printf '%s\\n' \"\$__out\"
    }
  "
}

# fillable title body status votes: the only columns create will set. Anything else is an error,
# like Laravel with Model::preventSilentlyDiscardingAttributes(). It matters more here than in
# Laravel: the keys become column names in the SQL, and only values are quoted.
fillable() {
  FILLABLE[$CURRENT_MODEL]=" $* "
}

# attributes status=draft votes=0: values for columns that create isn't given.
attributes() {
  local pair
  for pair in "$@"; do
    ATTRIBUTES[$CURRENT_MODEL.${pair%%=*}]=${pair#*=}
  done
}

# casts votes=integer featured=boolean: checked and converted on the way into the database.
# On the way out everything is text again, because that's what flows through the pipes.
casts() {
  local pair
  for pair in "$@"; do
    CASTS[$CURRENT_MODEL.${pair%%=*}]=${pair#*=}
  done
}

# hasMany comments Comment post_id
hasMany() {
  RELATIONS[$1]="$2 $3"
}

# Post::create title="Hello" body="…": defaults, then the given values, checked against
# fillable and cast, then one INSERT. Prints the new id.
model::create() {
  local model=$1 table=$2 pair key value
  shift 2
  local -A values=()
  local -a row=()

  for key in "${!ATTRIBUTES[@]}"; do
    [[ $key == "$model".* ]] && values[${key#*.}]=${ATTRIBUTES[$key]}
  done

  for pair in "$@"; do
    key=${pair%%=*}
    if [[ -n ${FILLABLE[$model]-} && ${FILLABLE[$model]} != *" $key "* ]]; then
      echo "Add [$key] to the fillable property to allow mass assignment on [$model]." >&2
      return 1
    fi
    values[$key]=${pair#*=}
  done

  for key in "${!values[@]}"; do
    value=${values[$key]}
    case ${CASTS[$model.$key]-} in
      integer)
        [[ $value =~ ^-?[0-9]+$ ]] || { echo "[$model.$key] must be an integer, not [$value]." >&2; return 1; } ;;
      boolean)
        case ${value,,} in
          1|true|on|yes)   value=1 ;;
          0|false|off|no|'') value=0 ;;
          *) echo "[$model.$key] must be a boolean, not [$value]." >&2; return 1 ;;
        esac ;;
    esac
    row+=("$key=$value")
  done

  DB::insert "$table" "${row[@]}"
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
