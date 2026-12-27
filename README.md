# DSMI TECHNOLOGIES — Installation en Local

Ce package contient l'application complète prête à tourner en local sur votre machine (0 DH).

## Option 1 : Démarrage rapide avec Docker (Recommandé)
1. Installez **Docker Desktop** sur votre PC (Windows / Mac / Linux).
2. Ouvrez un terminal dans ce dossier et lancez :
   ```bash
   docker compose up -d
   ```
3. Ouvrez votre navigateur sur **`http://localhost:3000`**.
   - Compte Administrateur : `admin@dsmi.ma` / `admin123`
   - Compte Employé : `employe@dsmi.ma` / `emp123`

## Option 2 : Installation directe sans Docker (Node.js + PostgreSQL)
1. Installez **Node.js 20+** et **PostgreSQL 16**.
2. Créez la base `dsmi_stock` et exécutez `schema.sql` :
   ```bash
   psql -U postgres -c "CREATE DATABASE dsmi_stock;"
   psql -U postgres -d dsmi_stock -f schema.sql
   ```
3. Copiez `.env.example` vers `.env` puis ajustez `DATABASE_URL`.
4. Installez les dépendances et démarrez le serveur :
   ```bash
   npm install
   npm start
   ```
5. Ouvrez **`http://localhost:3000`**.

## Publier ensuite sur `stock.dsmi.ma` (0 DH)
Installez **Cloudflare Tunnel (`cloudflared`)** sur le PC local et pointez `stock.dsmi.ma` vers `http://localhost:3000` pour obtenir un accès HTTPS sécurisé depuis n'importe où.
