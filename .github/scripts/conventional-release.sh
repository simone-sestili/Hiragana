#!/usr/bin/env bash
# Computes the next semantic version from Conventional Commits.
#
# Usage: conventional-release.sh <current-version> <git-range> <notes-file>
#
#   current-version  value of `version:` in pubspec.yaml (MAJOR.MINOR.PATCH[+BUILD])
#   git-range        commits to inspect, for example v1.3.0..HEAD
#   notes-file       where the release notes (markdown) are written
#
# Prints `key=value` lines (level, version, build, tag) on stdout, ready to be
# appended to $GITHUB_OUTPUT. `level` is one of major, minor, patch or none.
#
# Bump rules:
#   major  `type!:` subject, or a `BREAKING CHANGE:` footer
#   minor  `feat:`
#   patch  `fix:`, `perf:`, `revert:`
#   none   everything else (build, chore, ci, docs, refactor, style, test, ...)
set -euo pipefail

current="${1:?current version is required}"
range="${2:?git range is required}"
notes_file="${3:?notes file is required}"

base="${current%%+*}"
build=0
if [[ "$current" == *+* ]]; then
  build="${current#*+}"
fi
if [[ ! "$base" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  echo "Unsupported version in pubspec.yaml: $current" >&2
  exit 1
fi
major="${BASH_REMATCH[1]}"
minor="${BASH_REMATCH[2]}"
patch="${BASH_REMATCH[3]}"

breaking_notes=()
feature_notes=()
fix_notes=()
perf_notes=()
level=none

raise() {
  case "$1" in
    major) level=major ;;
    minor) [[ "$level" == major ]] || level=minor ;;
    patch) [[ "$level" == none ]] && level=patch ;;
  esac
  return 0
}

subject_re='^([a-z]+)(\(([^)]+)\))?(!)?: (.+)$'

while IFS= read -r -d $'\x1e' record; do
  record="${record#$'\n'}"
  [[ -n "$record" ]] || continue
  subject="${record%%$'\x1f'*}"
  body="${record#*$'\x1f'}"

  [[ "$subject" =~ $subject_re ]] || continue
  type="${BASH_REMATCH[1]}"
  scope="${BASH_REMATCH[3]}"
  bang="${BASH_REMATCH[4]}"
  description="${BASH_REMATCH[5]}"

  line="- ${description}"
  [[ -n "$scope" ]] && line="- **${scope}:** ${description}"

  is_breaking=false
  [[ -n "$bang" ]] && is_breaking=true
  if printf '%s\n' "$body" | grep -Eq '^BREAKING[ -]CHANGE: '; then
    is_breaking=true
  fi

  if $is_breaking; then
    raise major
    breaking_notes+=("$line")
  fi

  case "$type" in
    feat)
      raise minor
      feature_notes+=("$line")
      ;;
    fix | revert)
      raise patch
      fix_notes+=("$line")
      ;;
    perf)
      raise patch
      perf_notes+=("$line")
      ;;
  esac
done < <(git log --format='%s%x1f%b%x1e' "$range")

case "$level" in
  major) major=$((major + 1)); minor=0; patch=0 ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  patch) patch=$((patch + 1)) ;;
esac

version="${major}.${minor}.${patch}"
next_build="$build"
if [[ "$level" != none ]]; then
  next_build=$((build + 1))
fi

section() {
  local title="$1"
  shift
  (($# > 0)) || return 0
  printf '## %s\n\n' "$title"
  printf '%s\n' "$@"
  printf '\n'
}

{
  section "Breaking changes" "${breaking_notes[@]}"
  section "Features" "${feature_notes[@]}"
  section "Bug fixes" "${fix_notes[@]}"
  section "Performance" "${perf_notes[@]}"
} >"$notes_file"

echo "level=${level}"
echo "version=${version}"
echo "build=${next_build}"
echo "tag=v${version}"
