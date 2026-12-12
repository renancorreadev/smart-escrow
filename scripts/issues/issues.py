#!/usr/bin/env python3
"""Rastreio local das issues em .issues/ (D154-D157).

Os arquivos em .issues/<repositorio>/<marco>/NNNN-slug.md sao a fonte da verdade das issues do GitHub: o front
matter tem id, numero, titulo, marco, labels, ADRs, dependencias, status e PR; o corpo e o texto da issue.

Comandos:
  check            valida os arquivos e confere se o .issues/INDEX.md esta atualizado (CI, sem token)
  index            regenera o .issues/INDEX.md
  render <pasta>   grava o corpo publicado e as labels de cada issue (para sincronizar a mao com o gh)
  sync             com GH_TOKEN: traz do GitHub o status (fechada -> done, PR aberto -> in-progress), importa
                   issues criadas no site para <repositorio>/inbox/, cria marcos e labels, cria ou atualiza as
                   issues e regenera o indice. Os arquivos alterados voltam ao repositorio por PR.

Uso: python3 scripts/issues/issues.py <comando> [args]
"""

from __future__ import annotations

import http.client
import json
import os
import re
import ssl
import sys
from dataclasses import dataclass, field
from pathlib import Path

import yaml  # PyYAML (pip install pyyaml==6.0.2)

ROOT = Path(__file__).resolve().parents[2]
ISSUES = ROOT / ".issues"
ADR_DIR = ROOT / "docs" / "architecture" / "adr"
INDEX = ISSUES / "INDEX.md"
META_REPO = "renancorreadev/smart-escrow"
API_HOST = "api.github.com"
API = f"https://{API_HOST}"

STATUSES = {"todo": "⬜ a fazer", "in-progress": "🟡 em andamento", "done": "✅ feita"}
REQUIRED = {"id": str, "title": str, "labels": list, "adrs": list, "status": str}
TITLE_PREFIX_RE = re.compile(r"^\[(ADR-(\d{4})|ROADMAP|BUG|SEC)\] - (.+)$")
MARKER = "<!-- issue-id: {} -->"
MARKER_RE = re.compile(r"<!-- issue-id: ([a-z0-9/._-]+) -->")
ADR_COLOR, MILESTONE_COLOR = "C5DEF5", "FBCA04"


@dataclass
class Issue:
    path: Path
    fm: dict
    body: str
    repo: str
    raw: str = ""

    @property
    def rel(self) -> str:
        return self.path.relative_to(ROOT).as_posix()

    @property
    def number(self) -> int | None:
        return self.fm.get("number")

    @property
    def is_epic(self) -> bool:
        return self.fm.get("kind") == "epic"

    @property
    def github_title(self) -> str:
        """Titulo publicado (D159): `[ADR-NNNN] - titulo`, com o ADR principal (o primeiro da lista)."""
        if self.is_epic:
            return f"[ROADMAP] - {self.fm['title']}"
        adrs = self.fm.get("adrs") or []
        return f"[ADR-{adrs[0]}] - {self.fm['title']}" if adrs else self.fm["title"]


@dataclass
class Repo:
    dir: Path
    name: str
    milestones: list[dict]
    issues: list[Issue] = field(default_factory=list)

    def milestone(self, key: str | None) -> dict | None:
        return next((m for m in self.milestones if m["key"] == key), None)


# ---------------------------------------------------------------- leitura


def split_front_matter(text: str) -> tuple[dict, str]:
    if not text.startswith("---\n"):
        raise ValueError("sem front matter (o arquivo deve comecar com ---)")
    end = text.find("\n---\n", 4)
    if end < 0:
        raise ValueError("front matter sem o --- de fechamento")
    fm = yaml.safe_load(text[4:end]) or {}
    return fm, text[end + 5 :].lstrip("\n")


