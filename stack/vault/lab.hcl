# Vault do laboratorio (ADR 0014): modo dev, estado em memoria, recriado por stack/vault/setup.sh.
# O listener http do modo dev fica so em 127.0.0.1 do container, para o script de setup.
# Os servicos usam este listener: TLS com certificado de cliente obrigatorio (mTLS).
listener "tcp" {
  address                            = "0.0.0.0:8210"
  tls_cert_file                      = "/pki/vault.crt"
  tls_key_file                       = "/pki/vault.pk8"
  tls_client_ca_file                 = "/pki/ca.crt"
  tls_require_and_verify_client_cert = true
  tls_min_version                    = "tls12"
}

# O Andromeda nao concede IPC_LOCK; em producao o mlock fica ligado (R4 e a decisao de unseal tratam disso).
disable_mlock = true
