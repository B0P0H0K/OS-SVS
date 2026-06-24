#!/bin/bash
#set -x
progname=$(basename $0)
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

EMU=dispak
declare -a params
trash=

pro="шифр 419999^
озу 20^
вре 220^
вхо 70000^
е
в 70000
к 00 110 0011 00 050 0131
к 00 26 70002 00 074 0000
к 00 110 0011 15 24 40000
к 00 050 0121
к 00 170 0012
к 00 170 0013
к 00 170 0014
к 00 170 0015
к 00 30 00001
с 5577 0000 0022 0123
с 0010 0000 0055 0731
с 0010 0100 0055 0732
с 0010 0200 0055 0733
с 0010 0300 0055 0734
б00000;
в 64000
а1
ритм;
%DISK;
"

dia=

epi="кнц;
кнц;
_$
еконец"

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

eval set -- $(getopt -n $progname -o "-d:o:r:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-d) shift ; mdldisk=$1 ; shift ;;
	-o) shift ; flst=$1 ; shift ;;
	-r) shift ; dia="$1" ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 0 ] ; then
    _err "Unexpected command line arguments: $params"
fi

if [ -z "$flst" ]; then
    flst=ritm.out
fi

_mktemp fritm

if [ -z "$dia" ]; then
    while IFS='' read -p "РИТМ-" line; do
	dia="$dia$line;"
    done
fi

echo -n "$pro$dia$epi" | sed -e s/%DISK/$mdldisk/g > $fritm
$EMU $fritm | sed 0,/^РАБОТА-/d > $flst 2>&1

exit 0
