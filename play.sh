#!/bin/sh
# The same as build/FinalInvoice.x86_64, shorter to type.
# ./play.sh test = straight into the next test of the list, ./play.sh test=guns-sweep = into that one
case "$1" in test|test=*) set -- -- "$@" ;; esac
exec "$(dirname "$(readlink -f "$0")")/build/FinalInvoice.x86_64" "$@"
