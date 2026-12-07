#!/bin/sh
#-------------------------------- -*- sh -*- ---------------------------------#
# Copyright G4VG contributors: see top-level COPYRIGHT file for details
# SPDX-License-Identifier: (Apache-2.0 OR MIT)
#-----------------------------------------------------------------------------#
# Replace the Geant4 datasets in a concretized spack environment with an empty
# external, so that the (large) datasets aren't downloaded: G4VG doesn't use
# them.
#
# Simply using an external geant4-data (or geant4~data) would change the
# geant4 hash, so geant4 would no longer be pulled from the buildcache.
# Instead, an explicit splice replaces geant4-data in the concretized geant4:
# the geant4 binary is still fetched from the buildcache and then relocated
# to point to the fake external.
#
# Run in the spack environment directory after concretizing it.
#-----------------------------------------------------------------------------#

set -e
log() {
  printf "%s: %s\n" "$1" "$2" >&2
}

# NOTE: any path works since the data is never read
FAKE_PREFIX=/dev/null

version=$(jq -r \
  '[.concrete_specs[] | select(.name == "geant4-data") | .version] | unique | join(" ")' \
  spack.lock)
if [ -z "${version}" ]; then
  log info "geant4-data is not in the environment: nothing to splice"
  exit 0
fi
case "${version}" in
  *[[:space:]]*)
    log error "multiple geant4-data versions: ${version}"
    exit 1
    ;;
esac

# NOTE: 'spack config add' splits its argument at colons, so pass nested
# values as files
config_dir=$(mktemp -d)
trap 'rm -rf "${config_dir}"' EXIT
config_file="${config_dir}/config.yaml"

log info "Adding fake external geant4-data@${version} at ${FAKE_PREFIX}"
cat > "${config_file}" <<EOF
packages:
  geant4-data:
    externals:
    - spec: geant4-data@${version}
      prefix: ${FAKE_PREFIX}
EOF
spack -e . config add -f "${config_file}"

# Get the hash of the external, which the splice replacement requires
hash=$(spack -e . -c packages:geant4-data:buildable:false \
  spec --fresh --json "geant4-data@${version}" \
  | jq -r '.spec.nodes[] | select(.name == "geant4-data") | .hash')
if [ -z "${hash}" ]; then
  log error "failed to get the hash of the geant4-data external"
  exit 1
fi

log info "Splicing geant4-data/${hash} into the environment"
cat > "${config_file}" <<EOF
concretizer:
  splice:
    explicit:
    - target: geant4-data
      replacement: geant4-data/${hash}
      transitive: false
EOF
spack -e . config add -f "${config_file}"
spack -e . concretize --force
