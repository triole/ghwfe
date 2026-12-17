#!/bin/bash

source_folder="${SOURCE_FOLDER}"
if [[ -z "${source_folder}" ]]; then
  source_folder="build"
fi
source_folder="$(realpath "${source_folder}")"

target_folder="${TARGET_FOLDER}"
if [[ -z "${target_folder}" ]]; then
  target_folder="/tmp/assets"
fi
target_folder="$(realpath "${target_folder}")"
appname="${APP_NAME:-$(basename "$(dirname "${source_folder}")")}"
version_command_args=("-V" "--version" "version")

printerr() {
  echo -e "$(date "+%Y-%m-%d %H:%M:%S") \033[0;31m[error]\033[0m ${1}"
}

find_binary() {
  bin="$(
    find "${source_folder}" -type f -executable |
      grep "linux_$(arch)" | sort | head -n 1
  )"
  if [[ -z "${bin}" ]]; then
    printerr "unable to detect binary"
    exit 1
  fi
  echo "${bin}"
}

for el in "${version_command_args[@]}"; do
  if [[ -z "${version_no}" ]]; then
    bin="$(find_binary)"
    version_no="$(
      eval ${bin} ${el} 2>/dev/null | grep -v "go version" |
        grep -Poi "version.*" | grep -Po "[0-9\.]+"
    )"
    if [[ -n "${version_no}" ]]; then
      break
    fi
  fi
done

if [[ -z "${version_no}" ]]; then
  echo "[error] can not get version number"
  exit 1
fi

echo "base dir: ${source_folder}"
echo "version : ${version_no}"

mkdir -p "${target_folder}"

mapfile -d '' -t folders < <(
  find "${source_folder}" -maxdepth 1 -mindepth 1 -type d -print0
)

for fol in "${folders[@]}"; do
  farch="$(basename "${fol}")"
  tf="${appname}_v${version_no}_${farch}"
  cd "${fol}" || exit 1
  bin="$(find "${fol}" -mindepth 1 -maxdepth 1 -type f -executable | head -n 1)"
  if [[ -z "${bin}" ]]; then
    printerr "unable to detect binary in ${fol}"
    exit 1
  fi
  sha256sum -- "${bin}" | grep -Po "^[0-9a-f]+" \
    >"${target_folder}/${tf}.sha256"
  echo -e "\n\033[0;93mtar -zcf ${target_folder}/${tf}.tar.gz\033[0m"
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
    -cf - . | gzip -n >"${target_folder}/${tf}.tar.gz"
done

echo -e "\n\033[0;93mResulting files\033[0m"
find "${target_folder}" -type f | sort
