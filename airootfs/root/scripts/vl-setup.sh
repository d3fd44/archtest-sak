#! /bin/bash

shopt -s nullglob # empty dir guard

DEPS_DIR="/root/dependencies"
LIBS_DIR="/opt/mylibs"

build_ncurses5() {
    local ver="6.6"
    local name="ncurses-$ver"

    if [[ ! -f "$DEPS_DIR/$name.tar.gz" ]]; then
        echo "WARNING: $name.tar.gz does not exist in the dependencies directory!" >&2
        return 1
    fi

    (
        cd "$DEPS_DIR"

        echo "extracting $name..."
        tar -xzf "$name.tar.gz" || exit 1
        echo "done."

        cd "$name"
        echo "configuring $name..."
        ./configure \
            --prefix="$LIBS_DIR" \
            --with-shared \
            --with-termlib \
            --with-abi-version=5 \
            --without-normal \
            --without-debug \
            --without-ada \
            --without-cxx-binding \
            --without-manpages || exit 2
        echo "done."

        echo "building $name..."
        make -j"$(nproc)" || exit 3
        make install.libs || exit 4
        echo "done. ncurses5 installed successfully."
    ) || {
        local rc=$?
        case "$rc" in
             1) echo "failed to extract $name.tar.gz" ;;
             2) echo "failed to configure $name" ;;
             3) echo "failed to build $name (make error)" ;;
             4) echo "failed to install $name to prefix $LIBS_DIR" ;;
             *) ;;
        esac
        return 1
    }
}

build_deps() {
    build_ncurses5 || {
        echo "=> ncurses5 build failed."
    }

    echo "$LIBS_DIR/lib" > /etc/ld.so.conf.d/mylibs.conf
    ldconfig
}

echo

if [[ $UID -ne 0 ]]; then
    echo "please run as privileged user (as root or with sudo)" >&2
    echo "Exitting..." >&2
    exit 1
fi

mkdir -p "$LIBS_DIR"

BASE_DIR="/root/mats_and_mods"

AVAILABLE_MODS=()
for dir in "$BASE_DIR"/*/; do
    dir=${dir%/}
    AVAILABLE_MODS+=("${dir##*/}")
done

TOTAL_MODS="${#AVAILABLE_MODS[@]}"

if [[ $TOTAL_MODS -eq 0 ]]; then
    echo "no MATS/MODS available in $BASE_DIR/ directory!" >&2
    exit 1
fi

echo "available MATS/MODS:"

for (( i = 1; i <= $TOTAL_MODS; i++ ))
{
    printf "  %d) %s\n" "$i" "${AVAILABLE_MODS[i - 1]}"
}
echo

while true; do
    read -r -p "select the MATS/MODS version according to your dGPU: " SELECTED_VERSION

    if [[ "$SELECTED_VERSION" =~ ^[0-9]+$ ]] && (( SELECTED_VERSION >= 1 && SELECTED_VERSION <= TOTAL_MODS )); then
        break
    else
        echo "invalid index!"
    fi
done

TARGET=${AVAILABLE_MODS[SELECTED_VERSION - 1]}
SCRIPT="install_module.sh"

if [[ ! -f "$BASE_DIR/$TARGET/$SCRIPT" ]]; then
    echo "there's no installation script for the target version!" >&2
    exit 1
fi

echo "preparing dependencies..."
build_deps
echo "preparing dependencies: done."

echo
echo "$TARGET selected"
echo "building MODS kernel..."

# (cd "$BASE_DIR/$TARGET" && less ./$SCRIPT) || { # this is just for testing; avoid triggering unwanted builds
(cd "$BASE_DIR/$TARGET" && ./"$SCRIPT" --install) || {
    echo "MODS kernel build failed with return code $?." >&2
    exit 1
}

echo
echo "build succeeded"
echo "creating symlinks..."

ln -sfn "$BASE_DIR/$TARGET/mods" mods
ln -sfn "$BASE_DIR/$TARGET/mats" mats

echo
echo Done
