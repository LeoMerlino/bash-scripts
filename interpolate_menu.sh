#!/usr/bin/env bash

CHOICE=$(kdialog --radiolist "Select frame rate interpolation:" \
  2 "2x Double frame rate" on \
  4 "4x Quadruple frame rate" off \
  8 "8x Octuple frame rate" off \
  custom "Custom frame rate" off)

if [ -n "$CHOICE" ]; then
    /opt/scripts/interpolate.sh "$CHOICE" "$@"
fi
