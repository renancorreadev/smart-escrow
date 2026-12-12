#!/usr/bin/env python3
"""Resumos do CI em Markdown (GitHub Step Summary) e anotacoes inline no pull request.

Uso: ci_summary.py <secao> <arquivo> [--exit-code N]

O Markdown vai para $GITHUB_STEP_SUMMARY (ou stdout, fora do CI). As anotacoes (::error / ::warning) vao para
stdout, onde o runner do GitHub as transforma em comentarios no diff. So biblioteca padrao: nada novo para instalar.
Nunca escreve segredo: do gitleaks so saem regra, arquivo, linha e commit.
"""

from __future__ import annotations

import json
import os
import re
import sys
from pathlib import Path

EIP170_RUNTIME_LIMIT = 24_576
EIP3860_INIT_LIMIT = 49_152


# ---------------------------------------------------------------- saida


def summary(markdown: str) -> None:
    target = os.environ.get("GITHUB_STEP_SUMMARY")
    if target:
        with open(target, "a", encoding="utf-8") as fh:
            fh.write(markdown.rstrip() + "\n\n")
    else:
        print(markdown)


def repo_path(file: str | None) -> str | None:
    """Caminho a partir da raiz do repositorio. Num projeto do monorepo (ex.: blockchain/contracts), as ferramentas
    reportam caminhos relativos ao projeto; PROJECT_DIR diz onde ele fica, para a anotacao cair no arquivo certo."""
    prefix = os.environ.get("PROJECT_DIR", "").strip("/")
    if not file or not prefix or file.startswith("/") or file.startswith(prefix + "/"):
        return file
    return f"{prefix}/{file}"


def annotate(level: str, file: str | None, line: int | None, title: str, message: str) -> None:
    """Anotacao do GitHub Actions. Quebras de linha e % precisam de escape."""
    file = repo_path(file)
    message = message.replace("%", "%25").replace("\r", "").replace("\n", "%0A")
    title = title.replace(",", ";").replace("::", ":")
    location = ""
    if file:
        location = f" file={file}" + (f",line={line}" if line else "") + ","
    print(f"::{level}{location or ' '}title={title}::{message}")


def status_badge(code: int) -> str:
    return "✅ PASS" if code == 0 else "❌ FAIL"


def cell(text: object) -> str:
    return str(text).replace("|", "\\|").replace("\n", " ").strip()


def table(headers: list[str], rows: list[list[object]]) -> str:
    out = ["| " + " | ".join(headers) + " |", "|" + "|".join(" --- " for _ in headers) + "|"]
    out += ["| " + " | ".join(cell(c) for c in row) + " |" for row in rows]
    return "\n".join(out)


def details(title: str, body: str) -> str:
    return f"<details><summary>{title}</summary>\n\n{body}\n\n</details>"


def read_text(path: str) -> str:
    p = Path(path)
    return p.read_text(encoding="utf-8", errors="replace") if p.exists() else ""


def load_json(path: str) -> tuple[object | None, str | None]:
    """Le o relatorio da ferramenta. Ausente ou invalido e erro explicito: nunca vira 'zero achados'."""
    p = Path(path)
    if not p.exists():
        return None, f"relatório `{path}` não foi gerado: a ferramenta falhou antes de terminar (veja o log do passo)"
    raw = p.read_text(encoding="utf-8", errors="replace")
    if not raw.strip():
        return None, f"relatório `{path}` está vazio: a ferramenta falhou antes de terminar (veja o log do passo)"
    try:
        return json.loads(raw), None
    except json.JSONDecodeError as exc:
        return None, f"relatório `{path}` não é JSON válido ({exc})"


def tool_failed(title: str, error: str) -> None:
    summary(f"### {title} ❌ FAIL\n\n⚠️ {error}")
    annotate("error", None, None, title, error)


# ---------------------------------------------------------------- forge test


