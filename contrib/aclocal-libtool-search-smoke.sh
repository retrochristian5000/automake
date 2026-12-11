#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Generate a real Libtool macro bundle and exercise aclocal discovery.
set -eu
aclocal=$1
autoconf=$2
autom4te=$3
libtoolize=$4
fixture=$(mktemp -d "${TMPDIR:-/tmp}/aclocal-libtool.XXXXXXXX")
trap 'rm -rf "$fixture"' 0
mkdir -p "$fixture/project" "$fixture/empty" "$fixture/trace's tools"
ln -s "$autom4te" "$fixture/trace's tools/autom4te"
cd "$fixture/project"
mkdir m4
cat > configure.ac <<'EOF'
AC_INIT([libtool-search], [1])
AC_CONFIG_MACRO_DIRS([m4])
AM_INIT_AUTOMAKE([foreign])
AC_PROG_CC
LT_INIT
AC_OUTPUT
EOF
unset LIBTOOL LIBTOOLIZE_OPTIONS _lt_pkgdatadir ACLOCAL_PATH
ACLOCAL="$aclocal" AUTOM4TE="$autom4te" "$libtoolize" --copy --force > libtoolize.log
for macro in libtool ltoptions ltsugar ltversion 'lt~obsolete'; do
    test -f "m4/$macro.m4"
done
mv m4 "$fixture/libtool's macros"
mkdir m4
cp -R "$fixture/libtool's macros" "$fixture/ordinary macros"
for mode in ordinary quoted-macros quoted-tool; do
    case "$mode" in
        ordinary) dir="$fixture/ordinary macros"; trace=$autom4te ;;
        quoted-macros) dir="$fixture/libtool's macros"; trace=$autom4te ;;
        quoted-tool) dir="$fixture/libtool's macros"; trace="$fixture/trace's tools/autom4te" ;;
    esac
    ACLOCAL_PATH="$dir" AUTOM4TE="$trace" \
        "$aclocal" --force --system-acdir="$fixture/empty"
    grep -F 'AC_DEFUN([LT_INIT],' aclocal.m4 >/dev/null
    "$autoconf"
    /bin/sh -n configure
    printf 'PASS: %s\n' "$mode"
done
printf '%s\n' 'PASS: selected GNU Libtool macros and generated configure'
