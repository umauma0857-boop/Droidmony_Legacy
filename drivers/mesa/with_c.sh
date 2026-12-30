#!/bin/sh
# with_c.sh: Mesa's drivers call qsort_r, which HarmonyOS 6's C library does not have. A small library supplies it, and the drivers are told to load that library.
set -e; cd "$(dirname "$0")/../.."; . tools/env.sh; need "the headers" "$SYSROOT/include"
O=build; S=$SYSROOT; mkdir -p $O/vendor/lib64
mkdir -p $O/o/drivers; clang -target aarch64-linux-musl -nostdinc -isystem $S/cl -isystem $S/include -O2 -fPIC -fno-stack-protector -c drivers/mesa/qsort_r.c -o $O/o/drivers/qsort_r.o; $LINK -shared -soname libmsh_c.so -z max-page-size=16384 $O/o/drivers/qsort_r.o -o $O/vendor/lib64/libmsh_c.so
need_c() { f=$1; [ -f "$f" ] || return 0; llvm-nm -D --undefined-only "$f" | grep -q ' qsort_r$' || return 0; patchelf --print-needed "$f" | grep -qx libmsh_c.so || patchelf --add-needed libmsh_c.so "$f"; }
need_c $O/vulkan.tu.so; need_c $O/vulkan.mali.so
for f in $O/gles/libgallium*.so; do need_c "$f"; done