def forge_tests(path: str, code: int) -> None:
    suites, error = load_json(path)
    if error:
        tool_failed("🧪 Testes (forge test)", error)
        return

    rows, failures = [], []
    passed = failed = skipped = 0
    for suite, data in sorted(suites.items()):
        contract = suite.split(":")[-1]
        for name, result in sorted(data.get("test_results", {}).items()):
            status = result.get("status", "?")
            kind = result.get("kind", {}) or {}
            if "Unit" in kind:
                detail = f"gás {kind['Unit'].get('gas', '?'):,}".replace(",", ".")
            elif "Fuzz" in kind:
                fz = kind["Fuzz"]
                detail = f"fuzz {fz.get('runs', '?')} execuções; gás médio {fz.get('mean_gas', '?')}"
            elif "Invariant" in kind:
                inv = kind["Invariant"]
                detail = f"invariante {inv.get('runs', '?')} execuções, {inv.get('calls', '?')} chamadas"
            else:
                detail = ""
            if status == "Success":
                passed += 1
                icon = "✅"
            elif status == "Skipped":
                skipped += 1
                icon = "⏭️"
            else:
                failed += 1
                icon = "❌"
                reason = result.get("reason") or "sem motivo informado"
                counter = result.get("counterexample")
                failures.append((contract, name, reason, counter))
            rows.append([icon, contract, f"`{name}`", detail])

    total = passed + failed + skipped
    md = [f"### 🧪 Testes (forge test) {status_badge(code)}", ""]
    md.append(table(["Total", "Passaram", "Falharam", "Pulados"], [[total, passed, failed, skipped]]))
    if failures:
        md += ["", "**Falhas**", ""]
        md.append(table(["Contrato", "Teste", "Motivo", "Contraexemplo"],
                        [[c, f"`{n}`", r, json.dumps(ce) if ce else "—"] for c, n, r, ce in failures]))
        for contract, name, reason, _ in failures:
            annotate("error", None, None, f"Teste falhou: {contract}.{name}", reason)
    if rows:
        md += ["", details(f"Todos os testes ({total})", table(["", "Contrato", "Teste", "Detalhe"], rows))]
    summary("\n".join(md))


# ---------------------------------------------------------------- forge build --sizes


def forge_sizes(path: str, code: int) -> None:
    sizes, error = load_json(path)
    if error:
        tool_failed("🏗️ Build e tamanho dos contratos", error)
        return
    md = [f"### 🏗️ Build e tamanho dos contratos {status_badge(code)}", ""]
    if not sizes:
        md.append(f"Sem contratos implantáveis em `{repo_path('src')}` ainda.")
        summary("\n".join(md))
        return
    rows = []
    for name, s in sorted(sizes.items(), key=lambda kv: -kv[1].get("runtime_size", 0)):
        runtime, init = s.get("runtime_size", 0), s.get("init_size", 0)
        pct = runtime * 100 / EIP170_RUNTIME_LIMIT
        icon = "🔴" if pct >= 100 else "🟡" if pct >= 90 else "🟢"
        rows.append([icon, name, f"{runtime:,}".replace(",", "."), f"{pct:.0f}%",
                     f"{init:,}".replace(",", "."), f"{init * 100 / EIP3860_INIT_LIMIT:.0f}%"])
        if pct >= 90:
            annotate("warning" if pct < 100 else "error", None, None, f"Tamanho de {name}",
                     f"runtime {runtime} bytes = {pct:.0f}% do limite EIP-170")
    md.append(table(["", "Contrato", "Runtime (bytes)", "% EIP-170", "Init (bytes)", "% EIP-3860"], rows))
    md += ["", "🟢 < 90% · 🟡 ≥ 90% · 🔴 acima do limite. Inclui dependências compiladas pelos testes."]
    summary("\n".join(md))


# ---------------------------------------------------------------- forge coverage (lcov)


