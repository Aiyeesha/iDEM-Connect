# 📘 Fiche technique — `OrderInsertionHandler.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                    | Détail                                                          |
| -------------------------- | --------------------------------------------------------------- |
| **Nom de la classe**       | `OrderInsertionHandler`                                         |
| **Type**                   | Classe Apex (handler `after insert`)                            |
| **Règle métier concernée** | RG-02 — Cocher `Account.Active__c` dès qu’un `Order` est inséré |
| **Objet Salesforce ciblé** | `Order`, indirectement `Account`                                |
| **Déclenchée par**         | `OrderTrigger` (`after insert`)                                 |
| **Visibilité**             | `public with sharing`                                           |
| **Dépendances directes**   | `Order`, `Account`, `Security.stripInaccessible()`              |
| **Appelée dans les tests** | `OrderInsertionHandlerTest`                                     |
| **Code Coverage**          | ✅ 91 %                                                          |
| **DML interne**            | ✅ `Database.update()`                                           |
| **Modèle de sécurité**     | ✅ CRUD / FLS respectés                                          |
| **Bulk-safe**              | ✅ Oui                                                           |

---

## 2. 🧠 Description fonctionnelle globale

Cette classe implémente la règle RG-02 côté **insertion** :

> Lorsqu’un `Order` est créé et rattaché à un `Account`, le champ `Active__c` de cet `Account` doit automatiquement être **coché** (`true`), peu importe le statut de la commande.

---

## 3. 🔍 Détail de la méthode principale

### 🔹 `handlePostInsert(List<Order> newOrders)`

```apex
public static void handlePostInsert(List<Order> newOrders)
```

| Élément          | Détail                                                                 |
| ---------------- | ---------------------------------------------------------------------- |
| **Paramètre**    | Liste d’`Order` insérés (`Trigger.new`)                                |
| **Type**         | Méthode `static`                                                       |
| **Retour**       | `void`                                                                 |
| **FLS**          | Vérifie `Account.isUpdateable()` ET `Account.Active__c.isUpdateable()` |
| **Fallback**     | Ne fait rien si permissions manquantes                                 |
| **Sanitisation** | Via `stripInaccessible(UPDATABLE)`                                     |

#### 🔁 Étapes internes :

1. ✅ **Early return** si liste vide ou `null`
2. 📎 Collecte des `AccountId` présents dans les `Order`
3. 🔒 Vérifie permissions FLS sur `Account` et champ `Active__c`
4. 📦 Prépare une liste d’`Account(Id, Active__c = true)`
5. 🧼 Nettoie via `Security.stripInaccessible()`
6. 🛠 Effectue un `Database.update(..., false)`
7. 📋 Logue les éventuelles erreurs de mise à jour

---

## 4. 🧪 Couverture de test

| Élément              | Détail                      |
| -------------------- | --------------------------- |
| **Classe de test**   | `OrderInsertionHandlerTest` |
| **Coverage**         | ✅ 91 %                      |
| **Scénarios testés** |                             |

* ✅ Création de `Order` → `Active__c = true` sur `Account`
* ✅ Mise à jour ignorée si FLS non autorisé
* ✅ Early return si liste vide ou `null`
* ✅ Cas d’échec DML (ex: `Account` supprimé) → log d’erreur

---

## 5. ✅ Bonnes pratiques appliquées

| Bonne pratique        | Appliquée ? | Détail                                       |
| --------------------- | ----------- | -------------------------------------------- |
| Traitement bulk-safe  | ✅           | Fonctionne sur plusieurs Orders              |
| Vérification FLS      | ✅           | Champ + objet vérifiés avant DML             |
| Reprise sur erreur    | ✅           | `update(..., false)` + logs                  |
| Aucun DML dans boucle | ✅           | Tous les updates sont groupés                |
| Aucun champ en dur    | ✅           | `Active__c` référencé proprement             |
| Logging d'erreurs     | ✅           | Chaque SaveResult est inspecté               |
| Test du guard clause  | ✅           | Liste vide ou `null` → testé                 |
| Trigger isolé         | ✅           | Logique métier séparée proprement            |
| Lecture minimale      | ✅           | Aucune requête SOQL, fonctionne avec les Ids |
| Sécurité stricte      | ✅           | Refuse d’agir si FLS insuffisant             |

---

## 6. 🧭 Schéma fonctionnel simplifié

```
OrderTrigger (after insert)
    └──> OrderInsertionHandler.handlePostInsert(Trigger.new)
            ├──> Collecte des AccountId liés
            ├──> Vérifie FLS
            ├──> Met Account.Active__c = true
            └──> Mise à jour sécurisée
```

---
