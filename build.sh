#!/bin/sh
set -eu

REPO="freecoder/sbx-pi-rust"
WORKFLOW="build.yml"
EXPECTED_GH_USER="freecoder"

# 1. Check required CLI tools
for cmd in git gh; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command '$cmd' is not installed or not in PATH." >&2
        exit 1
    fi
done

# 2. Check Git repo & local author identity
if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "Error: Not inside a Git repository." >&2
    exit 1
fi

GIT_USER=$(git config user.name || true)
GIT_EMAIL=$(git config user.email || true)
if [ "$GIT_USER" != "$EXPECTED_GH_USER" ]; then
    echo "Error: Expected git user.name '$EXPECTED_GH_USER', got '${GIT_USER:-none}'." >&2
    exit 1
fi

# 3. Check GitHub CLI authentication & active account
if ! gh auth status >/dev/null 2>&1; then
    echo "Error: GitHub CLI is not authenticated. Run 'gh auth login'." >&2
    exit 1
fi

ACTIVE_GH_USER=$(gh api /user --jq '.login' 2>/dev/null || true)
if [ "$ACTIVE_GH_USER" != "$EXPECTED_GH_USER" ]; then
    echo "Error: Expected active gh user '$EXPECTED_GH_USER', got '${ACTIVE_GH_USER:-none}'. Run 'gh auth switch'." >&2
    exit 1
fi

# 4. Check uncommitted changes warning
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
    echo "Warning: You have uncommitted tracked changes (remote workflow builds from pushed 'main')."
fi

# 5. Check workflow & Docker Hub secrets exist on GitHub
if [ ! -f ".github/workflows/${WORKFLOW}" ]; then
    echo "Error: .github/workflows/${WORKFLOW} not found." >&2
    exit 1
fi

SECRETS=$(gh secret list -R "$REPO" 2>/dev/null || true)
for secret in DOCKER_USERNAME DOCKER_TOKEN; do
    if ! printf '%s\n' "$SECRETS" | grep -q "^${secret}[[:space:]]"; then
        echo "Error: Missing GitHub Actions secret '${secret}' on ${REPO}." >&2
        exit 1
    fi
done

echo "✓ Tools:      git, gh"
echo "✓ Git user:   ${GIT_USER} <${GIT_EMAIL}>"
echo "✓ GH auth:    ${ACTIVE_GH_USER}"
echo "✓ Repo/Sec:   ${REPO} (DOCKER_USERNAME, DOCKER_TOKEN set)"
echo ""
echo "Trigger build:"
echo "  gh workflow run ${WORKFLOW} -R ${REPO}"
echo ""
echo "Watch latest run:"
echo "  gh run watch -R ${REPO}"

