#!/bin/bash
set -eu
cd "$(dirname "$0")"
./build.sh Sources/{Design,Dashboard,Model,Session,Workspace,Groups,GroupScreen}.swift Tests/Layout.swift -o Build/Layout
Build/Layout
for image in welcome preview dark; do
  sips -Z 1100 "Build/$image.png" --out "Build/$image-small.png" >/dev/null
done
