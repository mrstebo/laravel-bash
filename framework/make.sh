# shellcheck shell=bash
# make:controller, make:model and make:job. The stubs are heredocs.

make::write() {
  local path=$1
  if [[ -e $path ]]; then
    artisan::error "$path already exists."
    return 1
  fi
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  artisan::info "$path created successfully."
}

artisan::make_controller() {
  local name=${1:?Usage: ./artisan make:controller UserController}
  make::write "app/Http/Controllers/$name.sh" <<STUB
# shellcheck shell=bash

$name::index() {
  LAYOUT=site view welcome
}
STUB
}

artisan::make_model() {
  local name=${1:?Usage: ./artisan make:model Comment} table
  table=$(sed -E 's/([a-z0-9])([A-Z])/\1_\2/g' <<< "$name")
  table="${table,,}s"
  make::write "app/Models/$name.sh" <<STUB
# shellcheck shell=bash
model $name $table
STUB
}

artisan::make_job() {
  local name=${1:?Usage: ./artisan make:job SendNewsletter}
  make::write "app/Jobs/$name.sh" <<STUB
# shellcheck shell=bash
# dispatch $name arg1 arg2

$name::handle() {
  Log::info "Handling $name with: \$*"
}
STUB
}
