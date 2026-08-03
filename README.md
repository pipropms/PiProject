# PiProject - guide de demarrage

Ce depot regroupe trois parties principales :

- `construction-api-develop/construction-api-develop` : API NestJS avec Prisma.
- `constructionFlutter-develop` : application Flutter.
- `construction-dashboard-develop/construction-dashboard-develop` : dashboard Flutter.
- `construction-overridden-dependencies-develop` : packages Flutter modifies, presents dans le depot mais non actifs dans les `pubspec.lock` actuels.

## Versions trouvees dans le projet

Ces versions viennent uniquement des fichiers du depot (`package.json`, `package-lock.json`, `pubspec.yaml`, `pubspec.lock`, `schema.prisma`, fichiers Gradle).

| Outil | Version / contrainte trouvee |
| --- | --- |
| Flutter | `>=3.41.0` dans les `pubspec.lock` de l'application et du dashboard |
| Dart | Application : `>=3.11.0 <4.0.0`; dashboard : `>=3.10.3 <4.0.0` |
| Node.js | Pas de version runtime fixee au niveau projet; le lock contient des contraintes de dependances comme `^18.13.0 || >=20.9.0` et `>=20.0.0` |
| npm | Pas de version npm fixee; `package-lock.json` est en `lockfileVersion: 3` |
| Java | Compatibilite Android `JavaVersion.VERSION_1_8` / `jvmTarget 1.8` |
| PostgreSQL | Provider Prisma `postgresql`; aucune version serveur PostgreSQL n'est fixee |
| NestJS | `@nestjs/core` et `@nestjs/common` `10.4.22`; `@nestjs/cli` `10.4.9` dans le lock |
| Prisma | `prisma` et `@prisma/client` `6.19.3` |

Note : un ancien README de l'application mentionne Flutter `3.19.3`, mais les lockfiles actuels demandent `>=3.41.0`.

## Prerequis

- Git.
- Flutter SDK compatible avec les contraintes ci-dessus.
- Dart fourni avec Flutter.
- Node.js compatible avec les contraintes trouvees dans le lockfile, avec npm capable de lire un lockfile v3.
- Java/JDK installe pour les builds Android.
- PostgreSQL installe localement ou une base PostgreSQL distante.

## Apres git clone

Depuis la racine du depot :

```bash
git clone <url-du-depot>
cd PiProject
```

Installe ensuite chaque partie separement.

## Installation des dependances

API :

```bash
cd construction-api-develop/construction-api-develop
npm install
```

Application Flutter :

```bash
cd constructionFlutter-develop
flutter pub get
```

Dashboard :

```bash
cd construction-dashboard-develop/construction-dashboard-develop
flutter pub get
```

## Configuration `.env` et PostgreSQL

L'API lit `construction-api-develop/construction-api-develop/.env`.

1. Creer le fichier `.env` :

```bash
cd construction-api-develop/construction-api-develop
cp .env.example .env
```

Sous PowerShell, utiliser plutot :

```powershell
Copy-Item .env.example .env
```

2. Remplacer les valeurs sensibles par vos propres valeurs. Ne commitez jamais `.env`.

Variables minimum pour lancer l'API :

```env
PORT=3000
APP_ENV=development
JWT_TOKEN=<jwt_secret>
DATABASE_URL="postgresql://<db_user>:<db_secret>@localhost:5432/<db_name>?schema=public"
DIRECT_URL="postgresql://<db_user>:<db_secret>@localhost:5432/<db_name>?schema=public"
```

Variables selon les services utilises : `BREVO_API_KEY`, `BREVO_FROM_EMAIL`, `BREVO_FROM_NAME`, `SMTP_USER`, `SMTP_PASSWORD`, `ERROR_EMAIL`, `FIREBASE_PROJECT_ID`, `FIREBASE_SERVER_KEY`, `FIREBASE_CLIENT_EMAIL`, `FIREBASE_PRIVATE_KEY`, `GOOGLE_APPLICATION_CREDENTIALS`, `KONNECT_API_KEY`, `INTERNAL_API_SECRET`, `DASHBOARD_URL`, `SITE_VITRINE_URL`, `APP_STORE_URL`, `PLAY_STORE_URL`, `APP_INVITE_URL`.

3. Creer la base PostgreSQL locale si necessaire :

```bash
createdb <db_name>
```

ou :

```bash
psql -U <db_user> -c "CREATE DATABASE <db_name>;"
```

4. Appliquer Prisma :

```bash
npx prisma generate
npx prisma migrate dev
```

Optionnel, pour des donnees de demo :

```bash
npm run demo:seed
```

## Lancer le projet

API NestJS :

```bash
cd construction-api-develop/construction-api-develop
npm run start:dev
```

L'API ecoute sur `http://localhost:3000` par defaut. Swagger est disponible sur `http://localhost:3000/api`.

Application Flutter :

```bash
cd constructionFlutter-develop
flutter run --dart-define=APP_ENV=production --dart-define=API_BASE_URL=http://<adresse-api>:3000
```

Pour un emulateur Android, `<adresse-api>` est souvent `10.0.2.2`. Pour un telephone physique, utiliser l'adresse IP locale de la machine qui lance l'API.

Dashboard Flutter :

```bash
cd construction-dashboard-develop/construction-dashboard-develop
flutter run -d chrome
```

Le dashboard utilise `http://localhost:3000` en developpement. Pour forcer une autre API :

```bash
flutter run -d chrome --dart-define=APP_ENV=production --dart-define=API_BASE_URL=http://<adresse-api>:3000
```

## Erreurs frequentes

`Environment variable not found: DATABASE_URL`

Creer `construction-api-develop/construction-api-develop/.env`, puis renseigner `DATABASE_URL` et `DIRECT_URL`.

`P1001 Can't reach database server`

Verifier que PostgreSQL est lance, que la base existe, et que l'host/port de `DATABASE_URL` sont corrects. Pour une base distante avec pooler, garder `DIRECT_URL` sur l'URL directe si le fournisseur le demande.

`Prisma Client did not initialize`

Executer `npx prisma generate` dans le dossier API.

`nest` n'est pas reconnu ou `Cannot find module`

Executer `npm install` dans `construction-api-develop/construction-api-develop`, puis relancer avec `npm run start:dev`.

`EADDRINUSE: address already in use :::3000`

Une autre application utilise le port `3000`. Arreter ce processus ou changer `PORT` dans `.env`.

Erreur Flutter/Dart de contrainte SDK

Installer une version Flutter compatible avec `>=3.41.0`, puis executer `flutter clean` et `flutter pub get`.

L'application Flutter ne se connecte pas a l'API

Verifier que l'API tourne, que l'URL passee via `API_BASE_URL` est joignable depuis le device, et utiliser `10.0.2.2` pour un emulateur Android.

Erreur Java/Gradle Android

Verifier que Java/JDK est installe, que `JAVA_HOME` pointe vers le JDK, puis relancer `flutter clean` et `flutter pub get`.
