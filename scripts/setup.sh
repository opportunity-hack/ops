#!/usr/bin/env bash
# OHack Ops repo bootstrap
# Requires: gh CLI authenticated (`gh auth status`)
#
# Usage:
#   ./scripts/setup.sh                  # interactive, walks you through
#   ./scripts/setup.sh --yes            # non-interactive, run everything
#   ./scripts/setup.sh --skip-repo      # repo already exists, just labels/milestones/issues
#
set -euo pipefail

REPO="${REPO:-opportunity-hack/ops}"
SKIP_REPO=false
ASSUME_YES=false

for arg in "$@"; do
  case "$arg" in
    --yes|-y) ASSUME_YES=true ;;
    --skip-repo) SKIP_REPO=true ;;
    --repo=*) REPO="${arg#*=}" ;;
    *) echo "Unknown arg: $arg"; exit 1 ;;
  esac
done

confirm() {
  $ASSUME_YES && return 0
  read -r -p "$1 [y/N] " response
  [[ "$response" =~ ^[Yy]$ ]]
}

require() {
  command -v "$1" >/dev/null 2>&1 || { echo "❌ Missing: $1"; exit 1; }
}

require gh
require jq

echo "🔍 Checking gh auth..."
gh auth status >/dev/null 2>&1 || { echo "❌ Run: gh auth login"; exit 1; }

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# ─────────────────────────────────────────────────────────────────
# 1. Create repo (optional)
# ─────────────────────────────────────────────────────────────────
if ! $SKIP_REPO; then
  if gh repo view "$REPO" >/dev/null 2>&1; then
    echo "✅ Repo $REPO already exists"
  else
    if confirm "Create $REPO as a public repo?"; then
      gh repo create "$REPO" --public \
        --description "Opportunity Hack — operations, planned in public" \
        --homepage "https://ohack.dev"
      echo "✅ Created $REPO"
      git init -q
      git remote add origin "https://github.com/$REPO.git" 2>/dev/null || true
      git checkout -b main 2>/dev/null || git checkout main
      git add .
      git -c user.email="ops@ohack.dev" -c user.name="OHack" commit -qm "Initial ops repo scaffold"
      git push -u origin main
    else
      echo "Skipping repo creation. Pass --skip-repo if it already exists."
      exit 0
    fi
  fi
fi

# ─────────────────────────────────────────────────────────────────
# 2. Labels
# ─────────────────────────────────────────────────────────────────
echo ""
echo "🏷  Creating labels..."

# Format: name|color|description
LABELS=(
  "area:hackathon-fall-2026|1f6feb|Fall 2026 hackathon (Nov 14–15)"
  "area:hackathon-spring-2027|1f6feb|Spring 2027 hackathon"
  "area:mentors|0969da|Mentor recruitment, screening, engagement"
  "area:judges|0969da|Judge recruitment, screening, engagement"
  "area:nonprofits|0969da|Nonprofit partner pipeline"
  "area:sponsors|0969da|Sponsorship, donations, fundraising"
  "area:community|8250df|Slack, contributors, third place"
  "area:infra|6e7781|ohack.dev, auth, hosting, multi-tenant"
  "area:marketing|d4a72c|Outreach, social, brand"
  "area:governance|6e7781|501c3 admin, org policies, decisions"
  "area:product-planning-tool|1f883d|Multi-tenant hackathon planning product"
  "area:product-app-flow|1f883d|Nonprofit application flow product"
  "area:analytics|6e7781|Funnels, dashboards, impact metrics"
  "type:task|ededed|Concrete thing to do"
  "type:bug|d73a4a|Something is broken"
  "type:decision|fbca04|Needs a call before it can move"
  "type:experiment|c2e0c6|Try something, measure, decide"
  "type:retro-action|f9d0c4|Action item from a hackathon retrospective"
  "help-wanted|008672|Open to outside contributors"
  "good-first-task|7057ff|Well-scoped, great entry point"
  "mentor-needed|cfd3d7|Needs OHack core team mentorship to unblock"
  "nonprofit-input-needed|fef2c0|Waiting on input from a nonprofit partner"
  "priority:p0|b60205|Drop everything"
  "priority:p1|d93f0b|Important, this quarter"
  "priority:p2|fbca04|Nice to have, when time allows"
)