def coverage(path: str, code: int) -> None:
    files: dict[str, dict[str, int]] = {}
    current = None
    for line in read_text(path).splitlines():
        if line.startswith("SF:"):
            current = line[3:]
            files[current] = {"LF": 0, "LH": 0, "BRF": 0, "BRH": 0, "FNF": 0, "FNH": 0}
        elif current and ":" in line:
            key, _, value = line.partition(":")
            if key in files[current]:
                files[current][key] = int(value or 0)
    # lcov do forge: caminhos relativos ao projeto; contrato de produto = src/ (testes e scripts ficam de fora)
    product = {repo_path(f): v for f, v in files.items() if f.startswith("src/")}
    md = [f"### 📊 Cobertura (forge coverage) {status_badge(code)}", ""]
    if not product:
        md.append(f"N/A: ainda não há contrato de produto em `{repo_path('src')}`.")
        summary("\n".join(md))
        return

    def pct(hit: int, found: int) -> str:
        return "—" if found == 0 else f"{hit * 100 / found:.1f}%"

    rows, tot = [], {"LF": 0, "LH": 0, "BRF": 0, "BRH": 0, "FNF": 0, "FNH": 0}
    for f, v in sorted(product.items()):
        rows.append([f"`{f}`", pct(v["LH"], v["LF"]), pct(v["BRH"], v["BRF"]), pct(v["FNH"], v["FNF"])])
        for k in tot:
            tot[k] += v[k]
    rows.append(["**Total**", f"**{pct(tot['LH'], tot['LF'])}**", f"**{pct(tot['BRH'], tot['BRF'])}**",
                 f"**{pct(tot['FNH'], tot['FNF'])}**"])
    md.append(table(["Arquivo", "Linhas", "Branches", "Funções"], rows))
    summary("\n".join(md))


# ---------------------------------------------------------------- forge fmt / forge lint


def forge_fmt(path: str, code: int) -> None:
    out = read_text(path).strip()
    md = [f"### 🎨 Formatação (forge fmt --check) {status_badge(code)}", ""]
    if code == 0:
        md.append("Todos os arquivos formatados.")
    else:
        files = sorted(set(re.findall(r"^Diff in (\S+):", out, re.M)))
        md.append(f"{len(files) or 'Alguns'} arquivo(s) fora do padrão. Rode `make fmt` (ou `forge fmt` no projeto).")
        for f in files:
            annotate("error", f, None, "forge fmt", "Arquivo fora do padrão de formatação")
        if out:
            md += ["", details("Diferenças", f"```diff\n{out[:20000]}\n```")]
    summary("\n".join(md))


def forge_lint(path: str, code: int) -> None:
    findings = []
    for line in read_text(path).splitlines():
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            d = json.loads(line)
        except json.JSONDecodeError:
            continue
        if d.get("$message_type") != "diagnostic":
            continue
        span = next((s for s in d.get("spans", []) if s.get("is_primary")), (d.get("spans") or [{}])[0])
        rule = (d.get("code") or {}).get("code", "?")
        findings.append((d.get("level", "?"), rule, span.get("file_name"), span.get("line_start"),
                         d.get("message", "")))
    md = [f"### 🔍 Lint (forge lint) {status_badge(code)}", ""]
    if not findings:
        md.append("Nenhum aviso.")
    else:
        md.append(table(["Nível", "Regra", "Local", "Mensagem"],
                        [[lvl, f"`{rule}`", f"`{repo_path(f)}:{ln}`", msg] for lvl, rule, f, ln, msg in findings]))
        for lvl, rule, f, ln, msg in findings:
            annotate("error" if lvl == "error" else "warning", f, ln, f"forge lint: {rule}", msg)
    summary("\n".join(md))


# ---------------------------------------------------------------- slither


IMPACT_ORDER = {"High": 0, "Medium": 1, "Low": 2, "Informational": 3, "Optimization": 4}
IMPACT_ICON = {"High": "🔴", "Medium": "🟠", "Low": "🟡", "Informational": "🔵", "Optimization": "⚪"}


