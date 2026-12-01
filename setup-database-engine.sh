#!/bin/sh
# Configuration du moteur database de Vault pour AcmeShop (séquence S4.3).
# À lancer DANS le pod vault-0, après "vault login" :
#   kubectl cp creation.sql projetfyc-app-policy.hcl setup-database-engine.sh vault/vault-0:/tmp/
#   kubectl exec -it -n vault vault-0 -- sh /tmp/setup-database-engine.sh
set -e
: "${VAULTADMIN_PASSWORD:?Définir VAULTADMIN_PASSWORD (mot de passe initial de vaultadmin)}"

vault secrets enable database || true

vault write database/config/acmeshop-db \
  plugin_name=postgresql-database-plugin \
  allowed_roles="acmeshop" \
  connection_url="postgresql://{{username}}:{{password}}@postgres.app.svc.cluster.local:5432/acmeshop?sslmode=disable" \
  username="vaultadmin" \
  password="$VAULTADMIN_PASSWORD"

# Le mot de passe saisi ci-dessus devient invalide : seul Vault connaît le nouveau
vault write -force database/rotate-root/acmeshop-db

vault write database/roles/acmeshop \
  db_name=acmeshop-db \
  creation_statements=@/tmp/creation.sql \
  default_ttl=1h \
  max_ttl=24h

vault policy write projetfyc-app /tmp/projetfyc-app-policy.hcl

echo "Test :"
vault read database/creds/acmeshop
