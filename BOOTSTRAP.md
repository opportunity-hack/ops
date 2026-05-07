# OHack ops repo — bootstrap bundle

Everything you need to launch `opportunity-hack/ops` in two commands.

## What's in here

```
ohack-ops/
├── README.md                       ← the public-facing repo README
├── CONTRIBUTING.md                 ← how contributors join + ship
├── CODE_OF_CONDUCT.md
├── .github/
│   ├── ISSUE_TEMPLATE/             ← 6 issue forms (task, NP intake, volunteer, mentor, idea, retro)
│   ├── pull_request_template.md
│   └── labels.yml                  ← reference (script uses inline list)
├── issues/                         ← 30 issue body files (.md)
└── scripts/
    └── setup.sh                    ← creates repo, labels, milestones, all 30 issues
```

## Prereqs

```bash
brew install gh jq             # macOS
gh auth login                  # auth as someone with admin on opportunity-hack org
```

## Run it

```bash
cd ohack-ops
./scripts/setup.sh
```

Walks you through repo creation. Use `--yes` to skip prompts, `--skip-repo` if the repo already exists.

To dry-run first, just read `scripts/setup.sh` — it's plain bash with no surprises.

## After it runs

1. **Pin issues** — On the Issues tab, pin 3–5 `good-first-task` ones (#12, #14, #29 are good picks).
2. **Enable Discussions** — Settings → Features → ✓ Discussions.
3. **Create the Project** — opportunity-hack org → Projects → "OHack Operations" with views: By Event, By Area, Help Wanted, This Quarter.
4. **Post the launch** — Issue #13 has the framing for the LinkedIn post.

## If you want to change something before running

- **Repo name** — `REPO=opportunity-hack/something-else ./scripts/setup.sh`
- **Issue content** — edit files in `issues/` directly
- **Issue metadata** — labels/milestone are in the `ISSUES` array in `scripts/setup.sh`
- **Labels** — `LABELS` array in same script, plus `.github/labels.yml` for reference
