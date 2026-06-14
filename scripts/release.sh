#!/usr/bin/env bash
set -euo pipefail

REPO="bir/jsonic"
BRANCH="main"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

usage() {
  cat <<EOF
Usage: $(basename "$0") <version> [options]

Tag and publish a GitHub release for Jsonic.

The CI workflow (release.yml) builds all platform artifacts automatically.
This script handles the tag, release notes, and pre-release/draft settings.

ARGUMENTS
  version       SemVer (e.g. 1.2.3) — prefixed with 'v' automatically

OPTIONS
  -d, --desc <text>    Release description (text or \`@file\` to read from file)
  -t, --title <text>   Release title (default: "v<version>")
  -p, --prerelease     Mark as pre-release
  -D, --draft          Create as draft first
  --dry-run            Print what would be done without publishing
  -h, --help           Show this help

EXAMPLES
  $(basename "$0") 1.2.3 -d "Bug fixes and performance improvements"
  $(basename "$0") 1.2.3 -d @CHANGELOG.md --prerelease
EOF
  exit 0
}

# ─── Parse args ───────────────────────────────────────────────────────────────
VERSION=""
DESC=""
TITLE=""
PRERELEASE=""
DRAFT=""
DRY_RUN=false

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--desc)        DESC="$2"; shift 2 ;;
    -t|--title)       TITLE="$2"; shift 2 ;;
    -p|--prerelease)  PRERELEASE="--prerelease"; shift ;;
    -D|--draft)       DRAFT="--draft"; shift ;;
    --dry-run)        DRY_RUN=true; shift ;;
    -h|--help)        usage ;;
    -*)
      echo -e "${RED}Unknown option: $1${NC}" >&2; exit 1 ;;
    *)
      [[ -z "$VERSION" ]] && VERSION="$1" || { echo -e "${RED}Unexpected: $1${NC}" >&2; exit 1; }
      shift ;;
  esac
done

[[ -z "$VERSION" ]] && { echo -e "${RED}Error: version required${NC}" >&2; usage; }

TAG="v${VERSION#v}"
TITLE="${TITLE:-$TAG}"

# ─── Checks ───────────────────────────────────────────────────────────────────
git rev-parse --git-dir > /dev/null 2>&1 || { echo -e "${RED}Not a git repo${NC}" >&2; exit 1; }
command -v gh &> /dev/null || { echo -e "${RED}Install GitHub CLI (gh)${NC}" >&2; exit 1; }
gh auth status &> /dev/null || { echo -e "${RED}Run: gh auth login${NC}" >&2; exit 1; }

# ─── Confirm ──────────────────────────────────────────────────────────────────
echo -e "${CYAN}═══ Jsonic Release ${YELLOW}$TAG${CYAN} ═══${NC}"
echo ""
echo -e "  ${GREEN}Target:${NC}  $REPO:$BRANCH"
echo -e "  ${GREEN}Tag:${NC}     $TAG"
echo -e "  ${GREEN}Title:${NC}   $TITLE"
[[ -n "$DESC" ]] && echo -e "  ${GREEN}Desc:${NC}    $DESC"
echo -e "  ${GREEN}Flags:${NC}   ${PRERELEASE:-} ${DRAFT:-}"
echo ""

if [[ "$DRY_RUN" == true ]]; then
  echo -e "${YELLOW}─── Dry run — no changes made ───${NC}"
  exit 0
fi

read -rp "Proceed? [y/N] " confirm
[[ "$confirm" != "y" && "$confirm" != "Y" ]] && { echo -e "${YELLOW}Cancelled${NC}"; exit 0; }

# ─── Create and push tag ──────────────────────────────────────────────────────
echo -e "${GREEN}[1/3]${NC} Pulling latest $BRANCH..."
git checkout "$BRANCH"
git pull origin "$BRANCH"

echo -e "${GREEN}[2/3]${NC} Creating tag $TAG..."
git tag -f "$TAG" 2>/dev/null || git tag "$TAG"
git push origin "$TAG"

# ─── Create / update release ──────────────────────────────────────────────────
echo -e "${GREEN}[3/3]${NC} Creating GitHub release..."

GH_ARGS=(--repo "$REPO" --title "$TITLE")

if [[ -n "$DESC" ]]; then
  if [[ "$DESC" == @* ]]; then
    GH_ARGS+=(--notes-file "${DESC#@}")
  else
    GH_ARGS+=(--notes "$DESC")
  fi
fi

[[ -n "$PRERELEASE" ]] && GH_ARGS+=("$PRERELEASE")
[[ -n "$DRAFT" ]] && GH_ARGS+=("$DRAFT")

# Create the release. If the tag push triggered the CI workflow and it already
# created a release, this will fail — in that case, edit the existing release.
if ! gh release create "$TAG" "${GH_ARGS[@]}" 2>/dev/null; then
  echo -e "  ${YELLOW}Release exists, updating...${NC}"
  EDIT_ARGS=(--repo "$REPO" --title "$TITLE")
  [[ -n "$DESC" ]] && EDIT_ARGS+=(--notes "$DESC")
  [[ -n "$DRAFT" ]] && EDIT_ARGS+=(--draft)
  [[ -n "$PRERELEASE" ]] && EDIT_ARGS+=(--prerelease)
  gh release edit "$TAG" "${EDIT_ARGS[@]}"
fi

echo ""
echo -e "${GREEN}✔ Release $TAG ready!${NC}"
echo -e "  ${CYAN}https://github.com/$REPO/releases/tag/$TAG${NC}"
