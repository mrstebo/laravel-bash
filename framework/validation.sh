# shellcheck shell=bash disable=SC2004
# (SC2004 is off: ${rule#min:} inside (( )) needs its $ to strip the prefix.)
# Validation, with Bash builtins only: ${#value} for lengths and [[ =~ ]] for patterns.
# grep -E would do the same job, but it's a separate program, and forking is the expensive part.
#
#   validate title "required|min:3|max:80" body "required|min:20" || ...
#   form_request StorePostRequest || ...       # the rules live in app/Http/Requests
#   validated data; Post::create "${data[@]}"  # only the fields that were validated

declare -ga VALIDATED_FIELDS=()

validate() {
  local field rules rule value message
  local -a list
  ERRORS=()
  VALIDATED_FIELDS=()
  while (( $# >= 2 )); do
    field=$1 rules=$2
    shift 2
    VALIDATED_FIELDS+=("$field")
    value=${REQUEST[$field]-}
    IFS='|' read -r -a list <<< "$rules"
    for rule in "${list[@]}"; do
      message=''
      case $rule in
        required)  [[ -n ${value//[[:space:]]/} ]] || message="The $field field is required." ;;
        min:*)     (( ${#value} >= ${rule#min:} )) || message="The $field field must be at least ${rule#min:} characters." ;;
        max:*)     (( ${#value} <= ${rule#max:} )) || message="The $field field must not be greater than ${rule#max:} characters." ;;
        numeric)   [[ $value =~ ^-?[0-9]+(\.[0-9]+)?$ ]] || message="The $field field must be a number." ;;
        email)     [[ $value =~ ^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$ ]] || message="The $field field must be a valid email address." ;;
        alpha_dash) [[ $value =~ ^[A-Za-z0-9_-]*$ ]] || message="The $field field must only contain letters, numbers, dashes, and underscores." ;;
        in:*)      [[ ",${rule#in:}," == *",$value,"* ]] || message="The selected $field is invalid." ;;
        regex:*)   [[ $value =~ ${rule#regex:} ]] || message="The $field field format is invalid." ;;
        *)         echo "Unknown validation rule [$rule]." >&2; return 2 ;;
      esac
      if [[ -n $message ]]; then
        ERRORS[$field]=$message
        break
      fi
    done
  done
  (( ${#ERRORS[@]} == 0 ))
}

# form_request StorePostRequest: validate the request with the rules that StorePostRequest::rules
# prints, one field per line. Everything after the field name is its rules.
form_request() {
  local request=$1 field rules
  local -a args=()
  if ! declare -F "$request::rules" > /dev/null; then
    echo "Form request [$request] not found." >&2
    return 2
  fi
  while read -r field rules; do
    [[ -n $field ]] && args+=("$field" "$rules")
  done < <("$request::rules")
  validate "${args[@]}"
}

# validated data: fill the array named data with field=value for each field that was just
# validated, ready for Post::create "${data[@]}". Like $request->validated(): anything else
# that was posted is left out.
validated() {
  local -n __validated=$1
  local field
  __validated=()
  for field in "${VALIDATED_FIELDS[@]}"; do
    __validated+=("$field=${REQUEST[$field]-}")
  done
}
