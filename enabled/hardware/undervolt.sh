#!/usr/bin/env bash
smu=/sys/kernel/ryzen_smu_drv

# 20 zero bytes for the unused arguments
zeros=$(printf '\\x00%.0s' {1..20})

for core in {0..7}; do
    printf -v id '\\x%02x' $((core << 4))

    # arg1 = (core << 20) | (-30 & 0xFFFF), little-endian
    printf "\xe2\xff$id\x00$zeros" > "$smu/smu_args"
    printf '\x35\x00\x00\x00' > "$smu/mp1_smu_cmd"

    status=$(od -An -tu4 -N4 "$smu/mp1_smu_cmd" | tr -d ' ')
    if [[ $status != 1 ]]; then
        echo "Core $core failed (SMU status $status)" >&2
        exit 1
    fi
done