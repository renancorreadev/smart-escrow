# Laboratory Vault (ADR 0014): dev mode, in-memory state, recreated by stack/vault/setup.sh.
# The dev-mode http listener stays on the container's 127.0.0.1 only, for the setup script.
# Services use this listener: TLS with a mandatory client certificate (mTLS).
listener "tcp" {
  address                            = "0.0.0.0:8210"
  tls_cert_file                      = "/pki/vault.crt"
  tls_key_file                       = "/pki/vault.pk8"
  tls_client_ca_file                 = "/pki/ca.crt"
  tls_require_and_verify_client_cert = true
  tls_min_version                    = "tls12"
}

# Andromeda does not grant IPC_LOCK; in production mlock stays on (R4 and the unseal decision cover it).
disable_mlock = true
