#!/bin/bash

limitZone=$(( 0421665 ))

modules=$(mdlattr.sh . mdlName)

for module in $modules; do
    eval $(mdlattr.sh -s =$module mdlZone fileType binarySize)
    if [ $fileType = "module" ]; then
	mdlZone=$(( 0$mdlZone ))
	curMdlZone=$mdlZone
	nextMdlZone=$limitZone
	for (( i=mdlZone+1; i<nextMdlZone; ++i )); do
	    if mdlattr.sh -q -s -a mdlZone $(printf "%06o\n" $i); then
		nextMdlZone=$i
		break
	    fi
	done
	(( size=nextMdlZone-curMdlZone ))
    else
	size=$(( 0$binarySize ))
    fi
    printf "%02o\n" $size
done
