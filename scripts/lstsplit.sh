#!/bin/bash
TOPDIR=$(dirname $BASH_SOURCE)/..
SCRIPTDIR=$TOPDIR/scripts
ETCDIR=$TOPDIR/etc

LST_SUFFIX=lst
SYM_SUFFIX=sym
XREF_SUFFIX=xref

. $SCRIPTDIR/util.sh

_chop () {
    sed -e s/^[[:space:]]*// -e s/[[:space:]]*$// <<< "$*"
}

_next_lst_line () {
    if [ $_pushed -eq 0  ]; then
	if IFS= read _line; then
	    :
	else
	    printf -v $1 %s "<EOF>"
	    return
	fi
    else
	_line="$_pushed_line"
	_pushed=0
    fi
    for (( ; ; )); do
	if IFS= read _cur_line; then
	    :
	else
	    _cur_line="<EOF>"
	fi

	if [ ${#_cur_line} -ge 61 -a "${_cur_line:60:1}" = "+" ]; then
	    _cur_line="${_cur_line:61}"
	    _line="$_line$_cur_line"
	else
	    _pushed_line="$_cur_line"
	    _pushed=1
	    break
	fi
    done

    printf -v $1 %s "$_line"
}

_lst_format () {
    local line
    local code
    local source
    local align
    local addr
    local isGen
    local label
    local opcode
    local operands
    local comment
    local commentLine
    declare -i lineNo=0
    declare -i lineSrc
    declare -i lineGen

#set -x
    echo "lineNo\`lineGen\`lineSrc\`isGen\`align\`addr\`code\`label\`opcode\`operands\`comment\`commentLine\`rawLine"

    _pushed=0
    _pushed_line=

    for (( ; ; )); do
	_next_lst_line line
	if [ "$line" = "<EOF>" ]; then
	    break
	fi
	align=
	code=
	source=
	lineSrc=
	lineGen=
	addr=
	isGen=n
	label=
	opcode=
	operands=
	comment=
	commentLine=
	(( ++lineNo ))
#if [ $lineNo -ge 4 ]; then
#    exit
#fi
	if [[ "$line" =~ ^.{24}(.)(.{5})(.{18}).(.{4}).(.)(.{4}).(.*)$ ]]; then
	    if [ "${BASH_REMATCH[1]}" = " " ]; then
		align=
	    elif [ "${BASH_REMATCH[1]}" = "_" ]; then
		align=r
	    else
		align=l
	    fi
#           if [ "${BASH_REMATCH[1]}" = "\UE280BE" ]; then
#               align="l"
#           elif [ "${BASH_REMATCH[1]}" = "_" ]; then
#               align="r"
#           fi
	    addr=$(_chop "${BASH_REMATCH[2]}")
	    code=$(_chop "${BASH_REMATCH[3]}")
	    lineGen=10#${BASH_REMATCH[4]}
	    if [ "${BASH_REMATCH[5]}" = "+" ]; then
		isGen=y
	    fi
	    lineSrc=10#${BASH_REMATCH[6]}
	    source="${BASH_REMATCH[7]}"

	    if [ "${source:0:1}" = "*" ]; then
		commentLine="$source"
	    else
		if [[ "$source" =~ ([[:alpha:]]*[[:alnum:]]*)[[:space:]]+([^[:space:]]+)[[:space:]]*([^[:space:]]*)[[:space:]]*(.*)$ ]]; then
		    label="${BASH_REMATCH[1]}"
		    opcode="${BASH_REMATCH[2]}"
		    operands="${BASH_REMATCH[3]}"
		    comment="${BASH_REMATCH[4]}"
		else
		    _err "Source line not parsed($lineNo): $source"
		fi
	    fi
	elif [[ "$line" =~ ^\ +00\ 22$ ]]; then
	    code="00 22"
	elif [ ${#line} -le 60 ]; then
	    if [[ "$line" =~ ^.{24}(.)(.{5})(.*)$ ]]; then
		if [ "${BASH_REMATCH[1]}" = "^" ]; then
		    align="l"
		elif [ "${BASH_REMATCH[1]}" = "_" ]; then
		    align="r"
		fi
		addr=$(_chop "${BASH_REMATCH[2]}")
		code=$(_chop "${BASH_REMATCH[3]}")
	    elif [[ "$line" =~ ^[[:space:]]*$ ]]; then
		: # do nothing
	    else
		_err "Code line not parsed($lineNo): $line"
	    fi
	else
	    _err "Code line not parsed($lineNo): $line"
	fi

	if [ -n "$addr" ]; then
	    addr=$(( 8#$addr ))
	fi

	echo "$lineNo\`$lineGen\`$lineSrc\`$isGen\`$align\`$addr\`$code\`$label\`$opcode\`$operands\`$comment\`$commentLine\`$source"
    done
}

_sym_format () {
    local line
    local symdef
    declare -i addr
    local reloc
    local import
    local export
    local abs

    echo "symbol,addr,reloc,import,export,abs"

    while IFS= read line; do
	for (( col=0 ; col<8 ; ++col )); do
	    pos=$(( col * 16 ))
	    symdef="${line:$pos:16}"
	    if [[ "$symdef" =~ (.{6})\ ([0-7]{5})(.*) ]]; then
		symbol=$(_chop "${BASH_REMATCH[1]}")
		addr=0${BASH_REMATCH[2]}
		if [[ -z $symbol || $symbol == [0-9]* || $addr == 00000 ]]; then
		    continue
		fi
		flags=x$(_chop "${BASH_REMATCH[3]}")
		import=n
		export=n
		reloc=y
		abs=n
		case $flags in
		    xА) reloc=n; abs=y ;;
		    xВ) export=y ;;
		    xВА) reloc=n; abs=y; export=y ;;
		    xСА) import=y; abs=n; reloc=n ;;
		    x) ;;
		    *) _err "Unknown symbol attributes in column $col: $line" ;;
		esac
	    else
		_err "Unable to decode symbol in column $col: $line"
	    fi
	    echo "$symbol,$addr,$reloc,$import,$export,$abs"
	done
    done | sort
}