def load() -> list[Repo]:
    repos = []
    for cfg in sorted(ISSUES.glob("*/repo.yml")):
        data = yaml.safe_load(cfg.read_text(encoding="utf-8"))
        repo = Repo(cfg.parent, data["repo"], data.get("milestones", []))
        for path in sorted(cfg.parent.rglob("*.md")):
            text = path.read_text(encoding="utf-8")
            fm, body = split_front_matter(text)
            repo.issues.append(Issue(path, fm, body, repo.name, text))
        repos.append(repo)
    return repos


def adr_titles() -> dict[str, str]:
    titles = {}
    for path in sorted(ADR_DIR.glob("[0-9][0-9][0-9][0-9]-*.md")):
        first = path.read_text(encoding="utf-8").splitlines()[0]
        titles[path.name[:4]] = re.sub(r"^#\s*\d{4}:\s*", "", first).strip()
    return titles


def adr_file(num: str) -> str | None:
    found = sorted(ADR_DIR.glob(f"{num}-*.md"))
    return found[0].relative_to(ROOT).as_posix() if found else None


# ---------------------------------------------------------------- validacao


def validate(repos: list[Repo]) -> list[str]:
    errors: list[str] = []
    adrs = adr_titles()
    for repo in repos:
        ids: dict[str, str] = {}
        numbers: dict[int, str] = {}
        for it in repo.issues:
            where = it.rel
            for key, typ in REQUIRED.items():
                if not isinstance(it.fm.get(key), typ):
                    errors.append(f"{where}: campo '{key}' ausente ou com tipo errado ({typ.__name__})")
            if it.fm.get("status") not in STATUSES:
                errors.append(f"{where}: status deve ser um de {', '.join(STATUSES)}")
            title = it.fm.get("title")
            if isinstance(title, str) and title.startswith("["):
                errors.append(f"{where}: 'title' sem prefixo; o [ADR-NNNN] e gerado do primeiro ADR da lista")
            if not it.is_epic and it.path.parent.name != "inbox" and not it.fm.get("adrs"):
                errors.append(f"{where}: 'adrs' vazio; o primeiro ADR da lista e o principal e vai no titulo")
            if it.fm.get("status") == "done" and not it.fm.get("pr"):
                errors.append(f"{where}: status done exige o link do PR em 'pr'")
            iid = it.fm.get("id")
            if iid in ids:
                errors.append(f"{where}: id '{iid}' repetido (tambem em {ids[iid]})")
            ids[iid] = where
            num = it.number
            if num is not None:
                if not isinstance(num, int):
                    errors.append(f"{where}: 'number' deve ser inteiro ou null")
                elif num in numbers:
                    errors.append(f"{where}: issue #{num} repetida (tambem em {numbers[num]})")
                else:
                    numbers[num] = where
                    if not it.is_epic and not it.path.name.startswith(f"{num:04d}-"):
                        errors.append(f"{where}: o nome do arquivo deve comecar com {num:04d}-")
            for adr in it.fm.get("adrs") or []:
                if not isinstance(adr, str) or adr not in adrs:
                    errors.append(f"{where}: ADR '{adr}' nao existe em docs/architecture/adr (use texto, ex.: \"0009\")")
            in_inbox = it.path.parent.name == "inbox"
            if not it.is_epic and not in_inbox:
                ms = repo.milestone(it.fm.get("milestone"))
                if ms is None:
                    errors.append(f"{where}: marco '{it.fm.get('milestone')}' nao existe no repo.yml")
                elif it.path.parent.name != ms["folder"]:
                    errors.append(f"{where}: issue do marco {ms['key']} deve ficar na pasta {ms['folder']}/")
        for it in repo.issues:
            for dep in it.fm.get("depends_on") or []:
                if dep not in ids:
                    errors.append(f"{it.rel}: depends_on '{dep}' nao existe")
    if errors:
        return errors  # o indice so e comparado com os arquivos validos
    if repos and INDEX.exists() and INDEX.read_text(encoding="utf-8") != render_index(repos):
        errors.append(".issues/INDEX.md desatualizado: rode python3 scripts/issues/issues.py index")
    elif repos and not INDEX.exists():
        errors.append(".issues/INDEX.md ausente: rode python3 scripts/issues/issues.py index")
    return errors


