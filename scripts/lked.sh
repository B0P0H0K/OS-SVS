#!/bin/bash
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc
MA=$SCRIPTDIR/mdlattr.sh

. $SCRIPTDIR/util.sh
. $ETCDIR/mdldisk

EMU="dispak --native"

pkgtxt="шифр 419999^
АЦП 3^ВХО 1^ОЗУ 32^ВРЕ 200^ТРА 50^ЛЕН 42(@mdldisk)^
ЛЕН 43(@bootdisk-ЗП)^
Е
В1
К 00 010 0013 00 050 0112
К 00 010 0014 00 050 0112
К 00 070 0015
К 00 070 0016
К 00 070 0017
К 00 070 0020
К 06 24 00004 00 30 64001
В 13
С 0000 0000 0042 0000
С 0000 0000 0043 0000
С 0011 3500 0042 0004
С 0010 0100 0042 0001
С 0010 3400 0042 0003
С 0010 3200 0042 1167
В 12000 БКОНЕЦ ЕКОНЕЦ"

eval set -- $(getopt -n $progname -o "-b:m:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-b) shift ; boot_mdl_disk=$1 ; shift ;;
	-m) shift ; target_mdl_disk=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 0 ] ; then
    _err "Extra arguments specified: ${params[@]}"
fi

_mktemp pkg

echo -n $pkgtxt | sed -e s/@mdldisk/$target_mdl_disk/ -e s/@bootdisk/$target_boot_disk/ > $pkg

$EMU $pkg
