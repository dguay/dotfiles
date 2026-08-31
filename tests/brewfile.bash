#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ruby - "${REPO_ROOT}/Brewfile" <<'RUBY'
brewfile = ARGV.fetch(0)
dsl = Object.new
dsl.define_singleton_method(:brew) { |*| }
dsl.define_singleton_method(:cask) { |*| }
dsl.instance_eval(File.read(brewfile), brewfile, 1)
RUBY

printf 'Brewfile uses valid bundle directives.\n'
