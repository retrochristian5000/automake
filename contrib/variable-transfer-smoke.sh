#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Verify Makefile variable handoff with real configure and make invocations.
set -eu
automake=$1
aclocal=$2
autoconf=$3
make=$4
fixture=$(mktemp -d "${TMPDIR:-/tmp}/automake-vardef.XXXXXXXX")
trap 'rm -rf "$fixture"' 0
cd "$fixture"
mkdir sub
cat > configure.ac <<'EOF'
AC_INIT([vardef-transfer], [1])
AM_INIT_AUTOMAKE([foreign])
AC_ARG_ENABLE([alternate], [], [], [enable_alternate=no])
AM_CONDITIONAL([ALTERNATE], [test "x$enable_alternate" = xyes])
AC_SUBST([WHP_CONFIG_VALUE], [0])
AC_CONFIG_FILES([Makefile sub/Makefile])
AC_OUTPUT
EOF
cat > Makefile.am <<'EOF'
SUBDIRS = sub
ZERO = 0
ZERO += 1
EMPTY =
EMPTY += 1
ORDINARY = x
ORDINARY += y
if ALTERNATE
BRANCH = 0
else
BRANCH = 2
endif
BRANCH += 3
CONDITIONAL = 0
if ALTERNATE
CONDITIONAL += 4
endif
WHP_CONFIG_VALUE += 5
print-values:
	@printf '%s\n' 'zero=$(ZERO)' 'empty=$(EMPTY)' 'ordinary=$(ORDINARY)' 'branch=$(BRANCH)' 'conditional=$(CONDITIONAL)' 'config=$(WHP_CONFIG_VALUE)'
EOF
cat > sub/Makefile.am <<'EOF'
ZERO = 0
ZERO += 9
print-values:
	@printf '%s\n' 'sub=$(ZERO)' 'config=$(WHP_CONFIG_VALUE)'
EOF
"$aclocal"
"$automake" --add-missing --copy
"$autoconf"
for mode in no yes; do
    mkdir "build-$mode"
    (
        cd "build-$mode"
        ../configure --enable-alternate="$mode" > configure.log
        "$make" -s print-values > values
        (cd sub && "$make" -s print-values) >> values
        # Ignore the harmless trailing space of an inactive conditional append.
        sed 's/[[:blank:]]*$//' values > normalized
        cat normalized
        branch='2 3'; conditional=0
        if [ "$mode" = yes ]; then branch='0 3'; conditional='0 4'; fi
        printf '%s\n' 'zero=0 1' 'empty=1' 'ordinary=x y' "branch=$branch" "conditional=$conditional" 'config=0 5' 'sub=0 9' 'config=0' > expected
        diff -u expected normalized
    )
done
printf '%s\n' 'PASS: Makefile variable transfer in both conditional configurations'
