#!/bin/sh
# The same as build/FinalInvoice.x86_64, shorter to type.
exec "$(dirname "$(readlink -f "$0")")/build/FinalInvoice.x86_64" "$@"
