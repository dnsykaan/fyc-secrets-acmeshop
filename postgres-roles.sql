-- À exécuter dans PostgreSQL (superutilisateur acmeshop) :
-- kubectl exec -it -n app postgres-0 -- psql -U acmeshop -d acmeshop -f - < postgres-roles.sql

-- Rôle "modèle" : droits de l'application, sans login
CREATE ROLE acmeshop_app NOLOGIN;
GRANT CONNECT ON DATABASE acmeshop TO acmeshop_app;
GRANT USAGE, CREATE ON SCHEMA public TO acmeshop_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO acmeshop_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO acmeshop_app;

-- Compte de service de Vault (mot de passe initial changé ensuite par rotate-root)
CREATE ROLE vaultadmin WITH LOGIN CREATEROLE PASSWORD '<mot-de-passe-initial>';
GRANT acmeshop_app TO vaultadmin WITH ADMIN OPTION;
