#!/usr/bin/env bash
# Build a private OBS 33 tree so Arch's bundled browser stays untouched.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$root/build-linux-arch"
if [[ $# -ne 1 || $1 == --help ]]; then
  echo "Usage: $0 /var/cache/pacman/pkg/obs-studio-33.x-y-x86_64.pkg.tar.zst"
  [[ ${1:-} == --help ]] && exit 0
  exit 1
fi
browser="$(realpath "${OBS_BROWSER_DIR:-$root/../obs-browser}")"
package="$(realpath "$1")"
[[ -f "$package" && -f "$browser/panel/browser-panel.hpp" ]] || {
  echo "Expected an OBS package and the clairerb6/obs-browser checkout at $browser" >&2
  exit 1
}
mkdir -p "$work"
cd "$work"
prefix="$work/obs/usr"
# Keep one package version per build tree. Mixing old and new modules can crash OBS.
version="$(pacman -Qp "$package")"
if [[ $version != "obs-studio 33."* ]] ||
   [[ -f package-version && $(<package-version) != "$version" ]]; then
  echo "Expected OBS 33. Use a fresh $work directory when changing OBS versions." >&2
  exit 1
fi
echo "$version" > package-version
if [[ ! -f obs/.extracted ]]; then
  mkdir -p obs
  bsdtar -xf "$package" -C obs usr
  touch obs/.extracted
fi

# Both projects use pkg-config and also expect <obs.h> on the include path.
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
for name in libobs obs-frontend-api; do
  pc="$prefix/lib/pkgconfig/$name.pc"
  if grep -q '^prefix=/usr$' "$pc"; then
    sed -i 's|^prefix=/usr$|prefix=${pcfiledir}/../..|;s|^Cflags: |Cflags: -I${includedir}/obs |' "$pc"
  fi
done

"$root/_scripts/build-linux.sh" --build-dir "$work/core" \
  --obs-browser-dir "$browser" --obs-browser-build-dir "$work/browser" \
  --cmake-arg -DSTREAMELEMENTS_CRASH_HANDLER=none \
  --jobs "${JOBS:-3}" --build-type Debug --cmake-arg -DCMAKE_CXX_FLAGS_DEBUG=-g0 \
  --obs-browser-cmake-arg -DCMAKE_CXX_FLAGS_DEBUG=-g0

modules="$prefix/lib/obs-modules/core"
data="$prefix/share/obs/obs-modules/core"
install -m755 browser/obs-browser.so browser/obs-browser-page "$modules/"
# OBS 33 skips third-party modules in its core directory.
plugin="$work/profile/config/obs-studio/plugins/obs-streamelements-core"
install -Dm755 core/libobs-streamelements-core.so "$plugin/bin/64bit/obs-streamelements-core.so"
cp -a "$browser/data/." "$data/obs-browser/"
mkdir -p "$plugin/data"
cp -a "$root/data/." "$plugin/data/"
ln -sfnT /usr/lib/cef/locales "$modules/locales"

cat >run-obs <<'LAUNCH'
#!/usr/bin/env bash
set -eu
work="$(cd "$(dirname "$0")" && pwd)"
prefix="$work/obs/usr"
export LD_LIBRARY_PATH="$prefix/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export OBS_DATA_PATH="$prefix/share/obs/obs-studio/"
export XDG_CONFIG_HOME="$work/profile/config"
export XDG_DATA_HOME="$work/profile/data"
export XDG_CACHE_HOME="$work/profile/cache"
mkdir -p "$XDG_CONFIG_HOME/obs-studio"
exec "$prefix/bin/obs" "$@"
LAUNCH
chmod +x run-obs
echo "Launch OBS with $work/run-obs"
