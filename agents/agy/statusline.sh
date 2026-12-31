#!/usr/bin/env bash

set -euo pipefail

# ─── ANSI Helpers (Standard 16-color palette only) ───────────────────────────
R="\033[0m"         # Reset
B="\033[1m"         # Bold
D="\033[2m"         # Dim
I="\033[3m"         # Italic

# Foreground accents (Standard 16 colors)
FG_BLACK="\033[30m"
FG_RED="\033[31m"
FG_GREEN="\033[32m"
FG_YELLOW="\033[33m"
FG_BLUE="\033[34m"
FG_MAGENTA="\033[35m"
FG_CYAN="\033[36m"
FG_WHITE="\033[37m"

FG_GRAY="\033[90m"
FG_BRIGHT_RED="\033[91m"
FG_BRIGHT_GREEN="\033[92m"
FG_BRIGHT_YELLOW="\033[93m"
FG_BRIGHT_BLUE="\033[94m"
FG_BRIGHT_MAGENTA="\033[95m"
FG_BRIGHT_CYAN="\033[96m"
FG_BRIGHT_WHITE="\033[97m"

# Number Highlight Color
NUM_COLOR="${FG_BRIGHT_WHITE}${B}"

# ─── Parse JSON from stdin (Single jq pass for performance) ──────────────────
# Keep COLS (.terminal_width // 80) as the final line so $(...) never strips
# trailing newlines from empty string fields above it.
{
  read -r STATE || true
  read -r USED_PCT || true
  read -r VCS_BRANCH || true
  read -r VCS_DIRTY || true
  read -r SANDBOX || true
  read -r ARTIFACTS || true
  read -r SUBAGENTS || true
  read -r BG_TASKS || true
  read -r MODEL || true
  read -r QUOTA_5H || true
  read -r RESET_5H || true
  read -r QUOTA_WK || true
  read -r RESET_WK || true
  read -r QUOTA_OTHER || true
  read -r RESET_OTHER || true
  read -r PROJECT || true
  read -r COLS || true
} <<< "$(
  jq -r '
    (.agent_state // "idle"),
    (.context_window.used_percentage // 0),
    (.vcs.branch // ""),
    (.vcs.dirty // false),
    (.sandbox.enabled // false),
    (.artifact_count // 0),
    (if .subagents | type == "array" then (.subagents | length) else 0 end),
    (.task_count // 0),
    (.model.display_name // ""),
    (try (if .quota["gemini-5h"].remaining_fraction != null then ((.quota["gemini-5h"].remaining_fraction * 1000 | round) / 10) else "" end) catch ""),
    (try (if .quota["gemini-5h"].reset_in_seconds != null then (.quota["gemini-5h"].reset_in_seconds | floor) else "" end) catch ""),
    (try (if .quota["gemini-weekly"].remaining_fraction != null then ((.quota["gemini-weekly"].remaining_fraction * 1000 | round) / 10) else "" end) catch ""),
    (try (if .quota["gemini-weekly"].reset_in_seconds != null then (.quota["gemini-weekly"].reset_in_seconds | floor) else "" end) catch ""),
    (try (([.quota // {} | to_entries[] | select(.key != "gemini-5h" and .key != "gemini-weekly" and (.key | startswith("gemini")) and (.value.remaining_fraction != null)) | ((.value.remaining_fraction * 1000 | round) / 10)][0]) // "") catch ""),
    (try (([.quota // {} | to_entries[] | select(.key != "gemini-5h" and .key != "gemini-weekly" and (.key | startswith("gemini")) and (.value.remaining_fraction != null)) | (.value.reset_in_seconds // "")][0]) | if type == "number" then floor else "" end) catch ""),
    ((if (.project | type) == "object" then .project.name else null end) // .project_name // (if (.project | type) == "string" then .project else "" end)),
    (.terminal_width // 80)
  ' 2>/dev/null || printf "idle\n0\n\nfalse\nfalse\n0\n0\n0\n\n\n\n\n\n\n\n\n80\n"
)"

STATE=${STATE:-idle}
USED_PCT=${USED_PCT:-0}
ARTIFACTS=${ARTIFACTS:-0}
SUBAGENTS=${SUBAGENTS:-0}
BG_TASKS=${BG_TASKS:-0}
COLS=${COLS:-80}

# ─── Computed Values ─────────────────────────────────────────────────────────
# Use LC_NUMERIC=C to prevent bash printf errors in locales that use commas for decimals
PCT_FMT=$(LC_NUMERIC=C printf "%.1f" "$USED_PCT")
PCT_INT=${USED_PCT%.*}; PCT_INT=${PCT_INT:-0}

if [ "$PCT_INT" -ge 90 ]; then
  CTX_COLOR="${FG_BRIGHT_RED}${B}"
elif [ "$PCT_INT" -ge 60 ]; then
  CTX_COLOR="${FG_BRIGHT_YELLOW}${B}"
else
  CTX_COLOR="${NUM_COLOR}"
fi

format_reset_label() {
  local reset_sec="${1:-}"
  local fallback="${2:-}"
  if [ -n "$reset_sec" ] && [ "$reset_sec" -gt 0 ] 2>/dev/null; then
    local d=$((reset_sec / 86400))
    local h=$(( (reset_sec % 86400) / 3600 ))
    local m=$(( (reset_sec % 3600) / 60 ))
    if [ "$d" -gt 0 ]; then
      printf "%dd%dh" "$d" "$h"
    elif [ "$h" -gt 0 ]; then
      printf "%dh%dm" "$h" "$m"
    else
      printf "%dm" "$m"
    fi
  else
    printf "%s" "$fallback"
  fi
}

format_quota_pct() {
  local raw="$1"
  local fmt int color
  fmt=$(LC_NUMERIC=C printf "%.1f" "$raw")
  int=${raw%.*}; int=${int:-0}
  if [ "$int" -le 10 ]; then
    color="${FG_BRIGHT_RED}${B}"
  elif [ "$int" -le 40 ]; then
    color="${FG_BRIGHT_YELLOW}${B}"
  else
    color="${NUM_COLOR}"
  fi
  printf "%s%s%%%s" "$color" "$fmt" "$R"
}

QUOTA_ITEMS=""
if [ -n "$QUOTA_WK" ]; then
  LBL_WK=$(format_reset_label "$RESET_WK" "7d")
  QUOTA_ITEMS="${FG_GRAY}${LBL_WK} $(format_quota_pct "$QUOTA_WK")"
fi
if [ -n "$QUOTA_5H" ]; then
  LBL_5H=$(format_reset_label "$RESET_5H" "5h")
  if [ -n "$QUOTA_ITEMS" ]; then
    QUOTA_ITEMS="${QUOTA_ITEMS} ${FG_GRAY}${LBL_5H} $(format_quota_pct "$QUOTA_5H")"
  else
    QUOTA_ITEMS="${FG_GRAY}${LBL_5H} $(format_quota_pct "$QUOTA_5H")"
  fi
fi
if [ -z "$QUOTA_ITEMS" ] && [ -n "$QUOTA_OTHER" ]; then
  LBL_OTHER=$(format_reset_label "$RESET_OTHER" "")
  if [ -n "$LBL_OTHER" ]; then
    QUOTA_ITEMS="${FG_GRAY}${LBL_OTHER} $(format_quota_pct "$QUOTA_OTHER")"
  else
    QUOTA_ITEMS="$(format_quota_pct "$QUOTA_OTHER")"
  fi
fi

# ─── State Indicator (No background colors) ──────────────────────────────────
case "$STATE" in
  idle)     S="${FG_BRIGHT_GREEN}${B}● READY${R}" ;;
  thinking) S="${FG_BRIGHT_YELLOW}${B}◆ THINKING${R}" ;;
  working)  S="${FG_BRIGHT_CYAN}${B}⚙ WORKING${R}" ;;
  tool_use) S="${FG_BRIGHT_MAGENTA}${B}🔧 TOOL${R}" ;;
  *)        S="${FG_WHITE}${B}⏳ $(echo "$STATE" | tr '[:lower:]' '[:upper:]')${R}" ;;
esac

# ─── Project ─────────────────────────────────────────────────────────────────
P=""
if [ -n "$PROJECT" ]; then
  P="${FG_GRAY} ╱ ${FG_BRIGHT_CYAN}${B}${PROJECT}${R}"
fi

# ─── VCS Branch ──────────────────────────────────────────────────────────────
V=""
if [ -n "$VCS_BRANCH" ]; then
  if [ "$VCS_DIRTY" = "true" ]; then
    V="${FG_GRAY} ╱ ${FG_BRIGHT_RED}${VCS_BRANCH}${FG_BRIGHT_YELLOW}*${R}"
  else
    V="${FG_GRAY} ╱ ${FG_BRIGHT_BLUE}${VCS_BRANCH}${R}"
  fi
fi

# ─── Model ───────────────────────────────────────────────────────────────────
M=""
if [ -n "$MODEL" ]; then
  M="${FG_GRAY} ╱ ${FG_BRIGHT_MAGENTA}${I}${MODEL}${R}"
fi

# ─── Sandbox Badge ───────────────────────────────────────────────────────────
if [ "$SANDBOX" = "true" ]; then
  SB="${FG_GRAY}sandbox ${FG_BRIGHT_GREEN}${B}ON${R}"
else
  SB="${FG_GRAY}sandbox off${R}"
fi

# ─── Separators ──────────────────────────────────────────────────────────────
DOT="${FG_GRAY} · ${R}"

# ─── Stats ───────────────────────────────────────────────────────────────────
CTX="${FG_GRAY}ctx ${CTX_COLOR}${PCT_FMT}%${R}"
if [ -n "$QUOTA_ITEMS" ]; then
  QUOTA_SEG="${DOT}${FG_GRAY}quota ${QUOTA_ITEMS}"
else
  QUOTA_SEG=""
fi

EXTRAS=""
if [ "$ARTIFACTS" -gt 0 ]; then
  EXTRAS="${EXTRAS}${DOT}${FG_GRAY}artifacts ${NUM_COLOR}${ARTIFACTS}${R}"
fi
if [ "$SUBAGENTS" -gt 0 ]; then
  EXTRAS="${EXTRAS}${DOT}${FG_GRAY}subagents ${NUM_COLOR}${SUBAGENTS}${R}"
fi
if [ "$BG_TASKS" -gt 0 ]; then
  EXTRAS="${EXTRAS}${DOT}${FG_GRAY}tasks ${NUM_COLOR}${BG_TASKS}${R}"
fi

# ─── Output ──────────────────────────────────────────────────────────────────
LINE1="${S}${P}${M}${V}"
LINE2=" ${CTX}${QUOTA_SEG}${EXTRAS}${DOT}${SB}"

if [ "$COLS" -ge 120 ]; then
  # Wide: single line
  echo -e "${LINE1}${FG_GRAY}  │  ${R}${LINE2}"
elif [ "$COLS" -ge 80 ]; then
  # Medium: two-line layout with border
  echo -e "${FG_GRAY}╭─${R} ${LINE1}"
  echo -e "${FG_GRAY}╰─${R}${LINE2}"
else
  # Narrow: compact two-line, minimal chrome
  NARROW_TASKS=""
  if [ "$BG_TASKS" -gt 0 ]; then
    NARROW_TASKS="${DOT}${FG_GRAY}tasks ${NUM_COLOR}${BG_TASKS}${R}"
  fi
  echo -e "${S}${P}${M}"
  echo -e "${CTX}${QUOTA_SEG}${NARROW_TASKS}"
fi