# ---------------------------------------------------------------- geracao


def issue_link(repo: str, num: int | None) -> str:
    return f"[#{num}](https://github.com/{repo}/issues/{num})" if num else "(nova)"


def labels_of(repo: Repo, it: Issue) -> list[str]:
    labels = list(it.fm.get("labels") or [])
    labels += [f"adr:{a}" for a in it.fm.get("adrs") or []]
    if it.fm.get("milestone"):
        labels.append(f"marco:{it.fm['milestone']}")
    return labels


def render_index(repos: list[Repo]) -> str:
    adrs = adr_titles()
    out = [
        "# Entregas",
        "",
        "> Gerado por `scripts/issues/issues.py index`: não edite à mão. A fonte são os arquivos de cada pasta; o",
        "> GitHub é sincronizado a partir deles (D154–D157, `.issues/README.md`).",
        "",
    ]
    by_adr: dict[str, list[str]] = {}
    for repo in repos:
        out += [f"## {repo.name}", ""]
        epic = next((i for i in repo.issues if i.is_epic), None)
        if epic:
            out += [f"Épico: {issue_link(repo.name, epic.number)} {epic.github_title}", ""]
        groups = [(m, [i for i in repo.issues if i.fm.get("milestone") == m["key"]]) for m in repo.milestones]
        inbox = [i for i in repo.issues if not i.is_epic and i.path.parent.name == "inbox"]
        if inbox:
            groups.append(({"key": "inbox", "title": "Inbox (criadas no site, sem marco)"}, inbox))
        total = sum(len(g) for _, g in groups)
        done = sum(1 for _, g in groups for i in g if i.fm["status"] == "done")
        if not total:
            out += ["Nenhuma issue ainda.", ""]
            continue
        out += [f"**Progresso:** {done} de {total} entregas feitas.", ""]
        for ms, items in groups:
            if not items:
                continue
            ms_done = sum(1 for i in items if i.fm["status"] == "done")
            out += [f"### {ms['title']} ({ms_done}/{len(items)})", ""]
            out += ["| Issue | Título | Status | ADRs | Depende de | PR |", "| --- | --- | --- | --- | --- | --- |"]
            ids = {i.fm["id"]: i for i in repo.issues}
            for it in items:
                deps = ", ".join(
                    issue_link(repo.name, ids[d].number) if d in ids else d for d in it.fm.get("depends_on") or []
                )
                adr_links = ", ".join(f"[{a}](../{adr_file(a)})" for a in it.fm["adrs"] if adr_file(a))
                pr = f"[PR]({it.fm['pr']})" if it.fm.get("pr") else "—"
                title = f"[{it.github_title}]({it.path.relative_to(ISSUES).as_posix()})"
                out.append(
                    f"| {issue_link(repo.name, it.number)} | {title} | {STATUSES[it.fm['status']]} "
                    f"| {adr_links or '—'} | {deps or '—'} | {pr} |"
                )
                for a in it.fm["adrs"]:
                    by_adr.setdefault(a, []).append(
                        f"{issue_link(repo.name, it.number)} {STATUSES[it.fm['status']][:1]}"
                    )
            out.append("")
    out += ["## Por ADR", "", "| ADR | Decisão | Issues |", "| --- | --- | --- |"]
    for a in sorted(by_adr):
        out.append(f"| [{a}](../{adr_file(a)}) | {adrs.get(a, '?')} | {' · '.join(by_adr[a])} |")
    out.append("")
    return "\n".join(out)


