#!/usr/bin/env bash
# Assemble the site into `_site/`:
#   /            site/index.html            (title page)
#   /reference/  reference/.lake/build/doc  (doc-gen4, built by `lake build NumLean:docs` in reference/)
#   /manual/     `lake exe generate-manual`
#   /blog/       `lake exe generate-blog`
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f reference/.lake/build/doc/index.html ]; then
  echo "no reference docs: run 'lake build NumLean:docs' in reference/ first" >&2
  exit 1
fi

scripts/gen_blog_posts.sh
lake exe generate-manual --output _out/manual
lake exe generate-blog --output _out/blog

rm -rf _site
mkdir _site
cp site/index.html _site/index.html
cp -r reference/.lake/build/doc _site/reference
cp -r _out/manual/html-multi _site/manual
cp -r _out/blog/blog _site/blog
[ ! -d _out/blog/-verso-data ] || cp -r _out/blog/-verso-data _site/-verso-data
touch _site/.nojekyll
du -sh _site/* | sed 's/^/  /'
echo "site in _site/"
