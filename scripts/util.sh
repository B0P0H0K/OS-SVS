#!/bin/bash
DISKDIR=$HOME/.besm6
STARTDISK=1000
progname=$(basename $0)
trash=

STDERR () {
    cat - >&2
}

_err () {
    echo -e "$progname(${BASH_LINENO[0]}): $@" | STDERR
    exit 1
}

_cleanup () {
    if [ -n "$trash" ]; then
	rm -rf $trash
	trash=
    fi
}

_mktemp () {
    local name

    name=$(mktemp -p .)
    printf -v $1 %s $name
    trash="$trash $name"
}

_mkdisk () {
    local path
    local num

    for (( num=$STARTDISK; ; ++num )); do
	path=$DISKDIR/$num
	if [ ! -e $path ]; then
	    break
	fi
    done
    echo -ne "DISK" > $path
    trash="$trash $path"
    printf -v $1 %d $num
}

trap _cleanup 0
trap "exit 2" 1 2 3 15
set -e
