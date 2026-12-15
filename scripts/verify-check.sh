#!/bin/sh
grep -q 'LOCAL_BUILD_MODEL_FILE = "/Users/${username}/.models/${model.file}"' nix-modules/macos/llamacpp-local.nix
test $? -eq 0 || exit 1
! grep -q modelBuild nix-modules/macos/llamacpp-local.nix
test $? -eq 0 || exit 1
