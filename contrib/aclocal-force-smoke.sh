#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# Exercise installed aclocal with a real autom4te, observing force propagation.
set -eu
aclocal=$1
real_autom4te=$2
fixture=$(mktemp -d "${TMPDIR:-/tmp}/aclocal-force.XXXXXXXX")
trap 'rm -rf "$fixture"' 0
export WHP_TEST_AUTOM4TE="$real_autom4te" WHP_TEST_TRACE_LOG="$fixture/trace.log"
cd "$fixture"
mkdir m4
cat > trace-wrapper <<'EOF'
#!/bin/sh
force=no
for arg do
    case "$arg" in --force|-f) force=yes;; esac
done
printf '%s\n' "$force" >> "$WHP_TEST_TRACE_LOG"
exec "$WHP_TEST_AUTOM4TE" "$@"
EOF
chmod +x trace-wrapper
export AUTOM4TE="$fixture/trace-wrapper"
cat > configure.ac <<'EOF'
AC_INIT([cache-fixture], [1])
AC_CONFIG_MACRO_DIRS([m4])
AM_INIT_AUTOMAKE([foreign])
WHP_TEST_MACRO
AC_OUTPUT
EOF
printf '%s\n' 'AC_DEFUN([WHP_TEST_MACRO], [AC_MSG_NOTICE([fixture])])' > m4/fixture.m4
"$aclocal" -I m4
grep -F 'm4_include([m4/fixture.m4])' aclocal.m4 >/dev/null
[ -s "$WHP_TEST_TRACE_LOG" ]
if grep -Fx yes "$WHP_TEST_TRACE_LOG"; then exit 1; fi
: > "$WHP_TEST_TRACE_LOG"
"$aclocal" --force -I m4
grep -F 'm4_include([m4/fixture.m4])' aclocal.m4 >/dev/null
[ -s "$WHP_TEST_TRACE_LOG" ]
if grep -Fx no "$WHP_TEST_TRACE_LOG"; then exit 1; fi
printf '%s\n' 'PASS: normal and forced aclocal tracing'
