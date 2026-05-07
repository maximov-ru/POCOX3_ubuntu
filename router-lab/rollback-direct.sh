#!/bin/sh
set -eu

RUN=/run/pocox3-router
BASE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if [ -f "$RUN/confirmed" ]; then
    exit 0
fi

"$BASE/stop-direct.sh" quiet