def render_body(repo: Repo, it: Issue) -> str:
    parts = [it.body.rstrip()]
    if it.is_epic:
        for ms in repo.milestones:
            items = [i for i in repo.issues if i.fm.get("milestone") == ms["key"] and i.number]
            if items:
                parts.append(f"\n## {ms['title']}\n")
                parts += [f"- [{'x' if i.fm['status'] == 'done' else ' '}] #{i.number}" for i in items]
    ids = {i.fm["id"]: i for i in repo.issues}
    deps = [f"#{ids[d].number}" for d in it.fm.get("depends_on") or [] if d in ids and ids[d].number]
    adr_links = [f"[{a}](https://github.com/{META_REPO}/blob/main/{adr_file(a)})" for a in it.fm["adrs"]]
    footer = f"**Rastreio:** [`{it.rel}`](https://github.com/{META_REPO}/blob/main/{it.rel})"
    if adr_links:
        footer += " · **ADRs:** " + ", ".join(adr_links)
    if deps:
        footer += " · **Depende de:** " + ", ".join(deps)
    parts += ["\n---", footer, "", MARKER.format(it.fm["id"]), ""]
    return "\n".join(parts)


def set_field(text: str, key: str, value) -> str:
    """Troca um campo do front matter sem reformatar o resto do arquivo."""
    end = text.find("\n---\n", 4)
    head, tail = text[:end], text[end:]
    rendered = "null" if value is None else (str(value) if isinstance(value, int) else value)
    pattern = re.compile(rf"^{re.escape(key)}:.*$", re.M)
    if pattern.search(head):
        head = pattern.sub(f"{key}: {rendered}", head, count=1)
    else:
        head += f"\n{key}: {rendered}"
    return head + tail


# ---------------------------------------------------------------- GitHub


class GitHub:
    def __init__(self, token: str):
        self.token = token

    def call(self, method: str, path: str, payload=None):
        """Chamada a api.github.com: host e esquema fixos; so o caminho varia."""
        if path.startswith(API):
            path = path[len(API) :]
        if not path.startswith("/"):
            raise SystemExit(f"caminho da API invalido: {path}")
        headers = {
            "Authorization": f"Bearer {self.token}",
            "Accept": "application/vnd.github+json",
            "X-GitHub-Api-Version": "2022-11-28",
            "User-Agent": "smart-escrow-issues-sync",
        }
        body = json.dumps(payload).encode() if payload else None
        if body:
            headers["Content-Type"] = "application/json"
        # Host fixo e TLS verificado explicitamente (certificado e hostname). A regra do semgrep alerta para Python
        # < 3.4.3, que nao verificava certificados; aqui o contexto e passado de forma explicita.
        conn = http.client.HTTPSConnection(  # nosemgrep: python.lang.security.audit.httpsconnection-detected.httpsconnection-detected
            API_HOST, timeout=30, context=ssl.create_default_context()
        )
        try:
            conn.request(method, path, body=body, headers=headers)
            resp = conn.getresponse()
            data = resp.read()
            link = resp.getheader("Link", "")
        finally:
            conn.close()
        if resp.status == 404 and method == "GET":
            return None, ""
        if resp.status >= 400:
            raise SystemExit(f"GitHub {method} {path}: {resp.status} {data.decode()[:300]}")
        return (json.loads(data) if data else None), link

    def paged(self, path: str) -> list:
        items, url = [], f"{path}{'&' if '?' in path else '?'}per_page=100"
        while url:
            page, link = self.call("GET", url)
            items += page or []
            nxt = re.search(r'<([^>]+)>;\s*rel="next"', link)
            url = nxt.group(1) if nxt else None
        return items

    def linked_prs(self, repo: str, number: int) -> list[dict]:
        owner, name = repo.split("/")
        query = (
            "query($o:String!,$n:String!,$i:Int!){repository(owner:$o,name:$n){issue(number:$i){"
            "closedByPullRequestsReferences(first:5,includeClosedPrs:true){nodes{url state}}}}}"
        )
        data, _ = self.call("POST", "/graphql", {"query": query, "variables": {"o": owner, "n": name, "i": number}})
        issue = (((data or {}).get("data") or {}).get("repository") or {}).get("issue") or {}
        return (issue.get("closedByPullRequestsReferences") or {}).get("nodes") or []


def slug(text: str) -> str:
    text = re.sub(r"^[a-z]+(\([^)]*\))?!?:\s*", "", text.lower())
    return re.sub(r"[^a-z0-9]+", "-", text).strip("-")[:50] or "issue"


