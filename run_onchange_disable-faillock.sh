#!/bin/sh
# Disables pam_faillock's lockout (3 wrong passwords lock the account for 10 minutes by default, which locks me out of i3lock when someone mashes the keyboard).
set -eu

conf=/etc/security/faillock.conf

[ -f "$conf" ] || exit 0
grep -qx 'deny = 0' "$conf" && exit 0

sudo sed -i -E 's/^#? *deny *=.*/deny = 0/' "$conf"
