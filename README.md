# Gestion des secrets : du pipeline GitLab au cluster Kubernetes

Dépôt du lab du cours FYC (Mastère 2 Cybersécurité, ESGI Lyon).
Équipe : Kaan DINCSOY, Anthony RAMBAUD, Guillaume BAUSSART.

Fil rouge : **AcmeShop**, une petite boutique (Flask + PostgreSQL 16) déployée sur k3s,
dont on fait disparaître progressivement les secrets statiques.

| Étape | Où les identifiants de la base sont stockés | Fichier |
|---|---|---|
| 1. Point de départ (S3.1) | Secret Kubernetes natif (simple base64) | `acmeshop/02-acmeshop.yaml` |
| 2. Credentials dynamiques (S4.3) | Générés à la demande par Vault, durée de vie 1 h | `vault/` |
| 3. Injection dans le pod (S5.2) | Fichier `/vault/secrets/db.env` écrit par le Vault Agent | `acmeshop/03-acmeshop-vault.yaml` |
| 4. Contrôle dans la CI | Scan gitleaks de tout l'historique à chaque push | `.gitlab-ci.yml` |

## Architecture du lab

| VM | Rôle |
|---|---|
| vm-gitlab | GitLab CE + GitLab Runner (executor Docker) |
| srv-master | k3s control-plane |
| srv-worker | k3s worker : Vault, Vault Agent Injector, AcmeShop, PostgreSQL |

Logiciels : k3s, Helm, HashiCorp Vault (chart `hashicorp/vault`), cert-manager, PostgreSQL 16, gitleaks.

## Arborescence

```
acmeshop/
  01-postgres.yaml          PostgreSQL 16 (StatefulSet + Service)
  02-acmeshop.yaml          Application, identifiants via Secret natif
  03-acmeshop-vault.yaml    Application, identifiants dynamiques injectés par Vault
vault/
  values.yml                Valeurs Helm de Vault (TLS, LoadBalancer, injector)
  postgres-roles.sql        Rôles PostgreSQL acmeshop_app et vaultadmin
  creation.sql              Modèle SQL des utilisateurs dynamiques
  projetfyc-app-policy.hcl  Policy Vault de l'application
  setup-database-engine.sh  Configuration du moteur database (S4.3)
k3s/
  deployment.yaml           Application de test projetfyc-app (nginx), déployée par le pipeline,
                            avec un secret KV lu dans Vault par l'Agent Injector
dockerfile, index.html      Image de l'application de test
.gitlab-ci.yml              Pipeline : scan de secrets -> build de l'image -> déploiement sur k3s
```

## Déroulé

**1. Base de données et application avec un Secret natif**

Le Secret n'est pas dans le dépôt : il se crée à la main, avec des valeurs fictives de TP.

```bash
kubectl create secret generic acmeshop-db -n app \
  --from-literal=username=acmeshop --from-literal=password='<mot-de-passe-TP>'
kubectl apply -f acmeshop/01-postgres.yaml
kubectl apply -f acmeshop/02-acmeshop.yaml
```

Page web : `http://<IP-noeud>:30080/` et `http://<IP-noeud>:30080/health`.

**2. Credentials dynamiques avec Vault** : appliquer `vault/postgres-roles.sql` dans PostgreSQL,
puis lancer `vault/setup-database-engine.sh` dans le pod `vault-0`.

**3. Injection dans le pod**

```bash
kubectl apply -f acmeshop/03-acmeshop-vault.yaml
```

La page `/health` affiche alors un utilisateur `v-kubernet-acmeshop-...` et la source « fichier Vault ».

**4. Pipeline GitLab** : chaque push lance d'abord `gitleaks` sur tout l'historique Git.
Un secret détecté fait échouer le pipeline avant le build et le déploiement. Sur `main`,
l'image de l'application de test est ensuite construite, poussée dans le registre GitLab
et déployée sur k3s (`k3s/deployment.yaml`).

## Avertissement

Environnement de laboratoire. Les adresses IP sont celles d'un réseau privé de TP ;
aucun secret réel n'est présent dans ce dépôt.
