#!/bin/bash
set -eu
cd "$(dirname "$0")"
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
swiftc -swift-version 5 -parse-as-library Sources/Provider.swift Sources/Schedule.swift Tests/ScheduleTests.swift -o "$dir/tests"
"$dir/tests"
