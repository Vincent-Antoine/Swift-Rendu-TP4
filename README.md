# Swift-Rendu-TP4 — SwiftMarket

Rendu TP : **API REST** (Vapor) + **client CLI** (Swift Package Manager).

| Dossier | Rôle |
|---------|------|
| `swiftmarket-server/` | Serveur Vapor, Fluent, SQLite |
| `swiftmarket-client/` | Exécutable `SwiftMarketClient` (ArgumentParser) |

## Prérequis

- **Swift** 5.9+ (`swift --version`)
- **Linux**, **macOS** ou **WSL**

## Lancer le serveur (terminal 1)

```bash
cd swiftmarket-server
swift build
swift run
```

L’API est disponible sur **http://127.0.0.1:8080** (souvent annoncé dans les logs).

La base **`db.sqlite`** est créée automatiquement au premier lancement (non versionnée).

## Lancer le client CLI (terminal 2)

```bash
cd swiftmarket-client
swift build
swift run SwiftMarketClient --help
```

Le client contacte **http://localhost:8080** : le serveur doit être démarré.

### Exemples

```bash
swift run SwiftMarketClient users
swift run SwiftMarketClient listings
swift run SwiftMarketClient create-user --username alice --email alice@example.com
```

## Vérification rapide (curl)

Avec le serveur actif :

```bash
curl -s http://localhost:8080/users
curl -s http://localhost:8080/listings
```

---

**Dépôt :** [github.com/Vincent-Antoine/Swift-Rendu-TP4](https://github.com/Vincent-Antoine/Swift-Rendu-TP4)
