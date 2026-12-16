#!/bin/bash

# Activate the conda environment
source /opt/conda/etc/profile.d/conda.sh
conda activate x-heep

# Functions to initialize SW build environment
# NOTE: we don't use aliases as they would not be picked up by the non-interactive
#       shell used by GitHub CI.
init_gcc() {
    export COMPILER=gcc
    export COMPILER_PREFIX=riscv32-unknown-
    export ARCH=rv32imc_zicsr
}

init_clang() {
    export COMPILER=clang
    export COMPILER_PREFIX=riscv32-unknown-
    export ARCH=rv32imc_zicsr
}

init_corev() {
    export COMPILER=gcc
    export COMPILER_PREFIX=riscv32-corev-
    export ARCH=rv32imc_zicsr_zifencei_xcvhwlp_xcvmem_xcvmac_xcvbi_xcvalu_xcvsimd_xcvbitmanip
}

# Default to GCC toolchain
init_gcc

# Update PATH to include installed tools
export PATH=$TOOL_PATH:$PATH

# Enable Vivado only when its host installation was explicitly mounted.
if [ -n "${VIVADO_ROOT:-}" ]; then
    if [ ! -r "$VIVADO_ROOT/settings64.sh" ]; then
        printf 'Cannot read Vivado settings: %s/settings64.sh\n' "$VIVADO_ROOT" >&2
        return 1
    fi
    source "$VIVADO_ROOT/settings64.sh"

    # Vitis adds a directory named python to PATH; keep Conda's interpreter first.
    export PATH="$CONDA_PREFIX/bin:$PATH"

    # Preload system libudev to avoid Vivado host-information allocator crashes.
    case ":${LD_PRELOAD:-}:" in
        *:/lib/x86_64-linux-gnu/libudev.so.1:*) ;;
        *) export LD_PRELOAD="/lib/x86_64-linux-gnu/libudev.so.1${LD_PRELOAD:+:$LD_PRELOAD}" ;;
    esac
fi
