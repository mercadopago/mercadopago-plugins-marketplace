#!/bin/sh
set -eu

fail() {
    printf '%s\n' "ERROR: $*" >&2
    exit 1
}

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"

claude_mp=plugins/mercadopago/claude-code
claude_commerce=plugins/mercadopago-commerce/claude-code
codex_mp=plugins/mercadopago/codex

reject_git_matches() {
    violation=$1
    shift
    # Check the files that will ship without printing matching content.
    if git grep -I -q -E "$@" >/dev/null 2>&1; then
        fail "$violation"
    else
        case $? in
            1) ;;
            *) fail 'Could not complete a repository content check.' ;;
        esac
    fi
}

# Character classes keep the repository-wide patterns from matching this file.
reject_git_matches 'Private npm registry reference found.' \
    -e '[n]pm\.artifacts\.furycloud\.io'
reject_git_matches 'Absolute user-directory path found.' \
    -e '/[U]sers/|\\[U]sers\\'
for package in plugins/*/codex; do
    [ -d "$package" ] || continue
    reject_git_matches "Claude-only reference in Codex package: $package" \
        -e '\.claude-plugin|CLAUDE_PLUGIN_ROOT|CLAUDE_PROJECT_DIR' -- "$package"
done

smoke_dirs=$(find . -path './.git' -prune -o -type d -path '*/tests/smoke' -print)
[ -z "$smoke_dirs" ] || fail 'A tests/smoke directory is not allowed.'

for json_file in \
    .claude-plugin/marketplace.json \
    .agents/plugins/marketplace.json \
    "$claude_mp/.claude-plugin/plugin.json" \
    "$claude_commerce/.claude-plugin/plugin.json" \
    "$codex_mp/.codex-plugin/plugin.json" \
    "$claude_mp/.mcp.json" "$claude_mp/hooks/hooks.json" \
    "$codex_mp/.mcp.json" "$codex_mp/hooks/hooks.json"
do
    python3 -m json.tool "$json_file" >/dev/null
done

python3 - "$claude_mp" "$claude_commerce" "$codex_mp" <<'PY_CHECKS'
import json
from pathlib import Path
import sys


def fail(message):
    sys.exit(f"ERROR: {message}")


def read_object(path):
    with path.open(encoding="utf-8") as handle:
        data = json.load(handle)
    if not isinstance(data, dict):
        fail(f"{path}: expected a JSON object")
    return data


claude_mp, claude_commerce, codex_mp = map(Path, sys.argv[1:])
required = {claude_mp.parent.name, claude_commerce.parent.name}
market_path = Path(".claude-plugin/marketplace.json")
market = read_object(market_path)
if market.get("name") != "mercadopago-plugins-marketplace":
    fail(f"{market_path}: unexpected marketplace name")
entries = market.get("plugins")
if not isinstance(entries, list):
    fail(f"{market_path}: expected a list of plugins")
seen = set()
for entry in entries:
    name = entry.get("name") if isinstance(entry, dict) else None
    if not isinstance(name, str) or not name or Path(name).name != name or name in (".", "..") or name in seen:
        fail(f"{market_path}: invalid or duplicate plugin name")
    seen.add(name)
    package = Path("plugins") / name / "claude-code"
    if entry.get("source") != f"./{package.as_posix()}":
        fail(f"{market_path}: unexpected source for {name}")
    manifest_path = package / ".claude-plugin/plugin.json"
    manifest = read_object(manifest_path)
    if manifest.get("name") != name or not manifest.get("version") or manifest["version"] != entry.get("version"):
        fail(f"{manifest_path}: plugin name or version differs from the marketplace entry")
if not required.issubset(seen):
    fail(f"{market_path}: missing required plugin entries: {sorted(required - seen)}")

mcp_path = claude_mp / ".mcp.json"
mcp = read_object(mcp_path)
servers = mcp.get("mcpServers", mcp)
if (not isinstance(servers, dict) or not servers
        or any(not name.strip() or not isinstance(config, dict) or not config
               for name, config in servers.items())):
    fail(f"{mcp_path}: expected a non-empty map of MCP server configurations")

