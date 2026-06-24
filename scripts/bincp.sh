#!/bin/bash

TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

MA=$SCRIPTDIR/mdlattr.sh
BT="besmtool dump"
BINEXESUFFIX=.bbex

source $SCRIPTDIR/util.sh

source $ETCDIR/mdldisk

dstdir=$TOPDIR/src/binexe

eval set -- $(getopt -n $progname -o "-d:t:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-d) shift ; mdldisk=$1 ; shift ;;
	-t) shift ; dstdir=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 0 ] ; then
    _err "Unexpected command line arguments: $params"
fi

#set -x
binexes=$($MA -a fileType =binary mdlName)

for binexe in $binexes; do
    eval $($MA -s -a mdlName =$binexe haveSrc mdlZone mdlSize)
    if [ "$haveSrc" = "y" ]; then
	continue
    fi

    $BT $mdldisk --start=0$mdlZone --length=0$mdlSize --to-file=$dstdir/$binexe$BINEXESUFFIX
done