for entry in "${LABELS[@]}"; do
  IFS='|' read -r name color desc <<< "$entry"
  gh label create "$name" --color "$color" --description "$desc" --repo "$REPO" --force >/dev/null
  echo "  ✓ $name"
done

# ─────────────────────────────────────────────────────────────────
# 3. Milestones
# ─────────────────────────────────────────────────────────────────
echo ""
echo "🎯 Creating milestones..."

create_milestone() {
  local title="$1"
  local description="$2"
  local due="${3:-}"
  local body
  body=$(jq -n --arg t "$title" --arg d "$description" --arg due "$due" \
    '{title: $t, description: $d} + (if $due == "" then {} else {due_on: $due} end)')
  # Idempotent: skip if exists
  existing=$(gh api "repos/$REPO/milestones" --jq ".[] | select(.title==\"$title\") | .number" || true)
  if [[ -n "$existing" ]]; then
    echo "  ✓ $title (exists)"
  else
    gh api "repos/$REPO/milestones" --method POST --input - <<< "$body" >/dev/null
    echo "  ✓ $title"
  fi
}

create_milestone "Fall 2026 Hackathon" "Nov 14–15 at ASU Tooker eSpaces" "2026-11-15T23:59:59Z"
create_milestone "Spring 2027 Hackathon" "Date TBD" ""
create_milestone "Q3 2026 Always-on" "Now → September 2026" "2026-09-30T23:59:59Z"
create_milestone "Q4 2026 Always-on" "October → December 2026" "2026-12-31T23:59:59Z"
create_milestone "Roadmap" "Long-term, no fixed date" ""

# ─────────────────────────────────────────────────────────────────
# 4. Issues
# ─────────────────────────────────────────────────────────────────
echo ""
echo "📝 Creating issues..."

