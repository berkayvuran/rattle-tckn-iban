#!/bin/bash
# Runs one function of rattle/bootstrap/steps.sh or ci/resumable.sh. Run it in rattle/.
# Usage: in-steps.sh FUNCTION ARGUMENT...
set -euo pipefail
here_ci=$(dirname "$(realpath "$0")")
source bootstrap/steps.sh
source "$here_ci/resumable.sh"
"$@"
