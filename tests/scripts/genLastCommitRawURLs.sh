#!/usr/bin/env bash

for x in $(git show --name-only --pretty="" HEAD) ; do
  echo "https://raw.githubusercontent.com/MxTr1x-ESO/ReturnToHouse/refs/heads/main/"$x
done
