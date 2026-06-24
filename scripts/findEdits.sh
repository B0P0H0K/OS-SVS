#!/bin/bash

scripts=$(mdlattr.sh -a script . script)

#set -x
for script in $scripts; do
    eval $(mdlattr.sh -s -a script $script mdlName haveSrc)
    if [ $haveSrc = n ]; then
	continue
    fi

    {
	found=0
	while IFS= read line; do
	    if [[ "$line" =~ ^\.$script ]]; then
		found=1
		break
	    fi
	done
	if [ $found -eq 0 ]; then
	    echo Script $script not found.
	    exit 1
	fi

	prevline=
	while IFS= read line; do
	    if [ "$line" = "/Е" ]; then
		continue 2
	    fi

	    if [ "$line" = "/Р" ]; then
		if [[ "$prevline" =~ [$]{6}$ ]]; then
		    continue 2
		else
		    echo $mdlName
		    continue 2
		fi
	    fi

	    prevline="$line"
	done
    } < eh

done
