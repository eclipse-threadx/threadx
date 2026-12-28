#!/bin/bash
##############################################################################
# Copyright (c) 2024 Microsoft Corporation
# Copyright (c) 2026 Eclipse ThreadX contributors
#
# This program and the accompanying materials are made available under the
# terms of the MIT License which is available at
# https://opensource.org/licenses/MIT.
#
# SPDX-License-Identifier: MIT
##############################################################################

# Portions of this file were generated with AI assistance.

#
# Install necessary softwares for Ubuntu.

# Remove large folder to save space
rm -rf /opt/hostedtoolcache

# The network helpers -- retry, TIMEOUT, TIMEOUT_LONG and the apt functions --
# come from tx_ci_common.sh, alongside the comments recording why each of them
# is shaped the way it is. They were defined here until the RISC-V suite was
# enabled in CI, which put a second install script on every pull request's
# critical path with none of them.
. "$(dirname "$(realpath "$0")")/tx_ci_common.sh"

# THE UPDATE IS NOT THE GATE, AND IT MUST NOT BE.  apt-get update fails if ANY
# configured repository serves a bad index, including ones this project does
# not use.  A Hash Sum mismatch in Google's repository once turned a build red
# over a browser nobody was installing.  On a GitHub runner, ci_apt_update reads
# only the Ubuntu archive.  On a contributor's own machine it leaves the apt
# configuration alone, so a failed update there WARNS and the install below is
# the gate.  Nothing is weakened by that: the install still fails hard on a
# package it cannot find.
ci_apt_update
# CMake is not installed from apt: the pip install at the end of this script
# provides it, and on a runner the image's own CMake comes first on PATH anyway.
# The apt package was never used, and with its data package it was 13 of the
# 34 MB this install fetched. On 23 Oct 2026 the mirror served it at about
# 90 KB/s, and all three attempts timed out inside that one file.
ci_apt_install \
    gcc-multilib \
    git \
    g++ \
    python3-pip \
    ninja-build \
    unifdef \
    p7zip-full \
    tofrodos \
    gawk \
    software-properties-common || exit 1

retry "${TIMEOUT[@]}" python3 -m pip install --retries 3 --timeout 30 --upgrade pip || exit 1
# gcovr was pinned to 4.1, released in 2018. That version cannot do what merging
# the coverage of several build configurations needs: it has no --json and no
# --add-tracefile, both of which arrived later. The pin is exact rather than
# floating so the coverage percentage stays comparable between runs -- the
# denominator is a property of the tool as much as of the tree -- and it is moved
# by hand, because it lives in a shell script that Dependabot cannot parse.
#
# Measured before bumping, on the default_build_coverage tree of test/tx, over
# the same gcda with the same gcov, varying only the gcovr version: 4.1, 7.0,
# 8.3 and 8.6 all report lines-valid 3827 across 177 files and branches-valid
# 1994. The denominator does not move with the tool, so this bump moves no
# number and any movement in a later run belongs to a later change.
#
# The numerator does move, but not because of gcovr: tx_thread_system_resume.c
# line 529 is executed on some runs of the suite and not others, so the same
# tree reports 3826 or 3827 covered lines with every test passing either way.
# That is a property of the suite, not of this pin.
retry "${TIMEOUT[@]}" pip3 install --retries 3 --timeout 30 gcovr==8.6 || exit 1

# Upgrade cmake to the latest version.
retry "${TIMEOUT[@]}" pip install --retries 3 --timeout 30 --upgrade cmake || exit 1
