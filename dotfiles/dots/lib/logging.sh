# shellcheck shell=bash

# Shared logging functions for scripts that source this file.

# @description Write an informational message to stdout.
# @arg $@ string Message words.
log_info() {
  printf '%s\n' "ℹ️ [INFO] $*"
}

# @description Write a success message to stdout.
# @arg $@ string Message words.
log_success() {
  printf '%s\n' "✅ [OK] $*"
}

# @description Write a warning message to stdout.
# @arg $@ string Message words.
log_warn() {
  printf '%s\n' "⚠️ [WARN] $*"
}

# @description Write an error message to stderr.
# @arg $@ string Message words.
log_error() {
  printf '%s\n' "❌ [ERROR] $*" >&2
}
