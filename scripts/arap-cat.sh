#!/bin/bash
#set -x
progname=$(basename $0)
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

BLST=$SCRIPTDIR/blst.sh

_err () {
    echo -e "$progname(${BASH_LINENO[0]}): $@" >&2
    exit 1
}

_cleanup () {
    if [ -n "$trash" ]; then
	rm -rf $trash
    fi
}

_mktemp () {
    local name

    name=$(mktemp -p .)
    printf -v $1 %s $name
    trash="$trash $name"
}

trap _cleanup 0
trap "exit 2" 1 2 3 15
set -e

source $ETCDIR/mdldisk

eval set -- $(getopt -n $progname -o "-d:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-d) shift ; mdldisk=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -eq 0 ] ; then
    _err "ARAP name(s) not specified."
fi

_mktemp rawfile

for name in ${params[@]}; do
    $BLST -d $mdldisk -o $rawfile -r "РААП;$name;1;"
    if grep -q "НЕТ ПРОГР" $rawfile; then
	_err $name: no such file in the archive.
    fi
    sed -E -n '/^ *[0-9]*\) /s/^ *[0-9]*\) //p' $rawfile
done
