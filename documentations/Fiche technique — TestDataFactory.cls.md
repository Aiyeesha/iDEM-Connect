# 📘 Fiche technique — `TestDataFactory.cls`

**Rôle :** *Générer, insérer et nettoyer les données de test unitaires pour tous les composants Apex du projet*

**Utilisée par :** Toutes les classes de test du projet

---

## 🧾 1. Fiche signalétique

| Élément | Détail |
| --- | --- |
| **Nom de la classe** | `TestDataFactory` |
| **Type** | Classe Apex de test |
| **Accès** | `@isTest` + méthodes `public static` |
| **Responsabilité** | Générer toutes les entités nécessaires aux tests Apex |
| **Modularité** | Séparée par types d’entités et usages (génération, insertion, nettoyage) |
| **Réutilisable** | ✅ Oui |
| **Statut** | ✅ Complètement implémentée et utilisée |

---

## 🎯 2. Objectif technique

- Factoriser la création de données de test dans une seule classe commune
- Faciliter la **réutilisation**, la **lisibilité** et la **maintenabilité** des tests
- Permettre une **variation des jeux de données** (prefix, quantités, statuts…)
- Éviter les duplications dans chaque classe de test

---

## ⚙️ 3. Comportement et logique

### 🔹 Méthodes `generateX()`

- Génèrent des listes **non insérées** (`List<Account>`, `List<Order>`...)
- Utilisées pour manipuler ou enrichir les objets avant `insert`

### 🔹 Méthodes `createX()`

- Génèrent et insèrent les données immédiatement
- Renvoient les objets avec leur `Id` défini
- Utilisent `insert`, `update`, `delete` en bloc

### 🔹 Méthodes spécifiques

- `createTestUser()` : création d’un utilisateur avec ou sans rôle
- `runAsTestUser()` : exécution de tests dans un contexte `System.runAs`
- `deleteTestData()` : nettoyage complet des données (utilisé en fin de test)

---

## 🧩 4. Structure et organisation

| Section | Objectif | Méthodes clés |
| --- | --- | --- |
| **1. Génération Account/Contract** | Données de base | `generateAccounts`, `generateContracts` |
| **2. Génération produit/pricing** | RG-01 | `generateProducts`, `generatePricebookEntries` |
| **3. Génération Order/OrderItem** | RG-01 / RG-02 | `generateOrders`, `generateOrderItems` |
| **4. Génération de tâches** | RG-03 | `generateTasks` |
| **5. Création immédiate (DML)** | Pour tous les objets | `createX()` (invoque `generateX`) |
| **6. Utilisateur de test** | `System.runAs()` context | `createTestUser`, `runAsTestUser` |
| **7. Nettoyage** | Suppression globale | `deleteTestData()` |
| **8. Utilitaires** | Aléatoire / interface | `getRandomIndex`, `RunnableBlock` |

---

## 🧪 5. Utilisation dans les tests unitaires

| Classe de test | Usage principal |
| --- | --- |
| `OrderStatusValidationTest` | Création d’Orders avec/ sans produits |
| `OrderDeletionHandlerTest` | Création d’Accounts avec plusieurs Orders |
| `AccountReminderBatchTest` | Création de comptes sans Orders ni tâches |
| `Test_OrderValidationHandler` | Cas limite RG-01 avec `addError()` attendu |

🧠 Toutes les données sont cohérentes, testables et respectent les contraintes des objets standards Salesforce.

---

## ✅ 6. Bonnes pratiques respectées

| Bonne pratique | Respectée | Justification |
| --- | --- | --- |
| Données centralisées | ✅ | Aucune duplication dans les classes de test |
| Génération sans DML (`generateX`) | ✅ | Permet d’ajuster les objets avant insertion |
| DML en masse (insert/update) | ✅ | Jamais dans une boucle |
| Encapsulation du `runAs()` | ✅ | Via une interface interne propre |
| Nettoyage automatisé | ✅ | `deleteTestData()` propre et exhaustive |

---

## 📊 7. Couverture et validation

- La classe `TestDataFactory` est **appelée par 100 % des classes de test du projet**
- Elle **garantit** la stabilité et la performance des tests
- Chaque méthode a été **exercée** par au moins un test unitaire

---


## 📁 Extrait — Exemple d’usage recommandé

```
List<Account> accounts = TestDataFactory.createAccounts(2, 'Compte RG01');
List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
List<Order> orders = TestDataFactory.createOrders(contracts, 1, 'Draft');

List<Product2> products = TestDataFactory.createProducts(1, 'Internet');
List<PricebookEntry> entries = TestDataFactory.createPricebookEntries(products, 49.99);
List<OrderItem> items = TestDataFactory.createOrderItems(orders, entries, 1, 1, 3);

```
