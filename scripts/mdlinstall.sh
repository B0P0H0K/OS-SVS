#!/bin/bash

TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

MA=$SCRIPTDIR/mdlattr.sh
BT="besmtool write"
EXESUFFIX=.bex
MDLSUFFIX=.bo

source $SCRIPTDIR/util.sh

source $ETCDIR/mdldisk

eval set -- $(getopt -n $progname -o "-d:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-d) shift ; target_mdl_disk=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -eq 0 ] ; then
    _err "No source files specified"
fi

if [ -z "$target_mdl_disk" ]; then
    _err "No destination disk specified."
fi

#set -x
for src in $params; do
    mdlname=$(basename $src $MDLSUFFIX)
    mdlname=$(basename $mdlname $EXESUFFIX)

    # It looks like besmtool exits with a 0 status even if
    # the source file can not be had, so need to help here
    if [ ! -r $src ]; then
	_err "Cannot access $src."
    fi

    eval $($MA -s -a mdlName =$mdlname mdlZone)

    if [ -z "$mdlZone" ]; then
	_err "Unable to figure out the destination zone for \`$mdlName\'"
    fi

    $BT $target_mdl_disk --start=0$mdlZone --from-file="$src"
done
