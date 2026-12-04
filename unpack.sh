#!/usr/bin/env bash
# Verify and extract the archives of this record into ./sessions/.
#
#   bash unpack.sh            # everything that has been downloaded
#
# Download tables.tar.gz alone for the logs and tables (about 185 MB), and add any
# captures_<session>.tar.gz for that session's packet captures and modem logs. Only the
# archives present are checked and extracted.
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")"
shopt -s nullglob
archives=(*.tar.gz)
[ ${#archives[@]} -gt 0 ] || { echo "no .tar.gz archives here"; exit 1; }
for a in "${archives[@]}"; do
  awk -v f="$a" '$2 == f' SHA256SUMS | grep -q . || { echo "$a is not listed in SHA256SUMS"; exit 1; }
  awk -v f="$a" '$2 == f' SHA256SUMS | sha256sum -c --quiet - \
    || { echo "checksum mismatch for $a -- not extracting"; exit 1; }
done
for a in "${archives[@]}"; do
  echo "extracting $a"
  tar -xzf "$a"
done
echo "done: $(find sessions -type f | wc -l) files under sessions/"
