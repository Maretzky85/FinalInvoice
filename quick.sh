#!/bin/sh
exec godot --path "$(dirname "$(readlink -f "$0")")" res://tools/quick.tscn -- "$@"
