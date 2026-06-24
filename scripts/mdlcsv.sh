#!/bin/bash
#   for sourcing only

_ncol=
_nmodules=

mdlcsv_read () {    # file
    local file="$1"
    local line
    local i=0
    local j
    local avar

    {
	IFS=, read -a columns
	_ncol=${#columns[@]}
	while IFS=, read -a line; do
	    avar="attrs$i"
	    declare -Ag $avar
	    for ((j = 0; j < $_ncol; ++j)); do
		eval $avar[${columns[$j]}]=${line[$j]}
	    done
	    (( ++i ))
	done
	_nmodules=$i
    } < $file
}

#set -x
#mdlcsv_read modules.csv
#echo ${attrs0[mdlName]}