hooks_path = claude_mp / "hooks/hooks.json"
events = read_object(hooks_path).get("hooks")
if not isinstance(events, dict) or not events:
    fail(f"{hooks_path}: expected a non-empty hooks event map")
for groups in events.values():
    if not isinstance(groups, list) or not groups:
        fail(f"{hooks_path}: expected non-empty hook groups for each event")
    for group in groups:
        actions = group.get("hooks") if isinstance(group, dict) else None
        if (not isinstance(actions, list) or not actions
                or any(not isinstance(action, dict) or not action for action in actions)):
            fail(f"{hooks_path}: expected non-empty hook definitions in each group")

for package in (claude_mp, codex_mp):
    skills = package / "skills"
    skill_files = [path for path in skills.rglob("SKILL.md") if path.is_file()]
    if package == claude_mp:
        if len(skill_files) != 4:
            fail(f"{skills}: expected exactly four SKILL.md files recursively")
    else:
        expected_skills = {
            "mp-connect", "mp-integrate", "mp-review", "mp-test-setup", "mp-webhooks"
        }
        actual_skills = {path.parent.name for path in skills.glob("*/SKILL.md")
                         if path.is_file()}
        if actual_skills != expected_skills:
            fail(f"{skills}: unexpected set of direct skills")
    for path in skill_files:
        with path.open("rb") as handle:
            if any(line.startswith(b"tools:") for line in handle):
                fail(f"{skills}: a skill declares a top-level tools key")
    allowed_references = skills / "mp-integrate/references"
    if any(path.is_dir() and path != allowed_references
           for path in skills.rglob("references")):
        fail(f"{skills}: references directories are only allowed under mp-integrate")

router = claude_mp / "agents/mp-integration-expert.md"
with router.open("rb") as handle:
    if sum(1 for _ in handle) >= 150:
        fail(f"{router}: must have fewer than 150 lines")
PY_CHECKS

export PYTHONDONTWRITEBYTECODE=1
for package in "$claude_mp" "$codex_mp"; do
    python3 -m py_compile "$package/hooks/validate_mp_credentials.py"
    # Preserve package-local imports without changing the repository-root cwd.
    PYTHONPATH="$repo_root/$package${PYTHONPATH:+:$PYTHONPATH}" \
        python3 -m unittest "$package/hooks/test_validate_mp_credentials.py"

    if [ "$package" = "$claude_mp" ]; then
        for test_name in \
            checkout-tools bricks-tools point-tools qr-tools subscriptions-tools \
            marketplace-tools wallet-connect-tools smartapps-tools \
            smartapps-sdk-inspector payouts-tools
        do
            [ -f "$package/scripts/test-$test_name.mjs" ] || \
                fail "$package: missing scripts/test-$test_name.mjs"
        done
    fi
    for script in "$package"/scripts/*.mjs; do
        [ -f "$script" ] || continue
        node --check "$script"
    done
    for test_script in "$package"/scripts/test-*.mjs; do
        [ -f "$test_script" ] || fail "$package: no Node tests found"
        node "$test_script"
    done
done

python3 -m py_compile "$claude_commerce/templates/mp_checkout_adapter.py"
PYTHONPATH="$repo_root/$claude_commerce${PYTHONPATH:+:$PYTHONPATH}" \
    python3 - "$claude_commerce/tests" <<'PY_COMMERCE'
import sys
import unittest

tests_dir = sys.argv[1]
suite = unittest.defaultTestLoader.discover(tests_dir, pattern="test_*.py")
if not suite.countTestCases():
    sys.exit(f"ERROR: {tests_dir}: no Commerce tests discovered")
sys.exit(0 if unittest.TextTestRunner().run(suite).wasSuccessful() else 1)
PY_COMMERCE

python3 scripts/generate_catalog.py --check
python3 "$codex_mp/publication/build.py" --test

if command -v claude >/dev/null 2>&1; then
    (
        export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
        for target in . "$claude_mp" "$claude_commerce"; do
            claude plugins validate "$target" --strict
        done
    )
else
    printf '%s\n' 'Skipping strict Claude plugin validation: claude CLI not installed.' >&2
fi

printf '%s\n' 'Repository validation passed.'
