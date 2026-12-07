#!/usr/bin/env bash
# Arrête les services (les données sont conservées).
source "$(dirname "$0")/common.sh"
compose stop
