#!/usr/bin/env bash
# README | Molecular junction transport tools
#
# Platform: Linux x86-64 (e.g. Ubuntu) with Bash.
# Keep env.sh and the software/ directory together.
#
# Programs
#   dynavib   Generates the spectra used as input for the transport 
#             calculations.
#   AREtrans  Calculates current and differential conductance using an
#             analytical solution of the steady-state rate equations.
#   REtrans   Calculates current and differential conductance using the
#             rate-equation method.
#
# Setup
#   dynavib requires Intel oneAPI. This script looks for setvars.sh under
#   /opt/intel/oneapi and then ~/intel/oneapi. For a custom installation
#   or a versioned oneapi-vars.sh, set the path before loading env.sh:
#       export ONEAPI_SETUP="/path/to/oneapi-vars.sh"
#
#   From the directory containing env.sh, load the tools into this shell:
#       source ./env.sh
#   From a calculation directory, use the path to the script instead:
#       source /path/to/env.sh
#   Check the commands and run AREtrans with a prepared input file:
#       type AREtrans dynavib REtrans
#       AREtrans input.inp
#
#   The dynavib command forwards all arguments to dynavib-1.35.exe.
#   Despite their suffixes, these are Linux executables.
#   Loading this script automatically adds owner execute permission (u+x)
#   to any of the three binaries you own that you cannot already execute.
#   Group and other permissions are unchanged.

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    printf 'Load this script in Bash with: source "%s"\n' "$0" >&2
    exit 1
fi

_load_transport_tools() {
    local root file dir
    root=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")/software" && pwd -P) || return 1

    # Validate the whole installation before changing PATH.
    for file in AREtrans/AREtrans dynavib/dynavib-1.35.exe dynavib/dynavib-1.35-ExtendedGrid.exe REtrans/REtrans; do
        if [[ ! -f "$root/$file" ]]; then
            printf 'env.sh: file missing or inaccessible: %s\n' "$root/$file" >&2
            printf 'Check the upload and filename: ls -lb %q\n' "$root/${file%/*}" >&2
            return 1
        fi
        if [[ ! -x "$root/$file" ]]; then
            if [[ ! -O "$root/$file" ]]; then
                printf 'env.sh: ask the owner to grant execute access to %s\n' "$root/$file" >&2
                return 1
            fi
            if ! chmod u+x -- "$root/$file"; then
                printf 'env.sh: failed to grant execute permission to %s\n' "$root/$file" >&2
                return 1
            fi
            if [[ ! -x "$root/$file" ]]; then
                printf 'env.sh: still cannot execute %s after chmod u+x\n' "$root/$file" >&2
                printf 'Check for a noexec mount: findmnt -T %q\n' "$root/$file" >&2
                return 1
            fi
        fi
    done

    for dir in "$root/REtrans" "$root/dynavib" "$root/AREtrans"; do
        case ":${PATH}:" in
            *":$dir:"*) ;;
            *) PATH="$dir:$PATH" ;;
        esac
    done
    export PATH
}

if ! _load_transport_tools; then
    unset -f _load_transport_tools
    return 1
fi
unset -f _load_transport_tools

# Initialize Intel runtime libraries once per shell for dynavib.
_load_dynavib_oneapi() {
    local setup="${ONEAPI_SETUP:-/opt/intel/oneapi/setvars.sh}"
    if [[ ${SETVARS_COMPLETED:-0} == 1 || ${_dynavib_oneapi_ready:-0} == 1 ]]; then
        return 0
    fi
    if [[ -z ${ONEAPI_SETUP:-} && ! -r "$setup" ]]; then
        setup="$HOME/intel/oneapi/setvars.sh"
    fi
    if [[ ! -f "$setup" || ! -r "$setup" ]]; then
        printf 'env.sh: dynavib requires Intel oneAPI. Set ONEAPI_SETUP to the setup script and source env.sh again.\n' >&2
        return 1
    fi
    if ! source "$setup"; then
        printf 'env.sh: oneAPI initialization failed: %s\n' "$setup" >&2
        return 1
    fi
    _dynavib_oneapi_ready=1
}

# Keep the transport commands available even if oneAPI is missing.
_load_dynavib_oneapi || :
unset -f _load_dynavib_oneapi

dynavib() {
    command dynavib-1.35.exe "$@"
}

dynavib-extendedgrid() {
    command dynavib-1.35-ExtendedGrid.exe "$@"
}

