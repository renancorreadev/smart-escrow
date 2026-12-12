#!/usr/bin/env python3
"""Local snapshot of the GitHub issues (D163).

GitHub Issues are the source of truth: content, status, milestone, labels and linked pull requests live there. This
script only reads them and writes a local, git-ignored snapshot for local follow-up:

    .issues/<repository>/<milestone-slug>/NNNN-slug.md   one file per issue (front matter + body)
    .issues/INDEX.md                                     progress by milestone and by ADR

The repositories come from .issues/<repository>/repo.yml. Never edit the snapshot: edit the issue on GitHub and run
`make issues-pull` again.

Usage: python3 scripts/issues/issues.py pull
Works without a token for public repositories (60 requests/hour); uses GH_TOKEN when it is set.
"""

from __future__ import annotations

import http.client
import json
import os
import re
import shutil
import ssl
import sys
from pathlib import Path

import yaml  # PyYAML (pip install pyyaml==6.0.2)

ROOT = Path(__file__).resolve().parents[2]
ISSUES = ROOT / ".issues"
ADR_DIR = ROOT / "docs" / "architecture" / "adr"
INDEX = ISSUES / "INDEX.md"
API_HOST = "api.github.com"
API = f"https://{API_HOST}"
STATUS = {"todo": "⬜ a fazer", "in-progress": "🟡 PR aberto", "done": "✅ feita", "closed": "⛔ fechada sem entrega"}
KEPT = {"README.md", "repo.yml"}


def call(path: str) -> tuple[object, str]:
    """GET on api.github.com: fixed host and verified TLS; only the path varies."""
    if path.startswith(API):
        path = path[len(API) :]
    if not path.startswith("/"):
        raise SystemExit(f"invalid API path: {path}")
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "smart-escrow-issues-pull"}
    if os.environ.get("GH_TOKEN"):
        headers["Authorization"] = f"Bearer {os.environ['GH_TOKEN']}"
    # Fixed host and an explicit TLS context (certificate and hostname checked). The Semgrep rule warns about Python
    # versions older than 3.4.3, which did not verify certificates.
    conn = http.client.HTTPSConnection(  # nosemgrep: python.lang.security.audit.httpsconnection-detected.httpsconnection-detected
        API_HOST, timeout=30, context=ssl.create_default_context()
    )
    try:
        conn.request("GET", path, headers=headers)
        resp = conn.getresponse()
        data = resp.read()
        link = resp.getheader("Link", "")
    finally:
        conn.close()
    if resp.status >= 400:
        raise SystemExit(f"GitHub GET {path}: {resp.status} {data.decode()[:200]}")
    return json.loads(data), link


def paged(path: str) -> list:
    items, url = [], f"{path}{'&' if '?' in path else '?'}per_page=100"
    while url:
        page, link = call(url)
        items += page or []
        nxt = re.search(r'<([^>]+)>;\s*rel="next"', link)
        url = nxt.group(1) if nxt else None
    return items


def slug(text: str) -> str:
    text = re.sub(r"^\[[^\]]+\]\s*-\s*", "", text.lower())
    text = text.translate(str.maketrans("áàâãéêíóôõúç", "aaaaeeiooouc"))
    return re.sub(r"[^a-z0-9]+", "-", text).strip("-")[:50] or "issue"


def adr_files() -> dict[str, tuple[str, str]]:
    found = {}
    for path in sorted(ADR_DIR.glob("[0-9][0-9][0-9][0-9]-*.md")):
        title = re.sub(r"^#\s*\d{4}:\s*", "", path.read_text(encoding="utf-8").splitlines()[0]).strip()
        found[path.name[:4]] = (path.relative_to(ROOT).as_posix(), title)
    return found


def open_prs_referencing(repo: str, number: int) -> list[str]:
    """Open pull requests that reference the issue (timeline cross-references)."""
    prs = []
    for event in paged(f"/repos/{repo}/issues/{number}/timeline"):
        source = (event.get("source") or {}).get("issue") or {}
        if event.get("event") == "cross-referenced" and source.get("pull_request") and source.get("state") == "open":
            prs.append(source["html_url"])
    return prs


