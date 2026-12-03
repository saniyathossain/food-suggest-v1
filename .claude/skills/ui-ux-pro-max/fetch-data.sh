#!/usr/bin/env sh
# Restores this skill's search data (data/, 3 MB of upstream CSV and JSON catalogues). The data is not committed:
# it is third-party, regenerated upstream and reproducible from the pinned commit below. The rest of the skill
# (SKILL.md, references/, scripts/, LICENSE) is committed. Run once after cloning, and again after bumping COMMIT:
#   sh .claude/skills/ui-ux-pro-max/fetch-data.sh
set -eu

REPO="nextlevelbuilder/ui-ux-pro-max-skill"
COMMIT="8dcc92c1970fa40d204dcdcce42bda9862371501"
HERE=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

rm -rf "$HERE/data"
curl -fsSL --max-time 120 "https://codeload.github.com/$REPO/tar.gz/$COMMIT" \
  | tar -xz -C "$HERE" --strip-components=4 "ui-ux-pro-max-skill-$COMMIT/.claude/skills/ui-ux-pro-max/data"
echo "ui-ux-pro-max data restored from $REPO@$COMMIT"