def slither(path: str, code: int) -> None:
    data, error = load_json(path)
    if error:
        tool_failed("🐍 Slither", error)
        return
    if not data.get("success", False):
        tool_failed("🐍 Slither", f"o Slither não concluiu a análise: `{cell(data.get('error'))[:500]}`")
        return
    md = [f"### 🐍 Slither {status_badge(code)}", ""]
    found = (data.get("results") or {}).get("detectors", [])
    counts = {k: 0 for k in IMPACT_ORDER}
    rows = []
    for d in sorted(found, key=lambda x: (IMPACT_ORDER.get(x.get("impact"), 9), x.get("check", ""))):
        impact = d.get("impact", "?")
        counts[impact] = counts.get(impact, 0) + 1
        sm = (d.get("elements") or [{}])[0].get("source_mapping", {}) if d.get("elements") else {}
        file, lines = sm.get("filename_relative"), sm.get("lines") or [None]
        first = d.get("description", "").strip().splitlines()[0] if d.get("description") else ""
        rows.append([IMPACT_ICON.get(impact, ""), impact, d.get("confidence", "?"), f"`{d.get('check')}`",
                     f"`{repo_path(file)}:{lines[0]}`" if file else "—", first[:200]])
        level = "error" if impact in ("High", "Medium") else "warning" if impact == "Low" else "notice"
        annotate(level, file, lines[0], f"Slither {impact}: {d.get('check')}", d.get("description", "").strip())
    md.append(table(["🔴 Alta", "🟠 Média", "🟡 Baixa", "🔵 Informativa", "⚪ Otimização"],
                    [[counts["High"], counts["Medium"], counts["Low"], counts["Informational"],
                      counts["Optimization"]]]))
    if rows:
        md += ["", table(["", "Impacto", "Confiança", "Detector", "Local", "Descrição"], rows)]
    else:
        md += ["", "Nenhum achado nos contratos do projeto (`lib/` e `test/` filtrados em `slither.config.json`)."]
    summary("\n".join(md))


# ---------------------------------------------------------------- semgrep, gitleaks, shellcheck


def semgrep(path: str, code: int) -> None:
    data, error = load_json(path)
    if error:
        tool_failed("🛡️ SAST (semgrep)", error)
        return
    results = data.get("results", [])
    scanned = len((data.get("paths") or {}).get("scanned", []))
    md = [f"### 🛡️ SAST (semgrep) {status_badge(code)}", "",
          f"{scanned} arquivos analisados · {len(results)} achado(s) · "
          f"{len(data.get('errors', []))} aviso(s) interno(s) do motor do semgrep (parsing parcial; não são achados)"]
    if results:
        rows = []
        for r in results:
            sev = r.get("extra", {}).get("severity", "?")
            rule = r.get("check_id", "?").split(".")[-1]
            msg = r.get("extra", {}).get("message", "")
            rows.append([sev, f"`{rule}`", f"`{r.get('path')}:{r.get('start', {}).get('line')}`", msg[:200]])
            annotate("error" if sev == "ERROR" else "warning", r.get("path"), r.get("start", {}).get("line"),
                     f"semgrep: {rule}", msg)
        md += ["", table(["Severidade", "Regra", "Local", "Mensagem"], rows)]
    summary("\n".join(md))


def gitleaks(path: str, code: int) -> None:
    leaks, error = load_json(path)
    if error:
        tool_failed("🔑 Segredos (gitleaks)", error)
        return
    md = [f"### 🔑 Segredos (gitleaks, histórico inteiro) {status_badge(code)}", ""]
    if not leaks:
        md.append("Nenhum segredo encontrado no histórico.")
    else:
        rows = []
        for leak in leaks:  # nunca Secret nem Match: so onde esta
            commit = (leak.get("Commit") or "")[:7] or "árvore"
            rows.append([f"`{leak.get('RuleID')}`", f"`{leak.get('File')}:{leak.get('StartLine')}`", commit])
            annotate("error", leak.get("File"), leak.get("StartLine"), f"gitleaks: {leak.get('RuleID')}",
                     f"Possível segredo (commit {commit}). Remova e troque a credencial.")
        md.append(table(["Regra", "Local", "Commit"], rows))
    summary("\n".join(md))


