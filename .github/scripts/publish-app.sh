#!/usr/bin/env bash
set -euo pipefail

repo=${GITHUB_REPOSITORY:?}
date_stamp=$(TZ=Asia/Taipei date +%Y.%m.%d)
tag="v${date_stamp}-${GITHUB_SHA:0:7}-${GITHUB_RUN_NUMBER}.${GITHUB_RUN_ATTEMPT}"
url="https://github.com/$repo/releases/tag/$tag"

# Update the catalog version last so older clients see the new version only
# after the matching binary has been uploaded.
files=(
  artifacts/app-release.apk
  artifacts/nhviewer-ios-unsigned.ipa
  artifacts/tag_catalog.bin
  artifacts/tag_catalog.version
)
for file in "${files[@]}"; do
  if [[ ! -s "$file" ]]; then
    echo "::error::Missing or empty release asset: $file" >&2
    exit 1
  fi
done

# A manual dispatch or a rerun of an older commit keeps its own release
# without moving the stable download links backwards.
latest=false
if [[ "$GITHUB_REF" == refs/heads/main ]]; then
  head=$(gh api "repos/$repo/git/ref/heads/main" --jq .object.sha)
  if [[ "$head" == "$GITHUB_SHA" ]]; then
    latest=true
  fi
fi

# With file arguments, gh stages the uploads in a draft before publishing.
gh release create "$tag" "${files[@]}" --repo "$repo" \
  --target "$GITHUB_SHA" --latest="$latest" --title "$tag" --notes-file - <<EOF
Built from [$GITHUB_SHA](https://github.com/$repo/commit/$GITHUB_SHA).

- Android APK
- Unsigned iOS IPA (sign before installing)
- Offline tag catalog and version file
EOF

if [[ "$latest" != true ]]; then
  exit 0
fi

# Only the compatibility release is mutable. Existing installs and bookmarks
# use its literal tag. Skip identical files to avoid gaps during replacement.
legacy="repos/$repo/releases/tags/latest-build"
digests=$(gh api "$legacy" --jq '.assets[] | "\(.name) \(.digest)"')
for file in "${files[@]}"; do
  hash=$(sha256sum "$file")
  if ! grep -Fxq "${file##*/} sha256:${hash%% *}" <<<"$digests"; then
    gh release upload latest-build "$file" --repo "$repo" --clobber
  fi
done

legacy_id=$(gh api "$legacy" --jq .id)
gh api --silent --method PATCH "repos/$repo/releases/$legacy_id" \
  -f make_latest=false -f name="Compatibility downloads — $tag" \
  -f body="These files mirror [$tag]($url) for older download links. Use the versioned release for matching source code."