_next_xref_line () {
    if [ $_pushed -eq 0  ]; then
	if IFS= read _line; then
	    :
	else
	    printf -v $1 %s "<EOF>"
	    return
	fi
    else
	_line="$_pushed_line"
	_pushed=0
    fi
    for (( ; ; )); do
	if IFS= read _cur_line; then
	    :
	else
	    _cur_line="<EOF>"
	fi

	if [ "${_cur_line:0:1}" = " " ]; then
	    _cur_line="${_cur_line:18}"
	    _line="$_line$_cur_line"
	else
	    _pushed_line="$_cur_line"
	    _pushed=1
	    break
	fi
    done

    printf -v $1 %s "$_line"
}

_xref_format () {
    declare -i value

    echo "symbol,value,defLine"
    _pushed=0
    _pushed_line=
#set -x
    for (( ; ; )); do
	_next_xref_line line

	if [ "$line" = "<EOF>" ]; then
	    break
	fi

	symbol=$(_chop ${line:0:6})

	case $symbol in
	    [0-9]ЛИТ) continue ;;
	    *) : ;;
	esac

	value=0${line:7:5}

	echo "$symbol,$value ${line:13}" | sed -E s/[[:space:]]+/,/g
    done
}

eval set -- $(getopt -n $progname -o "-" -- "$@")
while [ $# -gt 0 ] ; do
    case "$1" in
	--) shift ;;
	-*) _err "bad option '$1'" ;;
	*) params=("${params[@]}" "$1") ; shift ;;
    esac
done

if [ ${#params[@]} -ne 1 ] ; then
    _err "Must specify one input file"
fi

input=${params[0]}

grep -sEq ^0-0 $input && \
grep -sEq ^ТПС $input && \
grep -sEq ^ЧИСЛО\ ОШИБОК=0000 $input && \
grep -sEq ^ПЕЧМАК $input || \
_err "$input is not a conforming BEMSH listing file."

grep -sEq ^БТМАЛФ $input && \
_err "$input is not a conforming BEMSH listing file."

mdlName=$(basename $input .blst)
dirName=$(dirname $input)
lstFile="$dirName/$mdlName.$LST_SUFFIX"
symFile="$dirName/$mdlName.$SYM_SUFFIX"
xrefFile="$dirName/$mdlName.$XREF_SUFFIX"

_mktemp _lst

sed -e 1,/^ОШИБКИ/d -e /^$mdlName/,\$d -e /МАКРО-БЕМШ\ ВЕР/d -e /^ОШИБКИ/d $input > $_lst

_lst_format < $_lst > $lstFile

_mktemp _sym

sed -e '1,/*МЕТ*/d' -e /МАКРО-БЕМШ\ ВЕР/,\$d $input > $_sym

_sym_format < $_sym > $symFile

_mktemp _xref

sed -E -e 1,/^МЕТКА\ \ ЗНАЧ/d -e /^\ ?\\\*+\$/,\$d $input > $_xref

_xref_format < $_xref > $xrefFile
