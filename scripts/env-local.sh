# Load Floci settings from .env into the current shell.
#
# Usage (must be sourced, not executed):
#   source scripts/env-local.sh          # load
#   source scripts/env-local.sh --unset  # unload

# Refuse to run as a normal script: the variables would vanish when it exits.
if [ -n "${ZSH_VERSION:-}" ]; then
  case $ZSH_EVAL_CONTEXT in *:file*) ;; *) echo "Run with: source $0" >&2; exit 1 ;; esac
elif [ "${BASH_SOURCE[0]:-}" = "$0" ]; then
  echo "Run with: source $0" >&2; exit 1
fi

_env_file="$(git rev-parse --show-toplevel 2>/dev/null || pwd)/.env"

if [ "${1:-}" = "--unset" ]; then
  unset AWS_ENDPOINT_URL AWS_DEFAULT_REGION AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
  echo "Floci env unloaded: aws commands now go to REAL AWS."
elif [ ! -f "$_env_file" ]; then
  echo "No .env found at $_env_file" >&2
else
  set -a
  . "$_env_file"
  set +a
  echo "Floci env loaded: AWS_ENDPOINT_URL=$AWS_ENDPOINT_URL"
fi

unset _env_file