# Format: file|title|labels|milestone
ISSUES=(
  "01-fall-2026-dates.md|Lock Fall 2026 dates: Nov 14–15 at ASU Tooker eSpaces|area:hackathon-fall-2026,type:task,priority:p0|Fall 2026 Hackathon"
  "02-replace-devpost.md|Replace DevPost — design custom submission and judging tool|area:hackathon-fall-2026,area:product-planning-tool,type:decision,priority:p0,help-wanted|Fall 2026 Hackathon"
  "03-recruit-fall-judges.md|Recruit ~30 judges for Fall 2026 (target 20+ active)|area:hackathon-fall-2026,area:judges,type:task,priority:p1|Fall 2026 Hackathon"
  "04-recruit-fall-mentors.md|Recruit and screen mentors for Fall 2026|area:hackathon-fall-2026,area:mentors,type:task,priority:p1|Fall 2026 Hackathon"
  "05-fall-nonprofit-intake.md|Open ohack.dev nonprofit intake for Fall 2026 cohort|area:hackathon-fall-2026,area:nonprofits,type:task,priority:p0|Fall 2026 Hackathon"
  "06-fall-sponsor-outreach.md|Sponsor outreach for Fall 2026|area:hackathon-fall-2026,area:sponsors,type:task,priority:p1|Fall 2026 Hackathon"
  "07-spring-retro-actions.md|Tracking: Spring 2026 retro action items|area:hackathon-fall-2026,type:retro-action,priority:p1|Fall 2026 Hackathon"
  "08-recorded-video-demos.md|Require recorded video demos for Fall 2026 submissions|area:hackathon-fall-2026,type:retro-action,priority:p2,good-first-task|Fall 2026 Hackathon"
  "09-presentation-template.md|Mandatory presentation template for Fall 2026|area:hackathon-fall-2026,type:retro-action,priority:p2,good-first-task|Fall 2026 Hackathon"
  "10-ai-primer-kickoff.md|AI tools primer at Fall 2026 kickoff|area:hackathon-fall-2026,area:community,type:task,priority:p2|Fall 2026 Hackathon"
  "11-volunteer-pipeline.md|Define volunteer contributor application + vetting flow|area:community,area:governance,type:decision,priority:p0|Q3 2026 Always-on"
  "12-contributor-onboarding.md|Write contributor onboarding doc|area:community,type:task,priority:p1,good-first-task|Q3 2026 Always-on"
  "13-linkedin-launch-post.md|LinkedIn launch post: OHack now plans in public|area:marketing,area:community,type:task,priority:p0|Q3 2026 Always-on"
  "14-discussions-launch.md|Open GitHub Discussions and write welcome post|area:community,type:task,priority:p0,good-first-task|Q3 2026 Always-on"
  "15-prd-planning-tool.md|PRD: Hackathon planning tool|area:product-planning-tool,type:decision,priority:p1,help-wanted|Roadmap"
  "16-srd-multitenant.md|SRD: Multi-tenant primitives for OHack products|area:infra,area:product-planning-tool,type:decision,priority:p1,help-wanted|Roadmap"
  "17-propelauth-roles.md|PropelAuth per-hackathon admin role design|area:infra,type:decision,priority:p1|Roadmap"
  "18-export-runbook.md|Export Trello/Sheets run-of-show into product spec|area:product-planning-tool,type:task,priority:p2,good-first-task|Roadmap"
  "19-planner-wireframes.md|UX wireframes for hackathon planner|area:product-planning-tool,type:task,priority:p2,help-wanted|Roadmap"
  "20-prd-app-coaching.md|PRD: AI-driven nonprofit application coaching|area:product-app-flow,area:nonprofits,type:decision,priority:p1,help-wanted|Roadmap"
  "21-app-funnel-analysis.md|Analyze nonprofit application dropoff funnel|area:analytics,area:nonprofits,type:experiment,priority:p1,good-first-task|Q4 2026 Always-on"
  "22-root-problem-flow.md|Design root-problem extraction conversation flow|area:product-app-flow,type:experiment,priority:p2|Roadmap"
  "23-multitenant-principles.md|Multi-tenant principles doc (free tier rules, grandfathering)|area:governance,area:infra,type:decision,priority:p2|Roadmap"
  "24-evs-multitenant.md|EVS multi-tenant conversion plan|area:infra,type:task,priority:p2|Roadmap"
  "25-givebutter-retention.md|GiveButter donor retention — monthly touch program|area:sponsors,type:task,priority:p1,good-first-task|Q3 2026 Always-on"
  "26-az-tech-outreach.md|AZ tech sponsor outreach list (Microchip, Axon, etc.)|area:sponsors,type:task,priority:p2,good-first-task|Q4 2026 Always-on"
  "27-blackbaud-benevity.md|Get listed on Blackbaud and Benevity for corporate matching|area:sponsors,type:task,priority:p2,good-first-task|Q3 2026 Always-on"
  "28-judge-alumni.md|Build judge alumni list from past hackathons|area:judges,type:task,priority:p2,good-first-task|Q3 2026 Always-on"
  "29-posthog-setup.md|Set up PostHog on ohack.dev for funnel analytics|area:analytics,area:infra,type:task,priority:p1,good-first-task|Q3 2026 Always-on"
  "30-commits-for-social-good.md|Backfill historical participants — Commits for Social Good|area:analytics,area:marketing,type:experiment,priority:p2,help-wanted|Q4 2026 Always-on"
)

for entry in "${ISSUES[@]}"; do
  IFS='|' read -r file title labels milestone <<< "$entry"
  body_file="$ROOT/issues/$file"
  if [[ ! -f "$body_file" ]]; then
    echo "  ✗ Missing: $body_file"
    continue
  fi
  url=$(gh issue create \
    --repo "$REPO" \
    --title "$title" \
    --body-file "$body_file" \
    --label "$labels" \
    --milestone "$milestone")
  echo "  ✓ $title"
  echo "    → $url"
done

echo ""
echo "✅ Done."
echo ""
echo "Next steps:"
echo "  1. Visit https://github.com/$REPO"
echo "  2. Pin 3–5 'good-first-task' issues to the Issues tab"
echo "  3. Enable Discussions: Settings → Features → Discussions"
echo "  4. Create a Project (v2): https://github.com/orgs/opportunity-hack/projects → 'OHack Operations'"
echo "  5. Post the LinkedIn launch (issue #13)"