def snapshot(repo: str) -> list[dict]:
    issues = []
    for gi in paged(f"/repos/{repo}/issues?state=all"):
        if "pull_request" in gi:
            continue
        labels = [lb["name"] for lb in gi["labels"]]
        prs: list[str] = []
        if gi["state"] == "closed":
            status = "done" if gi.get("state_reason") == "completed" else "closed"
        else:
            prs = open_prs_referencing(repo, gi["number"])
            status = "in-progress" if prs else "todo"
        title_adr = re.match(r"^\[ADR-(\d{4})\]", gi["title"])
        adrs = sorted(lb[4:] for lb in labels if lb.startswith("adr:"))
        if title_adr:
            adrs = [title_adr.group(1)] + [a for a in adrs if a != title_adr.group(1)]
        issues.append(
            {
                "number": gi["number"],
                "title": gi["title"],
                "url": gi["html_url"],
                "status": status,
                "milestone": (gi.get("milestone") or {}).get("title"),
                "labels": [lb for lb in labels if not lb.startswith(("adr:", "marco:"))],
                "adrs": adrs,
                "open_prs": prs,
                "updated_at": gi["updated_at"],
                "body": (gi.get("body") or "").strip(),
            }
        )
    return sorted(issues, key=lambda i: i["number"])


def write_repo(repo_dir: Path, issues: list[dict]) -> None:
    for child in repo_dir.iterdir():
        if child.name in KEPT:
            continue
        shutil.rmtree(child) if child.is_dir() else child.unlink()
    for issue in issues:
        folder = repo_dir / (slug(issue["milestone"]) if issue["milestone"] else "sem-marco")
        folder.mkdir(parents=True, exist_ok=True)
        front = {k: issue[k] for k in ("number", "title", "url", "status", "milestone", "labels", "adrs", "open_prs")}
        front["updated_at"] = issue["updated_at"]
        text = yaml.safe_dump(front, allow_unicode=True, sort_keys=False, default_flow_style=None)
        (folder / f"{issue['number']:04d}-{slug(issue['title'])}.md").write_text(
            f"---\n{text}---\n\n{issue['body']}\n", encoding="utf-8"
        )


def render_index(snapshots: dict[str, list[dict]]) -> str:
    adrs = adr_files()
    out = [
        "# Entregas (retrato local)",
        "",
        "> Gerado por `make issues-pull` a partir das issues do GitHub, que são a fonte da verdade (D163). Não edite:",
        "> mude a issue no GitHub e gere de novo. Este arquivo não é versionado.",
        "",
    ]
    by_adr: dict[str, list[str]] = {}
    for repo, issues in snapshots.items():
        out += [f"## {repo}", ""]
        if not issues:
            out += ["Nenhuma issue.", ""]
            continue
        work = [i for i in issues if "epico" not in i["labels"]]
        done = sum(1 for i in work if i["status"] == "done")
        out += [f"**Progresso:** {done} de {len(work)} entregas feitas.", ""]
        milestones = sorted({i["milestone"] or "Sem marco" for i in issues})
        for ms in milestones:
            items = [i for i in issues if (i["milestone"] or "Sem marco") == ms]
            ms_done = sum(1 for i in items if i["status"] == "done")
            out += [f"### {ms} ({ms_done}/{len(items)})", ""]
            out += ["| Issue | Título | Status | ADRs | PR aberto |", "| --- | --- | --- | --- | --- |"]
            for i in items:
                adr_links = ", ".join(f"[{a}](../{adrs[a][0]})" for a in i["adrs"] if a in adrs) or "—"
                prs = ", ".join(f"[PR]({p})" for p in i["open_prs"]) or "—"
                out.append(f"| [#{i['number']}]({i['url']}) | {i['title']} | {STATUS[i['status']]} | {adr_links} | {prs} |")
                for a in i["adrs"]:
                    by_adr.setdefault(a, []).append(f"[#{i['number']}]({i['url']}) {STATUS[i['status']][:1]}")
            out.append("")
    out += ["## Por ADR", "", "| ADR | Decisão | Issues |", "| --- | --- | --- |"]
    for a in sorted(by_adr):
        path, title = adrs.get(a, ("", "?"))
        out.append(f"| [{a}](../{path}) | {title} | {' · '.join(by_adr[a])} |")
    out.append("")
    return "\n".join(out)


def main(argv: list[str]) -> int:
    if (argv[1] if len(argv) > 1 else "pull") != "pull":
        print(__doc__)
        return 2
    snapshots = {}
    for cfg in sorted(ISSUES.glob("*/repo.yml")):
        repo = yaml.safe_load(cfg.read_text(encoding="utf-8"))["repo"]
        issues = snapshot(repo)
        write_repo(cfg.parent, issues)
        snapshots[repo] = issues
        print(f"{repo}: {len(issues)} issues")
    INDEX.write_text(render_index(snapshots), encoding="utf-8")
    print(f"generated {INDEX.relative_to(ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
