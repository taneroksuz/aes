#!/bin/bash
#
# Writes a random key, a random plaintext and its AES-ECB ciphertext, computed
# by OpenSSL, as hex files into a directory.
#
#   scripts/generate.sh <directory> <key bits> <plaintext bytes>

set -e
set -o pipefail

if [ $# -ne 3 ] || ! [[ "$2" =~ ^(128|192|256)$ && "$3" =~ ^[1-9][0-9]*$ ]] || (( $3 % 16 != 0 )); then
  echo "usage: $0 <directory> 128|192|256 <plaintext bytes, multiple of 16>" >&2
  exit 2
fi

for TOOL in openssl xxd; do
  if ! command -v "$TOOL" > /dev/null; then
    echo "$TOOL is not installed" >&2
    exit 1
  fi
done

mkdir -p "$1"
cd "$1"

openssl rand -hex $(($2 / 8)) > key.hex
openssl rand -out plaintext.bin "$3"
openssl enc "-aes-$2-ecb" -nosalt -nopad -K "$(cat key.hex)" -in plaintext.bin -out ciphertext.bin

for NAME in plaintext ciphertext; do
  xxd -p $NAME.bin | tr -d '\n' > $NAME.hex
done

echo "test vectors: $PWD"
