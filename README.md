# GDL Haf — Application de gestion des ventes hors ligne

Application Flutter de gestion des ventes ponctuelles (marchés, salons, événements).
Fonctionne 100 % hors ligne. Données stockées localement (SQLite).

## Utilisation

1. On créé un catalogue en important un fichier CSV (structure indiquée dans l'appli)
2. On ouvre une journée
    2.1. On créé une transaction, on ajoute des produits à la main ou en utilisant la caméra du téléphone comme scanner de QRCode / codes à barres
    2.2. On enregistre le paiement
3. On clôture une journée en cliquant sur "exporter"
4. On récupère un fichier ODS comprenant toutes les infos de la journée (qu'il est alors possible de réimporter ailleurs dans son système d'information)
5. etc. 

## Structure du projet

```
lib/
├── main.dart                          # Point d'entrée
└── src/
    ├── domain/
    │   ├── models/                    # Modèles de données
    │   │   ├── day.dart
    │   │   ├── product.dart
    │   │   ├── barcode.dart
    │   │   ├── transaction.dart
    │   │   ├── transaction_item.dart
    │   │   ├── payment.dart
    │   │   ├── payment_method.dart
    │   │   ├── settings.dart
    │   │   └── cart_item.dart
    │   ├── repositories/              # Interfaces
    │   │   ├── day_repository.dart
    │   │   ├── product_repository.dart
    │   │   ├── transaction_repository.dart
    │   │   ├── payment_repository.dart
    │   │   └── settings_repository.dart
    │   └── services/                  # Services métier
    │       ├── cart_service.dart
    │       └── export_service.dart
    ├── data/
    │   ├── database/                  # Drift (SQLite)
    │   │   ├── schema.dart
    │   │   └── database.dart
    │   └── repositories/              # Implémentations
    │       ├── day_repository_impl.dart
    │       ├── product_repository_impl.dart
    │       ├── transaction_repository_impl.dart
    │       ├── payment_repository_impl.dart
    │       └── settings_repository_impl.dart
    └── presentation/
        ├── app.dart                   # Widget racine
        ├── app_router.dart            # Navigation (GoRouter)
        ├── screens/                   # Écrans
        │   ├── home_screen.dart
        │   ├── day_screen.dart
        │   ├── basket_screen.dart
        │   ├── payment_screen.dart
        │   ├── catalog_screen.dart
        │   └── settings_screen.dart
        └── providers/                 # État (Riverpod)
            ├── day_provider.dart
            ├── product_provider.dart
            ├── transaction_provider.dart
            └── settings_provider.dart
test/
├── domain/                            # Tests unitaires
│   ├── cart_service_test.dart
│   ├── day_model_test.dart
│   ├── product_model_test.dart
│   ├── transaction_model_test.dart
│   └── export_service_test.dart
└── integration/                       # Tests d'intégration
    └── flow_test.dart
```

## Architecture

L'application suit une architecture **Clean Architecture** :

- **Domain** : Modèles, interfaces de repositories, services métier (sans dépendances externes)
- **Data** : Implémentations des repositories (drift/SQLite)
- **Presentation** : Écrans (Flutter), providers (Riverpod), navigation (GoRouter)

### Base de données (Drift/SQLite)

| Table | Rôle |
|-------|------|
| `DAYS` | Journées de vente |
| `PRODUCTS` | Catalogue produits |
| `PRODUCT_BARCODES` | Codes-barres associés aux produits |
| `TRANSACTIONS` | Transactions |
| `TRANSACTION_ITEMS` | Lignes de transaction |
| `PAYMENTS` | Encaissements |
| `APP_SETTINGS` | Paramètres de l'app |

Tous les montants financiers sont stockés en **centimes d'euros (entiers)**.

## Installation

### Prérequis

- Flutter >= 3.24.0
- Dart >= 3.4.0
- (Optionnel) Docker >= 24.0

```bash
# Récupérer les dépendances
flutter pub get

# Générer le code drift
dart run build_runner build --delete-conflicting-outputs

# Lancer en mode développement (Chrome / Web)
flutter run -d chrome
```

### Lancer en mode développement (serveur web)

```bash
flutter run -d web-server --web-port=8080
```

### Lancer avec Docker

```bash
docker compose up --build
```
Accès : [http://localhost:8080](http://localhost:8080)

### Build APK

```bash
flutter build apk --release
```

### Lancer les tests

```bash
flutter test
```

## Fonctionnalités

- [x] Ouverture / clôture de journée de vente
- [x] Catalogue produits (import / recherche)
- [x] Panier (scan codes-barres / recherche manuelle)
- [x] Paiements (espèces, CB, chèque, autre — paiement mixte)
- [x] Export ODS / CSV (3 feuilles)
- [x] Tests unitaires et d'intégration
- [ ] Scanner codes-barres (code prêt, nécessite `mobile_scanner`)
- [ ] Import catalogue (CSV / XLSX / ODS — structure prête)
- [ ] Export DB (SQLite)
- [ ] Sauvegarde / restauration

## Stack technique

| Élément | Choix |
|---------|-------|
| Langue | Dart (Flutter) |
| Navigation | GoRouter |
| État | Riverpod |
| Base de données | Drift (SQLite) |
| Scanner | mobile_scanner |
| Export ODS | Exportateur maison (ZIP XML) |
| Export CSV | CSV maison |

## Licence

Ce projet est sous licence [GNU General Public License v3](LICENSE).
© Graines de Liberté - Hadoù ar Frankiz
