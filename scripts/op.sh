#!/bin/bash

set -euo pipefail

case ${1:-} in
  signin)
    session=$(op signin)
    eval "$session"
    ;;
  account)
    op account --account "${2:?Expected account}" get --format=json | jq "${3:-.id}"
    ;;
  vault)
    op vault --account "${3:?Expected account}" get "${2:?Expected vault}" --format json | jq "${4:-.id}"
    ;;
  *)
    echo 'Usage: op.sh signin | account ACCOUNT [FILTER] | vault VAULT ACCOUNT [FILTER]' >&2
    exit 2
    ;;
esac
