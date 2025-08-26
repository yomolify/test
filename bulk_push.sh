#!/usr/bin/env bash
set -euo pipefail

# ====== SETTINGS ======
VISIBILITY="private"   # "private" or "public"
PUSH_BRANCH="main"
# ======================

# Get your GitHub username from gh
GH_USER="$(gh api user -q .login)"

# A minimal .gitignore template (expand as needed)
read -r -d '' DEFAULT_GITIGNORE <<'EOF'
# OS
.DS_Store
Thumbs.db

# Node/JS
node_modules/
dist/
.build/
.next/
out/
coverage/
npm-debug.log*
yarn-debug.log*
yarn-error.log*
pnpm-debug.log*
.eslintcache

# Python
__pycache__/
*.pyc
.env
.venv
venv/

# General
*.log
*.tmp
*.swp
EOF
echo "✅ Done! All folders processed."

shopt -s nullglob
for dir in */ ; do
  # Skip non-directories just in case
  [[ -d "$dir" ]] || continue

  # Normalize repo name (strip trailing slash)
  REPO_NAME="${dir%/}"

  echo "=== Processing: $REPO_NAME ==="
  pushd "$dir" > /dev/null

  # If no .gitignore, create a basic one
  if [[ ! -f .gitignore ]]; then
    echo "$DEFAULT_GITIGNORE" > .gitignore
  fi

  # Init repo if missing
  if [[ ! -d .git ]]; then
    git init
    # Set main branch if not global
    git checkout -b "$PUSH_BRANCH" 2>/dev/null || git branch -M "$PUSH_BRANCH"
  else
    # Ensure current branch is main
    CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)
    if [[ "$CURRENT_BRANCH" != "$PUSH_BRANCH" ]]; then
      git branch -M "$PUSH_BRANCH"
    fi
  fi

  # Basic README if missing
  if [[ ! -f README.md ]]; then
    echo "# $REPO_NAME" > README.md
  fi

  # First commit if repo is empty
  if ! git rev-parse --quiet --verify HEAD >/dev/null; then
    git add .
    git commit -m "Initial commit"
  fi

  # If no "origin", create GitHub repo & push
  if ! git remote get-url origin >/dev/null 2>&1; then
    echo "Creating GitHub repo $GH_USER/$REPO_NAME ($VISIBILITY)…"
    # --source=. picks current folder, --push does initial push
    gh repo create "$GH_USER/$REPO_NAME" --"$VISIBILITY" --source=. --remote=origin --push
  else
    # Origin exists; ensure it’s SSH and push
    ORIGIN_URL="$(git remote get-url origin)"
    if [[ "$ORIGIN_URL" != git@github.com:* ]]; then
      git remote set-url origin "git@github.com:$GH_USER/$REPO_NAME.git"
    fi
    git push -u origin "$PUSH_BRANCH"
  fi

  popd > /dev/null
done

echo "✅ Done! All folders processed."