def pull(gh: GitHub, repo: Repo, remote: list[dict]) -> list[str]:
    """GitHub -> arquivos: status, PR e issues criadas no site."""
    changes = []
    by_number = {i.number: i for i in repo.issues if i.number}
    for gi in remote:
        it = by_number.get(gi["number"])
        if it is None:
            marker = MARKER_RE.search(gi.get("body") or "")
            if marker:
                continue  # issue com marcador de arquivo removido: nao reimporta
            short = repo.dir.name.removeprefix("smart-escrow-")
            labels = [lb["name"] for lb in gi["labels"]]
            ms = next((m for m in repo.milestones if gi.get("milestone") and m["title"] == gi["milestone"]["title"]), None)
            # "[ADR-0009] - titulo" vira adrs = ["0009", ...] e title = "titulo" (D159)
            title, adrs = gi["title"], sorted(lb[4:] for lb in labels if lb.startswith("adr:"))
            prefix = TITLE_PREFIX_RE.match(title)
            if prefix:
                title = prefix.group(3)
                if prefix.group(2):
                    adrs = [prefix.group(2)] + [a for a in adrs if a != prefix.group(2)]
            fm = {
                "id": f"{short}/issue-{gi['number']}",
                "number": gi["number"],
                "title": title,
                "milestone": ms["key"] if ms else None,
                "labels": [lb for lb in labels if not lb.startswith(("adr:", "marco:"))],
                "adrs": adrs,
                "depends_on": [],
                "status": "done" if gi["state"] == "closed" else "todo",
                "pr": None,
            }
            path = repo.dir / "inbox" / f"{gi['number']:04d}-{slug(gi['title'])}.md"
            path.parent.mkdir(parents=True, exist_ok=True)
            front = yaml.safe_dump(fm, allow_unicode=True, sort_keys=False, default_flow_style=None)
            path.write_text(f"---\n{front}---\n\n{(gi.get('body') or '').strip()}\n", encoding="utf-8")
            changes.append(f"importada #{gi['number']} -> {path.relative_to(ROOT)}")
            continue
        prs = gh.linked_prs(repo.name, gi["number"])
        merged = next((p["url"] for p in prs if p["state"] == "MERGED"), None)
        open_pr = next((p["url"] for p in prs if p["state"] == "OPEN"), None)
        text, status = it.raw, it.fm["status"]
        if gi["state"] == "closed" and status != "done":
            text = set_field(set_field(text, "status", "done"), "pr", merged or it.fm.get("pr") or gi["html_url"])
        elif gi["state"] == "open" and status == "todo" and open_pr:
            text = set_field(set_field(text, "status", "in-progress"), "pr", open_pr)
        elif gi["state"] == "open" and status == "done":
            print(f"AVISO {it.rel}: done no arquivo, mas #{gi['number']} segue aberta no GitHub")
        if text != it.raw:
            it.path.write_text(text, encoding="utf-8")
            changes.append(f"status de #{gi['number']} -> {it.rel}")
    return changes


