#!/usr/bin/env bash
# Publishes v0.2.1-test7 from an already-green run. Nothing here decides that a
# build is good: it takes the sha and the run id, and it refuses if the run is
# not a success on that sha.
set -euo pipefail

SHA="${1:?usage: release_test3.sh <full-sha> <run-id>}"
RUN="${2:?usage: release_test3.sh <full-sha> <run-id>}"
REPO=yousefgad-official/JOESPH
TAG=v0.2.1-test7
TOK=$(cat /home/sandbox/.vault/github-personal-access-token-235203/password)
API="https://api.github.com/repos/$REPO"
OUT=/tmp/joesph-release
mkdir -p "$OUT"

# 1. The run has to be green on this exact sha.
read -r status conclusion head < <(curl -s -H "Authorization: Bearer $TOK" "$API/actions/runs/$RUN" \
  | jq -r '"\(.status) \(.conclusion) \(.head_sha)"')
[ "$head" = "$SHA" ] || { echo "run $RUN is on $head, not $SHA"; exit 1; }
[ "$status" = completed ] && [ "$conclusion" = success ] || {
  echo "run $RUN is $status/$conclusion"; exit 1; }

# 2. The artifact.
ART=$(curl -s -H "Authorization: Bearer $TOK" "$API/actions/runs/$RUN/artifacts" \
  | jq -r '.artifacts[] | select(.name=="joesph-android") | .archive_download_url')
[ -n "$ART" ] || { echo "no joesph-android artifact on $RUN"; exit 1; }
curl -sL -H "Authorization: Bearer $TOK" "$ART" -o "$OUT/android.zip"
unzip -o -q "$OUT/android.zip" -d "$OUT/android"
APK=$(find "$OUT/android" -name 'app-arm64-v8a-release.apk' | head -1)
[ -n "$APK" ] || { echo "no arm64 apk in the artifact"; exit 1; }
cp "$APK" "$OUT/JOESPH-0.2.1-test7-arm64.apk"
SIZE=$(stat -c %s "$OUT/JOESPH-0.2.1-test7-arm64.apk")
SUM=$(sha256sum "$OUT/JOESPH-0.2.1-test7-arm64.apk" | cut -d' ' -f1)
printf '%s  %s\n' "$SUM" "JOESPH-0.2.1-test7-arm64.apk" > "$OUT/JOESPH-0.2.1-test7-arm64.apk.sha256"

# 3. Tag first, with the full sha: a short sha is refused.
git -C /tmp/joesph fetch -q origin main
git -C /tmp/joesph rev-parse "$SHA" >/dev/null
curl -s -X POST -H "Authorization: Bearer $TOK" "$API/git/refs" \
  -d "{\"ref\":\"refs/tags/$TAG\",\"sha\":\"$SHA\"}" -o "$OUT/tag.json" -w '%{http_code}\n'

# 4. The release, marked prerelease, with no target_commitish.
curl -s -X POST -H "Authorization: Bearer $TOK" "$API/releases" \
  -d "{\"tag_name\":\"$TAG\",\"name\":\"JOESPH 0.2.1 test7\",\"prerelease\":true,\"body\":\"$TAG on $SHA. Categories you write yourself, the API key in the settings, one type scale, and the documents section driven on the emulator.\"}" \
  -o "$OUT/release.json" -w '%{http_code}\n'
UPLOAD=$(jq -r '.upload_url' "$OUT/release.json" | sed 's/{?name,label}//')

# 5. The two assets.
curl -s -X POST -H "Authorization: Bearer $TOK" -H 'Content-Type: application/vnd.android.package-archive' \
  --data-binary "@$OUT/JOESPH-0.2.1-test7-arm64.apk" \
  "$UPLOAD?name=JOESPH-0.2.1-test7-arm64.apk" -o "$OUT/up1.json" -w 'apk %{http_code}\n'
curl -s -X POST -H "Authorization: Bearer $TOK" -H 'Content-Type: text/plain' \
  --data-binary "@$OUT/JOESPH-0.2.1-test7-arm64.apk.sha256" \
  "$UPLOAD?name=JOESPH-0.2.1-test7-arm64.apk.sha256" -o "$OUT/up2.json" -w 'sha %{http_code}\n'

# 6. The download an anonymous visitor gets.
curl -sIL "https://github.com/$REPO/releases/download/$TAG/JOESPH-0.2.1-test7-arm64.apk" \
  | grep -iE '^HTTP/|^content-length' | tail -4

printf 'SIZE=%s\nSHA256=%s\nAPK=%s\n' "$SIZE" "$SUM" "$OUT/JOESPH-0.2.1-test7-arm64.apk"
