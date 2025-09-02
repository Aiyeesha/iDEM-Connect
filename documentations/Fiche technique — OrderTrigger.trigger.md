# 📘 Fiche technique — `OrderTrigger.trigger`

---

## 1. 🗂️ Fiche signalétique

| Élément                      | Détail                                                                           |
| ---------------------------- | -------------------------------------------------------------------------------- |
| **Nom du déclencheur**       | `OrderTrigger`                                                                   |
| **Type**                     | Trigger Apex                                                                     |
| **Objet Salesforce ciblé**   | `Order`                                                                          |
| **Événements gérés**         | `before update`, `after insert`, `after delete`                                  |
| **Logique métier concernée** | RG-01 (activation sans produit), RG-02 (activation/désactivation de `Active__c`) |
| **Classes appelées**         | `OrderValidationHandler`, `OrderInsertionHandler`, `OrderDeletionHandler`        |
| **Tests associés**           | Couverture indirecte via les tests des handlers (`@isTest`)                      |
| **Sécurité Apex**            | ✅ 100 % déléguée aux classes appelées                                            |
| **Trigger bulk-safe**        | ✅ Oui (aucun DML ou SOQL dans le trigger lui-même)                               |

---

## 2. 🧠 Description fonctionnelle globale

Le déclencheur `OrderTrigger` orchestre l’application de plusieurs règles métier essentielles liées aux `Order` dans Salesforce :

* RG-01 : Valider qu’un Order activé a des produits.
* RG-02 : Maintenir la synchronisation du champ `Active__c` sur l’Account parent lors d’insertion ou suppression d’Order.

Le trigger suit scrupuleusement la bonne pratique **"1 trigger par objet"** et délègue **toute la logique** à des **handlers spécialisés**.
Il ne contient **aucune logique métier directe**, ce qui garantit :

* une lisibilité optimale,
* une maintenance simplifiée,
* une testabilité accrue.

---

## 3. 🔍 Détail comportemental par événement

---

### 🔹 `before update` — RG-01

#### 📌 Objectif :

Empêcher l’activation (`Status = 'Activated'`) d’un `Order` s’il ne contient **aucun produit** (`OrderItem`).

#### 📤 Appel :

```apex
OrderValidationHandler.handleStatusValidation(Trigger.new, Trigger.oldMap);
```

#### 🧠 Traitement effectué :

* Compare le champ `Status` avant et après modification.
* Si un Order passe de `Draft` à `Activated`, vérifie l'existence d'au moins un `OrderItem`.
* Si aucun produit n’est associé → blocage avec `addError()` sur le champ `Status`.

#### ✅ Avantages :

* Validation pré-DML : empêche la transaction de passer.
* Sécurité métier assurée sans logique dans le trigger.
* Gestion multi-enregistrement (bulk).

---

### 🔹 `after insert` — RG-02 (activation de l'Account)

#### 📌 Objectif :

Activer (`Active__c = true`) automatiquement un `Account` si un Order y est associé.

#### 📤 Appel :

```apex
OrderInsertionHandler.handlePostInsert(Trigger.new);
```

#### 🧠 Traitement effectué :

* Récupère les `AccountId` depuis les `Orders` insérés.
* Met à jour le champ `Active__c = true` via update sécurisé (stripInaccessible).

#### ✅ Avantages :

* Exécution post-insertion : cohérence avec données persistées.
* Respect FLS et bulk DML.

---

### 🔹 `after delete` — RG-02 (désactivation de l'Account)

#### 📌 Objectif :

Désactiver (`Active__c = false`) un `Account` si tous ses `Orders` ont été supprimés.

#### 📤 Appel :

```apex
OrderDeletionHandler.handlePostDelete(Trigger.old);
```

#### 🧠 Traitement effectué :

* Identifie les `AccountId` liés aux `Orders` supprimés.
* Recompte les Orders restants pour ces comptes.
* Si aucun Order restant → met `Active__c = false`.

#### ✅ Avantages :

* Événement `after delete` adapté (accès aux anciennes valeurs).
* Traitement bulk-compatible avec FLS respecté.

---

## 4. 📄 Code source du déclencheur

```apex
trigger OrderTrigger on Order (before update, after insert, after delete) {
    
    if (Trigger.isBefore && Trigger.isUpdate) {
        OrderValidationHandler.handleStatusValidation(Trigger.new, Trigger.oldMap);
    }

    if (Trigger.isAfter && Trigger.isInsert) {
        OrderInsertionHandler.handlePostInsert(Trigger.new);
    }

    if (Trigger.isAfter && Trigger.isDelete) {
        OrderDeletionHandler.handlePostDelete(Trigger.old);
    }
}
```

---

## 5. 🧪 Couverture de test

| Élément                   | Détail                                                                                            |
| ------------------------- | ------------------------------------------------------------------------------------------------- |
| **Tests directs**         | ❌ Aucun (conformément aux bonnes pratiques)                                                       |
| **Tests indirects**       | ✅ 100 % via `OrderValidationHandlerTest`, `OrderInsertionHandlerTest`, `OrderDeletionHandlerTest` |
| **Bulk tests**            | ✅ Oui (tous les tests créent plusieurs enregistrements)                                           |
| **Branchements logiques** | ✅ Toutes les branches conditionnelles du trigger sont couvertes                                   |

---

## 6. 🔐 Sécurité et gouvernance

| Élément                             | Respecté ? | Détail                                                 |
| ----------------------------------- | ---------- | ------------------------------------------------------ |
| Aucune requête SOQL dans le trigger | ✅          | Toutes les requêtes sont dans les handlers             |
| Aucun DML dans le trigger           | ✅          | DML délégués aux classes métiers                       |
| Compatible bulk                     | ✅          | Utilise `Trigger.new`, `Trigger.old`, `Trigger.oldMap` |
| Respect des limites gouverneurs     | ✅          | Pas de risque dans le trigger                          |
| Respect du CRUD/FLS                 | ✅          | Géré dans les classes appelées via `stripInaccessible` |

---

## 7. ✅ Bonnes pratiques respectées

| Bonne pratique Apex Salesforce                  | Application |
| ----------------------------------------------- | ----------- |
| ❖ Trigger unique par objet                      | ✅ Oui       |
| ❖ Logique externalisée dans des classes dédiées | ✅ Oui       |
| ❖ Aucun DML ni SOQL dans le trigger             | ✅ Oui       |
| ❖ Compatibilité bulk                            | ✅ Oui       |
| ❖ Séparation claire des responsabilités         | ✅ Oui       |
| ❖ Nom des handlers explicite                    | ✅ Oui       |
| ❖ Code testable et modulaire                    | ✅ Oui       |

---
