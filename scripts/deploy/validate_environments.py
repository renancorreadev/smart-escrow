#!/usr/bin/env python3
"""Valida deploy/environments/<ambiente>/environment.yaml (D152).

Confere a estrutura, as regras de promocao e aprovacao do ADR 0023 e que nenhum valor tenha cara de segredo.
Uso: python3 scripts/deploy/validate_environments.py [pasta]   (padrao: deploy/environments)
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

import yaml  # PyYAML (pip install pyyaml==6.0.2)

ORDER = ["dev", "homolog", "prod"]
REQUIRED = {
    "name": str,
    "status": str,
    "purpose": str,
    "data": str,
    "blockchain": dict,
    "contracts": dict,
    "services": dict,
    "secrets": dict,
    "pki": str,
    "approval": dict,
    "artifacts": dict,
}
REQUIRED_WHEN_ACTIVE = ["blockchain.chain_id", "blockchain.rpc_url", "blockchain.deployments_manifest"]
SECRET_PATTERNS = [
    re.compile(r"^(0x)?[0-9a-fA-F]{64}$"),                   # chave privada secp256k1
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    re.compile(r"(?i)\b(password|passwd|secret|token|api[_-]?key)\s*[:=]"),
    re.compile(r"^hvs\.[A-Za-z0-9_-]{20,}$"),                  # token do Vault
    re.compile(r"^(ghp|gho|github_pat)_[A-Za-z0-9_]{20,}$"),   # token do GitHub
]
SECRET_KEYS = re.compile(r"(?i)(password|secret|token|private|mnemonic|pin|(^|_)key)$")


def get(doc: dict, dotted: str):
    cur = doc
    for part in dotted.split("."):
        if not isinstance(cur, dict) or part not in cur:
            return None
        cur = cur[part]
    return cur


def walk(prefix: str, value):
    if isinstance(value, dict):
        for k, v in value.items():
            yield from walk(f"{prefix}.{k}" if prefix else str(k), v)
    else:
        yield prefix, value


def validate(env_dir: Path) -> list[str]:
    errors: list[str] = []
    docs: dict[str, dict] = {}
    for name in ORDER:
        path = env_dir / name / "environment.yaml"
        if not path.exists():
            errors.append(f"{name}: {path} nao existe")
            continue
        doc = yaml.safe_load(path.read_text(encoding="utf-8")) or {}
        docs[name] = doc
        for key, kind in REQUIRED.items():
            if not isinstance(doc.get(key), kind):
                errors.append(f"{name}: campo obrigatorio `{key}` ausente ou com tipo errado")
        if doc.get("name") != name:
            errors.append(f"{name}: `name` deve ser '{name}' (esta '{doc.get('name')}')")
        if doc.get("status") not in ("active", "planned"):
            errors.append(f"{name}: `status` deve ser active ou planned")
        if doc.get("status") == "active":
            for dotted in REQUIRED_WHEN_ACTIVE:
                if get(doc, dotted) in (None, ""):
                    errors.append(f"{name}: ambiente ativo precisa de `{dotted}`")
        if get(doc, "approval.github_environment") != name:
            errors.append(f"{name}: approval.github_environment deve ser '{name}'")
        for dotted, value in walk("", doc):
            if SECRET_KEYS.search(dotted.split(".")[-1]) and value not in (None, ""):
                errors.append(f"{name}: `{dotted}` parece guardar segredo; segredos ficam no Vault")
            # o YAML le 0x... como numero: a checagem vale para qualquer valor, como texto e como hex
            texts = [str(value)] + ([f"0x{value:064x}"] if isinstance(value, int) and value > 2**200 else [])
            if value is not None and any(p.search(t) for p in SECRET_PATTERNS for t in texts):
                errors.append(f"{name}: valor de `{dotted}` tem cara de segredo")

    # regras do ADR 0023
    dev, homolog, prod = (docs.get(n, {}) for n in ORDER)
    if get(dev, "approval.required_reviewers") != 0:
        errors.append("dev: deploy automatico (required_reviewers = 0)")
    for name, doc in (("homolog", homolog), ("prod", prod)):
        if (get(doc, "approval.required_reviewers") or 0) < 1:
            errors.append(f"{name}: exige ao menos 1 aprovacao de outra pessoa (D151)")
    if get(homolog, "artifacts.source") != "promoted-from-dev":
        errors.append("homolog: o artefato vem promovido de dev (D150)")
    if get(prod, "artifacts.source") != "promoted-from-homolog":
        errors.append("prod: o artefato vem promovido de homolog (D150)")
    if get(prod, "contracts.deploy") != "safe-timelock":
        errors.append("prod: contratos so por Safe + Timelock")
    if get(dev, "data") != "synthetic" or get(homolog, "data") != "synthetic":
        errors.append("dev e homolog so com dados sinteticos")
    ids = [get(d, "blockchain.chain_id") for d in (dev, homolog, prod) if get(d, "blockchain.chain_id")]
    if len(ids) != len(set(ids)):
        errors.append(f"chain_id repetido entre ambientes: {ids}")
    for name, doc in docs.items():
        if get(doc, "contracts.activation") != "paused-until-verified":
            errors.append(f"{name}: contratos nascem pausados ate a verificacao dos papeis (D118)")
    return errors


def main() -> int:
    env_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "deploy/environments")
    errors = validate(env_dir)
    for e in errors:
        print(f"FAIL  {e}")
    if not errors:
        for name in ORDER:
            doc = yaml.safe_load((env_dir / name / "environment.yaml").read_text(encoding="utf-8"))
            print(f"PASS  {name} ({doc['status']}): rede {doc['blockchain']['network']}, "
                  f"chainId {doc['blockchain']['chain_id'] or 'pendente'}, "
                  f"aprovacoes {doc['approval']['required_reviewers']}")
    print("RESULTADO: PASS" if not errors else f"RESULTADO: FAIL ({len(errors)})")
    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
