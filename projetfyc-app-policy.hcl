# Policy Vault du service account projetfyc-app (namespace app)
path "projetfyc-app/data/*" {
  capabilities = ["read"]
}
path "database/creds/acmeshop" {
  capabilities = ["read"]
}
