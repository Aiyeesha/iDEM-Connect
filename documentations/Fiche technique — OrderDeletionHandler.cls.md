# 📘 Fiche technique — `OrderDeletionHandler.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                    | Détail                                                                  |
| -------------------------- | ----------------------------------------------------------------------- |
| **Nom de la classe**       | `OrderDeletionHandler`                                                  |
| **Type**                   | Classe Apex (handler d'événement `after delete`)                        |
| **Règle métier concernée** | RG-02 — Décocher `Account.Active__c` si tous les `Order` sont supprimés |
| **Objet Salesforce ciblé** | `Order`, indirectement `Account`                                        |
| **Déclenchée par**         | `OrderTrigger` (`after delete`)                                         |
| **Visibilité**             | `public with sharing` ; comptage des commandes en `without sharing`     |
| **Dépendances directes**   | `Order`, `Account`, `Security.stripInaccessible()`                      |
| **Appelée dans les tests** | `OrderDeletionHandlerTest`                                              |
| **Code Coverage**          | ✅ 95 %                                                                  |
| **DML interne**            | ✅ `Database.update()` sur `Account`                                     |
| **Modèle de sécurité**     | ✅ Respect total du `FLS` et `CRUD`                                      |
| **Bulk-safe**              | ✅ Oui                                                                   |

---

## 2. 🧠 Description fonctionnelle globale

Cette classe applique la logique de la **règle métier RG-02** :

> Si tous les `Order` d’un `Account` sont supprimés, alors la case `Active__c` du compte doit être décochée automatiquement.

⚠️ Le champ `Active__c` doit être modifiable pour que l’opération se fasse (vérification FLS).

---

## 3. 🔍 Détail de la méthode principale

### 🔹 `handlePostDelete(List<Order> deletedOrders)`

```apex
public static void handlePostDelete(List<Order> deletedOrders)
```

| Élément       | Détail                                            |
| ------------- | ------------------------------------------------- |
| **Paramètre** | Liste des `Order` supprimés (`Trigger.old`)       |
| **Type**      | Méthode `static`                                  |
| **Retour**    | `void` (effets via DML)                           |
| **Sécurité**  | Respecte `isUpdateable()` + `stripInaccessible()` |
| **Cas vide**  | Early return si `deletedOrders` est vide ou null  |

#### 🔁 Étapes internes :

1. **Collecte des `AccountId` concernés**
2. **Recherche des `AccountId` qui ont encore au moins un `Order`**
3. **Filtrage des comptes qui n'ont **plus** aucun `Order`**
4. **Préparation des enregistrements `Account(Active__c = false)`**
5. **Vérification FLS sur le champ `Active__c`**
6. **Sanitisation via `stripInaccessible(UPDATABLE)`**
7. **Update sécurisé via `Database.update(..., false)`**

---

## 4. 🧪 Couverture de test

| Élément              | Détail                     |
| -------------------- | -------------------------- |
| **Classe de test**   | `OrderDeletionHandlerTest` |
| **Coverage**         | ✅ 95 %                     |
| **Scénarios testés** |                            |

* ✅ Tous les `Order` supprimés → `Active__c = false`
* ✅ Un seul `Order` supprimé → `Active__c` reste coché
* ✅ Commandes invisibles pour l'utilisateur → elles sont quand même comptées
* ✅ `deletedOrders` vide → early return couvert
* ✅ FLS non suffisant → mise à jour ignorée, loguée

---

## 5. ✅ Bonnes pratiques appliquées

| Bonne pratique           | Appliquée ? | Détail                                                        |
| ------------------------ | ----------- | ------------------------------------------------------------- |
| Requêtes hors de boucle  | ✅           | Agrégation via `GROUP BY`                                     |
| Respect du FLS/CRUD      | ✅           | `isUpdateable()` + `stripInaccessible()`                      |
| Reprise sur erreur       | ✅           | `Database.update(..., false)` évite les exceptions bloquantes |
| Logging en cas de FLS KO | ✅           | Log explicite via `System.debug()`                            |
| Aucun DML dans boucle    | ✅           | Mise à jour en une seule opération                            |
| Bulk-safe                | ✅           | Fonctionne sur des listes de `Order`                          |
| Trigger logic isolée     | ✅           | La logique est bien séparée du trigger (`OrderTrigger`)       |
| Aucun champ en dur       | ✅           | `Active__c` référencé dynamiquement                           |
| Évolutivité              | ✅           | Facilement adaptable à d'autres champs à gérer                |
| Tests unitaires solides  | ✅           | Tous les chemins fonctionnels sont testés                     |

---

## 6. 🧭 Schéma fonctionnel simplifié

```
OrderTrigger (after delete)
    └──> OrderDeletionHandler.handlePostDelete(Trigger.old)
            ├──> Récupère les Account liés aux Orders supprimés
            ├──> Vérifie quels Accounts n'ont plus de Orders
            ├──> Prépare mise à jour Active__c = false
            ├──> Vérifie FLS
            └──> Update sécurisé des Accounts
```

---
