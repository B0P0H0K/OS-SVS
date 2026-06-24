#!/bin/bash
progname=$(basename $0)
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

trash=
csvfile=$ETCDIR/modules.csv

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

sflag=0
qflag=0
searchAttr=mdlName
first_match=0

eval set -- $(getopt -n $progname -o "-qsa:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-a) shift ; searchAttr=$1 ; shift ;;
	-q) qflag=1 ; shift ;;
	-s) sflag=1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -eq 0 ] ; then
    _err "Must specify a search pattern"
fi

search_pattern=${params[0]}
attrs=${params[@]:1}

if [[ $search_pattern =~ ^=(.*) ]]; then
    search_pattern=\^${BASH_REMATCH[1]}\$
    first_match=1
fi

. $SCRIPTDIR/mdlcsv.sh

mdlcsv_read $csvfile

found=0
for ((i = 0; i < $_nmodules; ++i)); do
    avar="attrs$i"
    eval var=$avar[$searchAttr]
    eval curname=\${$var}
    if [[ "$curname" =~ $search_pattern ]]; then
	for attr in $attrs; do
	    if [ $sflag -eq 1 ]; then
		pref="$attr="
	    else
		pref=""
	    fi
	    eval var=$avar[$attr]
	    eval echo $pref\${$var}
	done
	(( ++found ))
	if [ $first_match -eq 1 ]; then
	    break
	fi
    fi
done

if [ $found -eq 0 ]; then
    if [ $qflag -eq 0 ]; then
	echo "Not Found." >&2
    fi
    exit 1
fi
