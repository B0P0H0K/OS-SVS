#!/bin/bash
EMU=dispak

progname=$(basename $0)

declare -a params
trash=
label=
disk=2113
flst=
inpidx=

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
раап;
э;
ф %LABEL;
"

dia=";
;
0-0^печмак;
1;
"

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

eval set -- $(getopt -n $progname -o "-d:l:o:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-d) shift ; disk=$1 ; shift ;;
	-l) shift ; label=$1 ; shift ;;
	-o) shift ; flst=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 1 ] ; then
    _err "Must specify 1 module name"
fi

module=${params[0]}

if [ -z "$label" ]; then
    label=.$module
fi

if [ -z "$flst" ]; then
    flst=$module.lst
fi

_mktemp fritm
_mktemp oritm

echo -n "$pro$dia$epi" | sed -e s/%DISK/$disk/g -e s/%LABEL/$label/g > $fritm
$EMU $fritm > $oritm 2>&1

pat="^[[:space:]]+([0-7]{3}):ПРОГР"
pat1="^[[:space:]]+МЕТКА НЕ НАЙДЕНА"
while IFS='' read line; do
    if [[ $line =~ $pat1 ]]; then
	_err "Label $label not found."
    fi
    if [[ $line =~ АВВД[[:space:]]+НПК ]]; then
	inpidx=
	break
    fi
    if [[ $line =~ $pat ]]; then
	inpidx=${BASH_REMATCH[1]}
    fi
done < $oritm

if [ -z "$inpidx" ]; then
    cat $oritm
    _err "Assembly task submission failed"
fi

_mktemp fout

$EMU $inpidx > $fout 2>&1

nerr=
pat="^ЧИСЛО ОШИБОК=([[:digit:]]+)"
while IFS='' read line; do
    if [[ $line =~ $pat ]]; then
	nerr=$(( ${BASH_REMATCH[1]} ))
    fi
done < $fout

ferr="$flst.err"

if [ -z "$nerr" ]; then
    cp $fout $ferr
    _err "Assembly has failed. See output in $ferr"
elif [ $nerr -gt 0 ]; then
    cp $fout $ferr
    _err "$nerr assembly errors detected. See output in $ferr"
fi

sed 0,/МАКРОМАШИНА/d $fout > $flst

exit 0
