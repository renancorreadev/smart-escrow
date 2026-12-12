#!/usr/bin/env bash
# Inicializa o token "smartescrow" no SoftHSM2 (idempotente) e grava a configuracao do SunPKCS11 com o slot dele.
# PINs vem de stack/secrets/lab.env (laboratorio). Em producao, HSM de verdade e PINs fora do container.
set -euo pipefail
LABEL=smartescrow
CFG=/var/lib/softhsm/tokens/pkcs11.cfg

slot_of_token() {
  softhsm2-util --show-slots | awk -v label="$LABEL" '
    /^Slot /                         { slot = $2 }
    $1 == "Label:" && $2 == label     { print slot; exit }'
}

# --reset apaga o token e todas as chaves (so laboratorio; os enderecos dos papeis mudam).
if [[ "${1:-}" == "--reset" && -n "$(slot_of_token)" ]]; then
  softhsm2-util --delete-token --token "$LABEL" >/dev/null
  echo "token   $LABEL apagado"
fi

if [[ -z "$(slot_of_token)" ]]; then
  softhsm2-util --init-token --free --label "$LABEL" --so-pin "$HSM_SO_PIN" --pin "$HSM_USER_PIN" >/dev/null
  echo "token   $LABEL inicializado"
fi
SLOT="$(slot_of_token)"

cat > "$CFG" <<EOF
# Gerado por init-token.sh: SunPKCS11 apontando para o token $LABEL.
name = SoftHSM
library = /usr/lib/softhsm/libsofthsm2.so
slot = $SLOT
# Chaves privadas sensiveis, nao extraiveis e so para assinar (sem decrypt, unwrap nem sign-recover).
attributes(generate, CKO_PRIVATE_KEY, *) = {
  CKA_SENSITIVE = true
  CKA_EXTRACTABLE = false
  CKA_SIGN = true
  CKA_DECRYPT = false
  CKA_UNWRAP = false
  CKA_SIGN_RECOVER = false
  CKA_DERIVE = false
}
attributes(generate, CKO_PUBLIC_KEY, *) = {
  CKA_VERIFY = true
  CKA_ENCRYPT = false
  CKA_WRAP = false
  CKA_VERIFY_RECOVER = false
  CKA_DERIVE = false
}
attributes(import, CKO_PRIVATE_KEY, *) = {
  CKA_SENSITIVE = true
  CKA_EXTRACTABLE = false
  CKA_DECRYPT = false
  CKA_UNWRAP = false
  CKA_SIGN_RECOVER = false
  CKA_DERIVE = false
}
EOF
echo "token   $LABEL no slot $SLOT; configuracao em $CFG"
