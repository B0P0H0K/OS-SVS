#!/bin/bash

srcs=$(mdlattr.sh . srcName)

for src in $srcs; do
    if grep -q -w $src arap.dir; then
	echo y
    else
	echo n
    fi
done
