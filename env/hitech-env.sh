#!/bin/bash
# ==============================================================================
# HI-TECH Z80 C Compiler - Environment Setup Script
# ==============================================================================
#
# This script sets up the environment for using the HI-TECH Z80 C Compiler.
#
# Usage:
#   source /usr/local/hitech/hitech-env.sh
#
# Or add to your ~/.bashrc:
#   [ -f /usr/local/hitech/hitech-env.sh ] && source /usr/local/hitech/hitech-env.sh
#
# ==============================================================================

# Detect HITECH installation directory
# (This script should be in $HITECH/)
if [ -n "${BASH_SOURCE[0]}" ]; then
    _HITECH_ENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
    _HITECH_ENV_DIR="$(cd "$(dirname "$0")" && pwd)"
fi

# Set environment variables
export HITECH="${HITECH:-$_HITECH_ENV_DIR}"
export HITBIN="$HITECH/bin"
export HITLIB="$HITECH/lib"
export HITINC="$HITECH/include"

# Add to PATH (avoid duplicates)
case ":$PATH:" in
    *":$HITBIN:"*)
        # Already in PATH
        ;;
    *)
        export PATH="$HITBIN:$PATH"
        ;;
esac

# DOSBox configuration for wrappers (if using wrappers)
export HITECH_DOS="$HITECH/dos"

# Cleanup temporary variable
unset _HITECH_ENV_DIR

# Print confirmation
echo "HI-TECH Z80 C Compiler environment loaded."
echo "  HITECH=$HITECH"
echo "  HITBIN=$HITBIN"
echo ""
echo "Available commands: zc, cpp, p1, cgen, optim, zas, link, objtohex, libr, cref"
