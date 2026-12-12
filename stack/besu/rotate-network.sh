#!/usr/bin/env bash
# Recreates the identity of the laboratory Besu network: new keys for the 4 validators (P30), genesis with the hard
# forks up to Osaka (D138) and static-nodes with the new enodes. Runs in the sandbox: bash stack/besu/rotate-network.sh
# Never prints a private key. Then: docker compose ... down && up (see stack/besu/README.md).
set -euo pipefail
cd "$(dirname "$0")"

NODES=4
IP_BASE=172.20.0.1  # node-N -> 172.20.0.1N
DATA_PATH="/opt/besu/data/osaka-1"  # new chain; the old one (London) stays untouched at the previous path

addresses=()
enodes=()
umask 077
for n in $(seq 1 "$NODES"); do
  dir="node-$n"
  # cast 1.10: {"data": [{"address", "public_key", "private_key"}], ...}
  pk=$(cast wallet new --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["data"][0]["private_key"])')
  pub=$(cast wallet public-key --private-key "$pk")
  addr=$(cast wallet address --private-key "$pk" | tr '[:upper:]' '[:lower:]')
  printf '%s' "$pk" > "$dir/key"
  printf '%s' "$pub" > "$dir/key.pub"
  unset pk
  addresses+=("$addr")
  enodes+=("enode://${pub#0x}@${IP_BASE}${n}:30303")
  echo "node-$n  validador $addr"
done
chmod 644 node-*/key node-*/key.pub  # the Besu container reads as another user; the whole folder is laboratory only

# QBFT extraData: RLP([32-byte vanity, [validators], [] votes, round 0, [] seals]), validators in ascending order
sorted=$(printf '%s\n' "${addresses[@]}" | sort)
list=$(printf '"%s",' $sorted)
vanity=0x$(printf '0%.0s' $(seq 1 64))
extra=$(cast to-rlp "[\"$vanity\", [${list%,}], [], \"0x\", []]")

python3 - "$extra" <<'EOF'
import json, sys
extra = sys.argv[1]
forks = {"berlinBlock": 0, "londonBlock": 0, "shanghaiTime": 0, "cancunTime": 0, "pragueTime": 0, "osakaTime": 0}
for path, key in (("genesis.json", None), ("qbftConfigFile.json", "genesis")):
    doc = json.load(open(path))
    g = doc[key] if key else doc
    cfg = g["config"]
    for k in [k for k in cfg if k.endswith("Block") or k.endswith("Time")]:
        del cfg[k]
    rebuilt = {"chainId": cfg.pop("chainId"), **forks, **cfg}
    g["config"] = rebuilt
    if key is None:
        g["extraData"] = extra
    json.dump(doc, open(path, "w"), indent=2)
    open(path, "a").write("\n")
print("genesis: hard forks ate Osaka; extraData com os validadores novos")
EOF

for n in $(seq 1 "$NODES"); do
  dir="node-$n"
  others=()
  for m in $(seq 1 "$NODES"); do [ "$m" != "$n" ] && others+=("\"${enodes[$((m - 1))]}\""); done
  joined=$(printf '%s,' "${others[@]}")
  printf '[%s]\n' "${joined%,}" > "$dir/static-nodes.json"
  # new data-path and static-nodes (the compose bootnode still points to the old node-1 enode)
  sed -i -e "s#^data-path=.*#data-path=\"$DATA_PATH\"#" "$dir/config.toml"
  grep -q '^static-nodes-file=' "$dir/config.toml" \
    || sed -i '/^data-path=/a static-nodes-file="/config/node/static-nodes.json"' "$dir/config.toml"
done
echo "static-nodes.json e config.toml atualizados (data-path $DATA_PATH)"
