#!/bin/bash
# Roda os testes (Swift Testing). Com só as Command Line Tools o plugin de macros do Swift Testing não é
# encontrado; se o Xcode estiver instalado, apontamos para o plugin dele (sem precisar de `sudo xcode-select`).
set -e
cd "$(dirname "$0")/.."
XC=/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr
flags=()
if [ -x "$XC/bin/swift-plugin-server" ]; then
  flags=(-Xswiftc -external-plugin-path -Xswiftc "$XC/lib/swift/host/plugins/testing#$XC/bin/swift-plugin-server")
fi
swift test "${flags[@]}" "$@" 2>&1 | grep -v "ld: warning"
