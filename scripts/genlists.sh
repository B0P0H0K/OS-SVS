#!/bin/bash
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc
MA=$SCRIPTDIR/mdlattr.sh

. $SCRIPTDIR/util.sh

_mktemp all
_mktemp havesrc
_mktemp nosrc
_mktemp usesmacrolib
_mktemp temp
_mktemp nomacrolib
_mktemp mlib
_mktemp binary
_mktemp binsrc
_mktemp binnosrc

$MA -q -a fileType module mdlName | sort > $temp
$MA -q -a haveSrc y mdlName | sort > $havesrc
$MA -q -a usesMacroLib y mdlName | sort > $usesmacrolib
$MA -q -a fileType macro mdlName | sort > $mlib
$MA -q -a fileType binary mdlName | sort > $binary

comm -23 $temp $binary > $all

comm -12 $binary $havesrc | sort > $binsrc
comm -23 $binary $havesrc | sort > $binnosrc

comm -23 $all $havesrc | sort > $nosrc
comm -23 $havesrc $usesmacrolib | sort > $temp
comm -12 $temp $all |sort > $nomacrolib

comm -23 $havesrc $binsrc > $temp
cp $temp $havesrc

cp $usesmacrolib $temp
comm -12 $temp $all |sort > $usesmacrolib

echo "_MODULES_HAVE_SRC=$(cat $havesrc | tr \\n " ")"
echo "_MODULES_NO_SRC=$(cat $nosrc | tr \\n " ")"
echo "_MODULES_USE_MACROLIB=$(cat $usesmacrolib | tr \\n " ")"
echo "_MODULES_NO_MACROLIB=$(cat $nomacrolib | tr \\n " ")"
echo "_MACROS=$(cat $mlib | tr \\n " ")"
echo "_BINARY_SRC=$(cat $binsrc | tr \\n " ")"
echo "_BINARY_NO_SRC=$(cat $binnosrc | tr \\n " ")"
