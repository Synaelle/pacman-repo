#!/bin/bash
# Makes the pacman repository from the newest release of each app in apps.json.
#   ./build.sh OUT [LISTED]
# OUT gets the packages under the names pacman gives them, their signatures,
# the database and state.json, which says what the repository holds. LISTED is
# the state.json of the published repository: when it says the same, OUT gets
# state.json alone. Packages are signed with the secret key of synaelle.asc,
# from the GnuPG home in use. Needs gh, jq and pacman's repo-add.
set -euo pipefail

root=$(git -C "$(dirname "$(readlink -f "$0")")" rev-parse --show-toplevel)
out=${1:?the folder to make the repository in}
listed=${2:-}
mkdir -p "$out"
out=$(readlink -f "$out")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "== the newest releases $(date +%T)"
while IFS= read -r app; do
  repo=$(jq -r .repo <<< "$app")
  gh api "repos/$repo/releases/latest" > "$work/release.json"
  # a release without its package stops here, the published repository stays
  jq -ce --arg repo "$repo" --arg package "$(jq -r .package <<< "$app")" \
    '.tag_name as $tag | [.assets[] | select(.name | test($package))] | first // empty
     | {repo: $repo, tag: $tag, name, digest}' "$work/release.json" >> "$work/state" ||
    { echo "$repo has no package on its latest release" >&2; exit 1; }
done < <(jq -c '.[]' "$root/apps.json")
jq -s . "$work/state" > "$out/state.json"
jq -r '.[] | "\(.repo) \(.tag)"' "$out/state.json"

if [ -n "$listed" ] && cmp -s <(jq -S . "$out/state.json") <(jq -S . "$listed"); then
  echo "nothing new"
  exit
fi

gpg --dearmor < "$root/synaelle.asc" > "$work/synaelle.gpg"
key=$(gpg --show-keys --with-colons "$root/synaelle.asc" | awk -F: '/^fpr/ { print $10; exit }')

echo "== the packages, signed $(date +%T)"
while IFS= read -r app; do
  name=$(jq -r .name <<< "$app")
  gh release download "$(jq -r .tag <<< "$app")" -R "$(jq -r .repo <<< "$app")" -p "$name" -D "$work"
  digest=$(jq -r .digest <<< "$app")
  echo "${digest#sha256:}  $work/$name" | sha256sum -c --quiet
  # Ficelle's release names its package like its other downloads. The epoch
  # stays out, GitHub would turn its colon into a dot and pacman miss the file
  file=$(bsdtar -xOf "$work/$name" .PKGINFO |
    awk -F ' = ' '{ v[$1] = $2 } END { sub(/^[0-9]+:/, "", v["pkgver"]); print v["pkgname"] "-" v["pkgver"] "-" v["arch"] }').pkg.tar.zst
  mv "$work/$name" "$out/$file"
  gpg --batch --yes --local-user "$key" --detach-sign "$out/$file"
  # a signature people's pacman would refuse never gets published
  gpgv --quiet --keyring "$work/synaelle.gpg" "$out/$file.sig" "$out/$file"
  echo "$file"
done < <(jq -c '.[]' "$out/state.json")

echo "== the database $(date +%T)"
repo-add --quiet "$out/synaelle.db.tar.gz" "$out"/*.pkg.tar.zst
# repo-add leaves links, and a release only takes files
for kind in db files; do
  rm "$out/synaelle.$kind"
  mv "$out/synaelle.$kind.tar.gz" "$out/synaelle.$kind"
done
