#!/usr/bin/env bash
# Run real mise installs against Ubuntu userspace without network or host HOME.
# Requires a local image and Podman or Docker. Nix tools are mounted read-only.
set -euo pipefail

main() {
	cd "$(dirname "$0")/.."
	engine=${CONTAINER_ENGINE:-podman}
	if [[ -z ${CONTAINER_ENGINE:-} ]] && ! command -v podman >/dev/null; then
		engine=docker
	fi
	image=${TEST_IMAGE:-docker.io/library/ubuntu:24.04}
	command -v "$engine" >/dev/null || {
		echo "Install Podman or Docker to run test-containers." >&2
		exit 1
	}

	# Limit mounts to the tested checkout and the runtime closure of mise, jq and Python.
	# A custom image can provide all three tools on machines without Nix.
	mounts=()
	if [[ -z ${TEST_IMAGE:-} ]]; then
		roots=()
		bins=()
		for tool in mise jq python3; do
			path=$(readlink -f "$(command -v "$tool")")
			[[ $path == /nix/store/*/bin/* ]] || {
				echo "Use Nix-installed mise, jq and Python or supply TEST_IMAGE with all three tools." >&2
				exit 1
			}
			roots+=("${path%/bin/*}")
			bins+=("${path%/*}")
		done
		closure=$(nix-store --query --requisites "${roots[@]}")
		while read -r path; do
			mounts+=(-v "$path:$path:ro")
		done <<<"$closure"
		mounts+=(-e "PATH=${bins[0]}:${bins[1]}:${bins[2]}:/usr/bin:/bin")
	fi

	"$engine" run --rm --pull=never --network=none --cap-drop=ALL --read-only \
		--tmpfs /tmp:rw,exec,mode=1777 --user 65534:65534 \
		-v "$PWD/../setup.sh:/setup.sh:ro" -v "$PWD:/suite:ro" "${mounts[@]}" "$image" \
		bash -ec 'command -v mise && command -v jq && command -v python3 || exit 1; bash /suite/tests/profiles.sh'
}

main "$@"