def shellcheck(path: str, code: int) -> None:
    data, error = load_json(path)
    if error:
        tool_failed("🐚 Shellcheck", error)
        return
    comments = data.get("comments", [])
    md = [f"### 🐚 Shellcheck {status_badge(code)}", ""]
    if not comments:
        md.append("Nenhum aviso (nível warning ou acima).")
    else:
        rows = []
        for c in comments:
            rows.append([c.get("level"), f"`SC{c.get('code')}`", f"`{c.get('file')}:{c.get('line')}`", c.get("message")])
            annotate("error" if c.get("level") == "error" else "warning", c.get("file"), c.get("line"),
                     f"shellcheck SC{c.get('code')}", c.get("message", ""))
        md.append(table(["Nível", "Código", "Local", "Mensagem"], rows))
    summary("\n".join(md))


def text(path: str, code: int, title: str) -> None:
    """Secao generica: titulo, status e a saida da ferramenta em bloco recolhivel."""
    out = read_text(path).strip()
    md = [f"### {title} {status_badge(code)}", ""]
    passes = re.findall(r"^PASS\s+(.*)$", out, re.M)
    fails = re.findall(r"^FAIL\s+(.*)$", out, re.M)
    if passes or fails:
        md.append(table(["", "Verificação"], [["✅", p] for p in passes] + [["❌", f] for f in fails]))
    if out:
        md += ["", details("Saída completa", f"```text\n{out[-20000:]}\n```")]
    summary("\n".join(md))


OVERVIEW_LABELS = {
    "security": "🔑 Segurança (gitleaks + semgrep)",
    "docs": "📐 Diagramas e C4",
    "stack": "🐳 Stack e shellcheck",
    "bank-sim": "🏦 Simulador do banco",
    "hsm-poc": "🔐 PoC do HSM",
    "contracts": "📜 Contratos (fmt, lint, build, test, coverage, slither)",
}
RESULT_ICON = {"success": "✅", "failure": "❌", "cancelled": "⚪", "skipped": "⏭️"}


def overview() -> int:
    """Tabela consolidada do job final. Le o `needs` do GitHub (env NEEDS, JSON) e a URL da execucao (RUN_URL)."""
    needs = json.loads(os.environ.get("NEEDS", "{}"))
    ok = bool(needs) and all(v.get("result") == "success" for v in needs.values())
    rows = [[RESULT_ICON.get(needs.get(job, {}).get("result"), "❔"), label, needs.get(job, {}).get("result", "?")]
            for job, label in OVERVIEW_LABELS.items()]
    md = [f"## {'✅ CI verde' if ok else '❌ CI com falhas'}", "", table(["", "Verificação", "Resultado"], rows)]
    run_url = os.environ.get("RUN_URL")
    if run_url:
        md += ["", f"Detalhes de cada verificação nas seções de cada job em [{run_url}]({run_url})."]
    summary("\n".join(md))
    return 0 if ok else 1


SECTIONS = {
    "tests": forge_tests,
    "sizes": forge_sizes,
    "coverage": coverage,
    "fmt": forge_fmt,
    "lint": forge_lint,
    "slither": slither,
    "semgrep": semgrep,
    "gitleaks": gitleaks,
    "shellcheck": shellcheck,
}


def main(argv: list[str]) -> int:
    if len(argv) == 2 and argv[1] == "overview":
        return overview()
    if len(argv) < 3:
        print(__doc__)
        return 2
    section, path = argv[1], argv[2]
    code = int(argv[argv.index("--exit-code") + 1]) if "--exit-code" in argv else 0
    if section == "text":
        title = argv[argv.index("--title") + 1] if "--title" in argv else "Resultado"
        text(path, code, title)
    else:
        SECTIONS[section](path, code)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
