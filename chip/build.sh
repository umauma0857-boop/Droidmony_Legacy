#!/bin/sh
# The security chip as software: HUKS' key engine, PIN storage and user authentication, from OpenHarmony's public sources (chip/fetch.sh). Output build/chip/*.so. Needs Docker.
# It is linked against empty libraries that only have the names of HarmonyOS' own (chip/names.sh)
set -e; cd "$(dirname "$0")/.."; . tools/env.sh; sh chip/names.sh build/o/firmware
[ -d build/chip/src/libcxx ] || bash chip/fetch.sh
docker build -q -t droidmony-chip chip > /dev/null
docker run --rm -v "$PWD:/src" -v "$PWD/build/o/firmware:/firmware:ro" -w /src droidmony-chip sh -c 'sh chip/gen.sh && sh chip/build_huks.sh && sh chip/build_auth.sh user_auth && sh chip/build_auth.sh user_auth40 && sh chip/build_auth.sh pin_auth'
