#!/bin/bash
set -euo pipefail

THOME=$HOME

# We are building on this arch, typically Win11 -> WSL2: debian(trixie)
# obtain and install llvm-mingw
TBUILD=x86_64-pc-linux-gnu

# Target ARM64/Win64
THOST=aarch64-w64-mingw32
TCC=$THOST-gcc
TCPP=$THOST-g++
TAR=$THOST-ar
TSTRIP=$THOST-strip
TRANLIB=$THOST-ranlib

# TCC=$THOST-gcc (i.e. aarch64-w64-mingw32-gcc) is not provided by
# Debian trixie's mingw-w64/gcc-mingw-w64 package — that package only
# ships i686 and x86-64 targets (confirmed via packages.debian.org).
# apt install mingw-w64 will not give you an ARM64 cross-compiler.
# You'll need a separate toolchain such as llvm-mingw (which does
# provide aarch64-w64-mingw32-gcc/-ar/-ranlib as clang-based wrapper
# binaries) installed and on PATH before this script will work.

command -v $TCC || { echo "Missing $TCC - install llvm-mingw"; exit 1; }

# Paths
TBASE=$THOME/build-gnutls-dlls/src-$THOST
TPREFIX=$TBASE/compiled

export TBUILD=$TBUILD
export THOST=$THOST
export TPREFIX=$TPREFIX
export CC=$TCC
export CC_FOR_BUILD=gcc
export AR=$TAR
export RANLIB=$TRANLIB
export PATH="$TPREFIX/bin:$PATH"
export LDFLAGS="-L$TPREFIX/lib"
export LD_LIBRARY_PATH="$TPREFIX/lib"
export CPPFLAGS="-I$TPREFIX/include"
export PKG_CONFIG_PATH="$TPREFIX/lib/pkgconfig"

echo "Current Environment:"
echo "===================="
echo -e "\r\n"
echo "BUILD:  $TBUILD"
echo "HOST: $THOST"
echo "PFX:  $TPREFIX"
echo ""
echo "LDFLAGS=$LDFLAGS"
echo "LD_LIBRARY_PATH=$LD_LIBRARY_PATH"
echo "CPPFLAGS=$CPPFLAGS"
echo "PKG_CONFIG_PATH=$PKG_CONFIG_PATH"
echo -e "\r\n"

TVER=gmp-6.3.0

cd $TBASE

mkdir -p compiled
mkdir -p downloads

cd downloads

rm -f $TVER.tar.lz
rm -rf $TVER

command -v lzip >/dev/null 2>&1 || { echo "Error: lzip is required to extract .tar.lz files."; exit 1; }

wget https://ftp.gnu.org/gnu/gmp/$TVER.tar.lz
tar xvf $TVER.tar.lz

cd $TVER

#--enable-fat is correctly omitted here (unlike the x86_64 script).
# GMP's fat-binary runtime CPU dispatch isn't supported for AArch64.

./configure \
--build=$TBUILD \
--host=$THOST \
--prefix="$TPREFIX" \
--enable-shared \
--disable-static \
CFLAGS="-Wno-attributes"

make -j$(nproc)
make install

ls -l "$TPREFIX/bin/"libgmp-10.dll || { echo "Error: libgmp-10.dll not found in $TPREFIX/bin"; exit 1; }

cd $TBASE/downloads

rm $TVER.tar.lz
rm -rf $TVER

cd $TBASE

exit

