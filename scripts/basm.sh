#!/bin/bash
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc
MA=$SCRIPTDIR/mdlattr.sh

. $SCRIPTDIR/util.sh

EMU="dispak --native"
BT=besmtool

cflag=0
lflag=0
mflag=0
xflag=0
fout=
writeout=
asflags=
mdlSize=0
dstSize=0
libDir=""
lstFile=""
status=1

pro="шифр 419999 зс1^
лен 43(@disk-зп)^
вхо 6000^
е
ввд\$\$\$^
"
epi="квч\$\$\$^
трн\$\$\$^@asflags@writeout
кнц\$\$\$^
_\$
В6000К000640000
К003004000
еконец"

eval set -- $(getopt -n $progname -o "-cL:lmo:" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	-c) cflag=1 ; shift ;;
	-L) shift; libDir=$1; shift;;
	-l) lflag=1 ; shift ; lstFile=$1 ;shift ;;
	-m) mflag=1 ; shift ;;
	-o) shift ; fout=$1 ; shift ;;
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 1 ] ; then
    _err "Must specify 1 input name"
fi

input=${params[0]}

case $(( cflag + mflag )) in
    0) xflag=1 ;;
    1) ;;
    *) _err "Only one of -c or -m may be specified."
esac

if [ $(( cflag + lflag )) -gt 1 ]; then
    _err "Only one of -c or -l may be specified."
fi

_mktemp pkg
_mkdisk disk

echo -n "$pro" |sed "s/@disk/$disk/" > $pkg

sed 's/$/^/' $input >> $pkg

mdlName=$(basename $input .bemsh)
mdlName=$(basename $mdlName .mcr)

eval $($SCRIPTDIR/mdlattr.sh -s -q =$mdlName mdlSize usesMacroLib binaryZone binarySize start)
if [ $xflag -eq 1 ]; then
    dstSize=$binarySize
    dstZone=$binaryZone
    wofmt="зонгп 43%04o  %04o^"
else
    dstSize=$mdlSize
    dstZone=$mdlZone
    wofmt="зонмод43%04o  %04o^"
fi

if [ $mflag -eq 1 ]; then
    writeout="зпкомп430000^"
    startZone=0
fi

if [ $cflag -eq 1 -o $xflag -eq 1 ]; then
    if [ -n "$fout" ]; then
	if [ $dstSize -eq 0 ]; then
	    _err "Output size is unknown. $fout has not been created."
	fi
	startZone=$(( 0100 ))
	printf -v writeout "$wofmt" $startZone $dstSize
    fi
fi

if [ $lflag -eq 1 ]; then
    asflags="${asflags}0-0^печмак^тпс^"
fi

if [ $cflag -eq 1 -o $xflag -eq 1 -o $lflag -eq 1 ]; then
    if [ "$usesMacroLib" = "y" ]; then
	mcrStart=0
	MACROS=$($SCRIPTDIR/mdlattr.sh -q -a fileType =macro mdlName)
	for macro in $MACROS; do
	    eval $($SCRIPTDIR/mdlattr.sh -s -q =$macro mdlSize)
	    zone=$(printf %04o\\n $mcrStart)
	    $BT write $disk --from-file=$libDir/$macro.mlib --start=$zone
	    asflags="${asflags}чткомп43$zone^"
	    (( mcrStart += mdlSize ))
	done
    fi
fi

if [ $xflag -eq 1 -a -n "$fout" ]; then
    asflags="${asflags}$(printf "наз    %05o^" 0$start)"
fi

echo -n "$epi" |sed -e "s/@writeout/$writeout/" -e "s/@asflags/$asflags/" >>$pkg
#less $pkg ; exit

_mktemp eout
set +e
$EMU $pkg > $eout 2>&1
set -e

if [ $cflag -eq 1 -o $xflag -eq 1 -o $lflag -eq 1 ]; then
    grep -Eq '^ЧИСЛО ОШИБОК=0000' $eout && status=0
    if [ $status -ne 0 ]; then
	errName=$(dirname "$fout")/$mdlName.err
	cp $eout $errName
	_err "Compilation failed. See assembler output in $errName"
    fi
    if [ $lflag -eq 0 -a -n "$fout" ]; then
	if [ $dstSize -eq 0 ]; then
	    _err "Output size is unknown. $fout has not been created."
	fi

	$BT dump $disk --start=$startZone --length=$dstSize --to-file=$fout
    fi

    if [ -n "$lstFile" ]; then
	cp $eout $lstFile
    fi

    exit $status
fi

if [ $mflag -eq 1 ]; then
    grep -Eq '^ЧИСЛО ОШИБОК +0 +КОМПИЛЯЦИЯ ЗАКОНЧЕНА' $eout && status=0
    if [ $status -ne 0 ]; then
	cat $eout | STDERR
	_err Compilation failed.
    fi
    if [ -n "$fout" ]; then
	if [ $dstSize -eq 0 ]; then
	    _err "Output size is unknown. $fout has not been created."
	fi

	$BT dump $disk --start=$startZone --length=$dstSize --to-file=$fout
    fi
    exit $status
fi

