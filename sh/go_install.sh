#!/bin/bash

dryrun="false"
sudo=""
for val in "$@"; do
  if [[ "${val}" =~ ^-+(s|sudo)$ ]]; then
    sudo="sudo "
  fi
  if [[ "${val}" =~ ^-+(n|dryrun)$ ]]; then
    dryrun="true"
  fi
done

_rcmd() {
  cmd=${@}
  echo "${cmd}"
  if [[ "${dryrun}" == "false" ]]; then
    eval ${cmd}
  fi
}

target_folder="/usr"
[[ -n "${TARGET_FOLDER}" ]] && target_folder="${TARGET_FOLDER}"

tmpdir="$(mktemp -d)"
trap 'rm -rf "${tmpdir}"' EXIT
tempfile="${tmpdir}/golang.tar.gz"

export GOPATH="${HOME}/go"
export GOROOT="${target_folder}"

get_go_download_url() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "[error] jq is required to resolve the Go download url" >&2
    exit 1
  fi

  api_url="https://go.dev/dl/?mode=json"
  jq_filter='.[0].files[] | select(.os=="linux" and .arch=="amd64" and .kind=="archive") | .filename'
  if [[ -n "${GO_VERSION:-}" ]]; then
    api_url="${api_url}&include=all"
    version="${GO_VERSION#go}"
    jq_filter=".[] | select(.version == \"go${version}\") | .files[] | select(.os==\"linux\" and .arch==\"amd64\" and .kind==\"archive\") | .filename"
  fi

  filename="$(curl -fsSL "${api_url}" | jq -r "${jq_filter}" | head -n 1)"
  if [[ -z "${filename}" || "${filename}" == "null" ]]; then
    echo "[error] unable to resolve Go download for version '${GO_VERSION:-latest}'" >&2
    exit 1
  fi
  echo "https://go.dev/dl/${filename}"
}

_rcmd mkdir -p \"${target_folder}\"
_rcmd curl -fsSL \"$(get_go_download_url)\" -o \"${tempfile}\"
_rcmd ${sudo}tar -xf \"${tempfile}\" --directory \"${target_folder}\" --strip-components 1

_rcmd ls -la "${target_folder}"

which go || {
  echo "[error] go install failed"
  exit 1
}

_rcmd go version
