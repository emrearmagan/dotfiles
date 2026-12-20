#!/bin/sh

# 12h clock with seconds.

sketchybar --set "$NAME" label="$(date '+%I:%M:%S %p')"
