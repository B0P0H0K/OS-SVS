#!/bin/bash
#set -x
progname=$(basename $0)
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

MDLATTR=$SCRIPTDIR/mdlattr.sh
CAT=$SCRIPTDIR/arap-cat.sh

if [ $# -ne 1 ]; then
    echo Usage: $progname '<dest-dir>'
    exit 1
fi

tgtdir="$1"

if [ ! -d "$tgtdir" ]; then
    echo $progname: No destination directory $tgtdir
    exit 1
fi

srcs=$($MDLATTR -q -a haveSrc =y srcName)

for src in $srcs; do
    eval $($MDLATTR -q -s -a srcName =$src mdlName)
    dst=$tgtdir/$mdlName.bemsh
    echo -n "$src -> $dst: "
    $CAT $src > $dst
    echo done.
done
