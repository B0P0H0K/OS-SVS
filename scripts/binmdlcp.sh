#!/bin/bash

TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

MA=$SCRIPTDIR/mdlattr.sh
BT="besmtool dump"
BINMDLSUFFIX=.bbo

source $SCRIPTDIR/util.sh

source $ETCDIR/mdldisk

dstdir=$TOPDIR/src/binmdl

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
modules=$($MA -a haveSrc =n mdlName)

for module in $modules; do
    eval $($MA -s -a mdlName =$module fileType mdlZone mdlSize)
    if [ "$fileType" != "module" ]; then
	continue
    fi

    $BT $mdldisk --start=0$mdlZone --length=0$mdlSize --to-file=$dstdir/$module$BINMDLSUFFIX
done
