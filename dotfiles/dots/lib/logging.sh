# shellcheck shell=bash

# Shared logging for bootstrap and interactive SSH commands.
# Keep progress on stdout and reserve stderr for errors.

log_info() {
	printf '%s\n' "ℹ️ [INFO] $*"
}

# Mark a completed operation in the normal output stream.
log_success() {
	printf '%s\n' "✅ [OK] $*"
}

# Report a recoverable condition without changing the caller's exit policy.
log_warn() {
	printf '%s\n' "⚠️ [WARN] $*"
}

# Keep diagnostics on stderr so callers can capture normal output separately.
log_error() {
	printf '%s\n' "❌ [ERROR] $*" >&2
}
