#!/bin/sh
#-------------------------------- -*- sh -*- ---------------------------------#
# Copyright Celeritas contributors: see top-level COPYRIGHT file for details
# SPDX-License-Identifier: (Apache-2.0 OR MIT)
#-----------------------------------------------------------------------------#
# Create a spack environment in the current directory for use in CI.
# Adapted from Celeritas scripts/ci/setup-spack-ci-env.sh: see
# :/.github/actions/setup-spack/action.yml
#
# Environment variables:
# - SPACK_ENV_FILE: base environment (default: env-ci-base.yaml, relative to
#   ${G4VG_SOURCE_DIR}/scripts/spack)
# - SPACK_PACKAGES_ROOT: checkout of spack-packages to use as builtin repo
# - G4VG_SPACK_OPT: spack install tree root
# - G4VG_SPACK_VIEW: spack view directory
# - CXXSTD: preferred C++ standard
#
# Arguments are additional specs to add to the environment.
#-----------------------------------------------------------------------------#

set -e
log() {
  printf "%s: %s\n" "$1" "$2" >&2
}

SPACK=$(command -v spack 2>/dev/null || printf "")

if [ -z "$SPACK" ]; then
  log error "spack not found"
  exit 1
fi

if [ -n "$SPACK_ENV" ]; then
  log error "another spack environment is active: run despacktivate first"
  exit 1
fi

if [ -z "$SPACK_ENV_FILE" ]; then
  SPACK_ENV_FILE="env-ci-base.yaml"
  log info "Using default SPACK_ENV_FILE: env-ci-base.yaml"
fi
if ! [ -e "${SPACK_ENV_FILE}" ]; then
  if [ -z "$G4VG_SOURCE_DIR" ]; then
    log error "Missing G4VG_SOURCE_DIR"
    exit 1
  fi
  SPACK_ENV_FILE="${G4VG_SOURCE_DIR}/scripts/spack/${SPACK_ENV_FILE}"
fi
if ! [ -f "${SPACK_ENV_FILE}" ]; then
  log error "Environment file ${SPACK_ENV_FILE} does not exist"
  exit 1
fi

# Configure separate packages repository *first*: otherwise the
# environment creation will do a lengthy unnecessary checkout
if [ -n "${SPACK_PACKAGES_ROOT}" ]; then
  log info "Using custom builtin spack package repo: ${SPACK_PACKAGES_ROOT}"
  $SPACK repo set --destination "${SPACK_PACKAGES_ROOT}" builtin
else
  SPACK_PACKAGES_ROOT=$(spack location -P builtin)
  log warning "Using default builtin spack repo: ${SPACK_PACKAGES_ROOT}"
fi

# Create environment in current working directory
log status "Creating environment from ${SPACK_ENV_FILE}"
$SPACK env create . "${SPACK_ENV_FILE}"

# Configure install prefix
if [ -n "${G4VG_SPACK_OPT}" ]; then
  log info "Setting spack install prefix to ${G4VG_SPACK_OPT}"
  $SPACK -e . config add "config:install_tree:root:${G4VG_SPACK_OPT}"
else
  log warning "Omitting spack install prefix: G4VG_SPACK_OPT is not set"
fi

# Configure view
if [ -n "${G4VG_SPACK_VIEW}" ]; then
  log info "Setting spack view to ${G4VG_SPACK_VIEW}"
else
  log warning "Omitting spack view: G4VG_SPACK_VIEW is not set"
  G4VG_SPACK_VIEW=false
fi
$SPACK -e . config add "view:${G4VG_SPACK_VIEW}"

# Configure C++ standard
if [ -n "${CXXSTD}" ]; then
  log info "Setting cxxstd preference to ${CXXSTD}"
  $SPACK -e . config add "packages:all:prefer:[cxxstd=${CXXSTD}]"
else
  log warning "no cxxstd preference: CXXSTD not set"
fi

if [ $# -ne 0 ] ; then
  log info "Adding additional packages: $*"
  $SPACK -e . add "$@"
fi

# Add the spack ref so that updating spack will reconcretize
cat >> spack.yaml <<EOF
# spack: $(git -C "${SPACK_ROOT}" log -1 --pretty=%H HEAD)
# packages: $(git -C "${SPACK_PACKAGES_ROOT}" log -1 --pretty=%H HEAD)
EOF
