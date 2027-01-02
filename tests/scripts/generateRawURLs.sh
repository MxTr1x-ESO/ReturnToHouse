#!/usr/bin/env bash

for x in $(git ls-files); do 
  echo "https://raw.githubusercontent.com/MxTr1x-ESO/ReturnToHouse/refs/heads/main/"$x
done
