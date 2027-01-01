#!/bin/sh
# Runs inside the container (chip/build.sh): PIN storage and user authentication as software (OpenHarmony drivers_peripheral), in place of the vendor libraries that call the secure world.
# usage: build_auth.sh user_auth|user_auth40|pin_auth
# HarmonyOS 7 loads user authentication 4.1. HarmonyOS 6 loads 4.0, whose interface is the same without the two later calls.
cd /src; V=4.1; K=$1; [ "$1" != user_auth40 ] || { K=user_auth; V=4.0; }; T=build/chip/src; P=$T/drivers_peripheral/$K/hdi_service; O=/tmp/$1; mkdir -p $O; rm -f $O/*.o $O/*.err
if [ "$V" = 4.0 ]; then P=/tmp/user_auth40; rm -rf $P; cp -a $T/drivers_peripheral/user_auth/hdi_service $P
  find $P -type f \( -name '*.h' -o -name '*.cpp' \) -exec sed -i 's/v4_1/v4_0/g; s/V4_1/V4_0/g' {} +
  sed -i '/HdiAuthParamExt/d; /HdiEnrollParamExt/d' $P/interface/user_auth_hdi.h
  python3 - << 'PY'
from pathlib import Path
p = Path("/tmp/user_auth40/service/user_auth_interface_service.cpp")
s = p.read_text()
s = s.replace("HdiAuthParamExt", "HdiAuthParam").replace("HdiEnrollParamExt", "HdiEnrollParam")
# the later interface adds two calls; HarmonyOS 6 never makes them
for name in ("BeginAuthenticationExt", "BeginEnrollmentExt"):
    i = s.find("int32_t UserAuthInterfaceService::" + name)
    if i < 0: raise SystemExit("missing " + name)
    j = s.find("\nint32_t ", i + 1)
    s = s[:i] + s[j+1:]
old = """int32_t UserAuthInterfaceService::BeginAuthentication(uint64_t contextId, const HdiAuthParam &param,
    std::vector<HdiScheduleInfo> &infos)
{
    IAM_LOGI("start");
    HdiAuthParam paramExt = {"""
# after the type rename the wrapper still builds an extended parameter; pass the plain one through
import re
s = re.sub(r"int32_t UserAuthInterfaceService::BeginAuthentication\(uint64_t contextId, const HdiAuthParam &param,\n    std::vector<HdiScheduleInfo> &infos\)\n\{\n    IAM_LOGI\(\"start\"\);\n    HdiAuthParam paramExt = \{.*?\n    return BeginAuthenticationInner\(contextId, paramExt, infos\);\n\}",
           'int32_t UserAuthInterfaceService::BeginAuthentication(uint64_t contextId, const HdiAuthParam &param,\n    std::vector<HdiScheduleInfo> &infos)\n{\n    IAM_LOGI("start");\n    return BeginAuthenticationInner(contextId, param, infos);\n}', s, count=1, flags=re.S)
s = re.sub(r"int32_t UserAuthInterfaceService::BeginEnrollment\(\n    const std::vector<uint8_t> &authToken, const HdiEnrollParam &param, HdiScheduleInfo &info\)\n\{\n    IAM_LOGI\(\"start\"\);\n    HdiEnrollParam paramExt = \{.*?\n    return BeginEnrollmentInner\(authToken, paramExt, info\);\n\}",
           'int32_t UserAuthInterfaceService::BeginEnrollment(\n    const std::vector<uint8_t> &authToken, const HdiEnrollParam &param, HdiScheduleInfo &info)\n{\n    IAM_LOGI("start");\n    return BeginEnrollmentInner(authToken, param, info);\n}', s, count=1, flags=re.S)
if "BeginAuthenticationInner(contextId, param, infos)" not in s or "BeginEnrollmentInner(authToken, param, info)" not in s:
    raise SystemExit("the 4.0 wrappers were not rewritten")
p.write_text(s)
PY
fi
CF="--target=aarch64-linux-ohos -march=armv8-a -mno-outline-atomics -O2 -fPIC -fno-stack-protector -ffunction-sections -fdata-sections -w -Wno-c++11-narrowing -include chip/inc/hdf_types.h -DOPENSSL_SUPPRESS_DEPRECATED"
INC="-Ichip/inc -I$T/third_party_bounds_checking_function/include -I$T/hiviewdfx_hilog/interfaces/native/innerkits/include -I$T/commonlibrary_c_utils/base/include -I$T/drivers_hdf_core/interfaces/inner_api/hdi -I$T/drivers_hdf_core/interfaces/inner_api/utils -I$T/drivers_hdf_core/interfaces/inner_api/osal/shared -Ibuild/chip/gen -Ibuild/chip/gen/$K"
for d in $(find $P $T/drivers_peripheral/$K/common -name '*.h' | xargs -n1 dirname | sort -u); do INC="$INC -I$d"; done
CXX="-nostdinc++ -isystem build/chip/libcxx-inc -isystem $T/libcxx/include -std=c++17 -D_LIBCPP_HAS_NO_VENDOR_AVAILABILITY_ANNOTATIONS -D_LIBCPP_DISABLE_AVAILABILITY"
S="$(find $P -name '*.c' -o -name '*.cpp' | grep -v 'driver.cpp\|token_key.c') $(ls chip/${K}_*.c 2>/dev/null)"
export CF INC O CXX; echo $S | tr ' ' '\n' | xargs -P 12 -I{} sh -c 'b=$(basename {} | tr . _); case {} in *.cpp) X="$CXX"; C=clang++;; *) X=; C=clang;; esac; $C $CF $X -isystem /usr/include $INC -c {} -o $O/$b.o 2>$O/$b.err || { echo "FAIL {}"; grep -m3 error $O/$b.err; }'
printf 'static const char n[]="N4OHOS7RefBaseE"; extern void*_ZTVN10__cxxabiv117__class_type_infoE[]; __attribute__((visibility("hidden"))) const void*_ZTIN4OHOS7RefBaseE[2]={(void*)(_ZTVN10__cxxabiv117__class_type_infoE+2),n};\n' > $O/ti.c; clang $CF -c $O/ti.c -o $O/ti.o # the system's libutils has no type information
L=/firmware; D=build/chip; case $1 in user_auth) N=libuser_auth_interface_service_4.1.z.so; G=UserAuthInterfaceImplGetInstance;; user_auth40) N=libuser_auth_interface_service_4.0.z.so; G=UserAuthInterfaceImplGetInstance;; *) N=libpin_auth_interface_service_3.0.z.so; G=PinAuthInterfaceImplGetInstance;; esac
echo "{ global: $G; local: *; };" > $O/ver
ld.lld -shared -soname $N --version-script $O/ver --gc-sections --eh-frame-hdr --no-undefined --allow-shlib-undefined -z max-page-size=4096 $O/*.o $X $L/libcrypto_openssl.z.so $L/libsec_shared.z.so $L/libutils.z.so $L/libc++.so $L/libbegetutil.z.so $L/libhilog.so $L/ld-musl-aarch64.so.1 -o $O/$N 2>&1 | grep -E 'error|undefined' | sort | uniq -c | sort -rn | head -30; ls -la $O/$N && cp $O/$N $D/$N