def push(gh: GitHub, repo: Repo, remote: list[dict]) -> list[str]:
    """Arquivos -> GitHub: marcos, labels e issues."""
    changes, titles = [], adr_titles()
    milestones = {m["title"]: m for m in gh.paged(f"/repos/{repo.name}/milestones?state=all")}
    for ms in repo.milestones:
        if ms["title"] not in milestones:
            created, _ = gh.call("POST", f"/repos/{repo.name}/milestones",
                                 {"title": ms["title"], "description": ms.get("description", "")})
            milestones[ms["title"]] = created
            changes.append(f"marco criado: {ms['title']}")
    existing = {lb["name"] for lb in gh.paged(f"/repos/{repo.name}/labels")}
    wanted = {lb for it in repo.issues for lb in labels_of(repo, it)}
    for name in sorted(wanted - existing):
        color, desc = "EDEDED", ""
        if name.startswith("adr:"):
            color, desc = ADR_COLOR, f"ADR {name[4:]}: {titles.get(name[4:], '')}"[:100]
        elif name.startswith("marco:"):
            ms = repo.milestone(name[6:])
            color, desc = MILESTONE_COLOR, (ms or {}).get("title", "")
        gh.call("POST", f"/repos/{repo.name}/labels", {"name": name, "color": color, "description": desc})
        changes.append(f"label criada: {name}")
    remote_by_marker = {}
    for gi in remote:
        m = MARKER_RE.search(gi.get("body") or "")
        if m:
            remote_by_marker[m.group(1)] = gi
    by_number = {gi["number"]: gi for gi in remote}
    for it in repo.issues:
        ms = repo.milestone(it.fm.get("milestone"))
        payload = {
            "title": it.github_title,
            "body": render_body(repo, it),
            "labels": labels_of(repo, it),
            "milestone": milestones[ms["title"]]["number"] if ms else None,
        }
        gi = by_number.get(it.number) if it.number else remote_by_marker.get(it.fm["id"])
        if gi is None:
            created, _ = gh.call("POST", f"/repos/{repo.name}/issues", payload)
            it.raw = set_field(it.raw, "number", created["number"])
            it.fm["number"] = created["number"]
            new_path = it.path.with_name(f"{created['number']:04d}-{it.path.name.split('-', 1)[-1]}")
            it.path.unlink()
            new_path.write_text(it.raw, encoding="utf-8")
            it.path = new_path
            changes.append(f"issue criada #{created['number']} -> {it.rel}")
            continue
        current = {
            "title": gi["title"],
            "body": gi.get("body") or "",
            "labels": sorted(lb["name"] for lb in gi["labels"]),
            "milestone": (gi.get("milestone") or {}).get("number"),
        }
        if current != {**payload, "labels": sorted(payload["labels"])}:
            gh.call("PATCH", f"/repos/{repo.name}/issues/{gi['number']}", payload)
            changes.append(f"issue atualizada #{gi['number']}")
    return changes


# ---------------------------------------------------------------- comandos


def main(argv: list[str]) -> int:
    cmd = argv[1] if len(argv) > 1 else "check"
    repos = load()
    if cmd == "check":
        errors = validate(repos)
        for repo in repos:
            print(f"PASS  {repo.name}: {len(repo.issues)} arquivos lidos")
        for err in errors:
            print(f"FAIL  {err}")
        if not errors:
            print("PASS  front matter, marcos, ADRs, dependencias e INDEX.md")
        return 1 if errors else 0
    if cmd == "index":
        INDEX.write_text(render_index(repos), encoding="utf-8")
        print(f"gerado {INDEX.relative_to(ROOT)}")
        return 0
    if cmd == "render":
        out = Path(argv[2]) if len(argv) > 2 else ROOT / ".andromeda" / "issues-render"
        out.mkdir(parents=True, exist_ok=True)
        for repo in repos:
            for it in repo.issues:
                name = f"{repo.dir.name}-{it.number or it.fm['id'].replace('/', '-')}"
                (out / f"{name}.md").write_text(render_body(repo, it), encoding="utf-8")
                (out / f"{name}.labels").write_text(",".join(labels_of(repo, it)) + "\n", encoding="utf-8")
        print(f"corpos e labels em {out}")
        return 0
    if cmd == "sync":
        token = os.environ.get("GH_TOKEN")
        if not token:
            print("GH_TOKEN ausente: sync precisa de um token com issues:write nos repositorios")
            return 2
        errors = validate(repos)
        if [e for e in errors if "INDEX.md" not in e]:
            print("\n".join(f"FAIL  {e}" for e in errors))
            return 1
        gh = GitHub(token)
        changes = []
        for repo in repos:
            remote = [gi for gi in gh.paged(f"/repos/{repo.name}/issues?state=all") if "pull_request" not in gi]
            changes += pull(gh, repo, remote)
        repos = load()
        for repo in repos:
            remote = [gi for gi in gh.paged(f"/repos/{repo.name}/issues?state=all") if "pull_request" not in gi]
            changes += push(gh, repo, remote)
        INDEX.write_text(render_index(load()), encoding="utf-8")
        print("\n".join(changes) or "nada a sincronizar")
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
