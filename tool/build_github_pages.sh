#!/usr/bin/env bash
# Builds the NeuroTrack website into ./github-pages, ready to upload to GitHub Pages:
#
#   /                  the NeuroTrack web app (Flutter)
#   /privacy-policy/   the privacy policy            ← source: web/privacy-policy/
#   /delete-account/   account deletion on the web   ← source: web/delete-account/
#
# Upload the *contents* of github-pages/ to the root of the branch GitHub Pages
# serves. The base href is relative, so the same folder works at
# https://<user>.github.io/<repo>/, on a custom domain or on Firebase Hosting.
#
# Usage: tool/build_github_pages.sh [extra flutter build web flags]
#   e.g. tool/build_github_pages.sh --dart-define=SITE_URL=https://example.github.io/NeuroTrack/
set -euo pipefail
cd "$(dirname "$0")/.."

if grep -rlq -e '{{CONTACT_EMAIL}}' -e '{{DEVELOPER_NAME}}' web/privacy-policy web/delete-account; then
  echo "⚠️  Fill in {{CONTACT_EMAIL}} and {{DEVELOPER_NAME}} in web/privacy-policy/ and web/delete-account/ before publishing." >&2
fi

flutter build web --release "$@"

out=github-pages
rm -rf "$out"
cp -R build/web "$out"
rm -f "$out/.last_build_id"
# Debug symbols for crash stack traces; browsers never load them.
find "$out" -name "*.symbols" -delete

# Load the app's files from wherever index.html is served, not the domain root.
perl -pi -e 's|<base href="/">|<base href="./">|' "$out/index.html"
grep -q '<base href="./">' "$out/index.html" || { echo "Couldn't set a relative base href in $out/index.html" >&2; exit 1; }

# Serve every file as-is: no Jekyll processing on GitHub Pages.
touch "$out/.nojekyll"

echo "✅ Website ready in $out/ ($(du -sh "$out" | cut -f1)). Upload its contents to your GitHub Pages branch."
