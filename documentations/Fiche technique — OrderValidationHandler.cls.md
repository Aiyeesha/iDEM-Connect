# 📘 Fiche technique — `OrderValidationHandler.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                        | Détail                                                           |
| ------------------------------ | ---------------------------------------------------------------- |
| **Nom de la classe**           | `OrderValidationHandler`                                         |
| **Type**                       | Classe Apex (handler `before update`)                            |
| **Règle métier concernée**     | RG-01 — Bloquer l’activation d’un `Order` sans produits          |
| **Objet Salesforce ciblé**     | `Order`, indirectement `OrderItem`                               |
| **Déclenchée par**             | `OrderTrigger` (`before update`)                                 |
| **Visibilité**                 | `public with sharing`                                            |
| **Dépendances directes**       | `Order`, `OrderItem`, `AppConfig.ACTIVATION_STATUSES_LC`         |
| **Appelée dans les tests**     | `OrderValidationHandlerTest`                                     |
| **Code Coverage**              | ✅ 97 %                                                           |
| **DML interne**                | ❌ Aucun (validation uniquement)                                  |
| **Modèle de sécurité**         | ✅ Aucun accès restreint nécessaire (lecture publique uniquement) |
| **Bulk-safe**                  | ✅ Oui                                                            |
| **Ajout d'erreur utilisateur** | ✅ Via `addError()`                                               |

---

## 2. 🧠 Description fonctionnelle globale

La classe applique **RG-01** :

> Un utilisateur **ne peut pas passer un Order de “Draft” à “Activated” ou “Active”** si **aucun produit (`OrderItem`)** n’y est associé.

Ce contrôle est effectué **dans le trigger `before update`** pour empêcher le changement de statut **avant** que l’update ait lieu.

---

## 3. 🔍 Détail de la méthode principale

### 🔹 `handleStatusValidation(List<Order> newOrders, Map<Id, Order> oldOrderMap)`

```apex
public static void handleStatusValidation(List<Order> newOrders, Map<Id, Order> oldOrderMap)
```

| Élément              | Détail                                                                       |
| -------------------- | ---------------------------------------------------------------------------- |
| **Paramètres**       |                                                                              |
| `newOrders`          | Liste d’`Order` (Trigger.new)                                                |
| `oldOrderMap`        | Map d’`Order` (Trigger.oldMap)                                               |
| **Type**             | Méthode `static`                                                             |
| **Retour**           | `void`                                                                       |
| **Effet attendu**    | Si l’`Order` devient actif sans produit → `addError()` sur le champ `Status` |
| **Requête utilisée** | Une seule requête agrégée `COUNT(OrderItem)` avec `GROUP BY OrderId`         |

---

### 🔁 Étapes internes :

1. **Filtrage des `Order` concernés** :

   * Statut change de `"Draft"` → `"Activated"` ou `"Active"`
   * Comparaison insensible à la casse
   * Basé sur `AppConfig.ACTIVATION_STATUSES_LC`

2. **Récupération du nombre d’`OrderItem` par `Order` candidat** :

   * Via requête agrégée sur `OrderItem`

3. **Blocage des `Order` sans produit** :

   * `addError()` directement sur le champ `Status`
   * Message clair pour l’utilisateur

---

## 4. 🧪 Couverture de test

| Élément              | Détail                       |
| -------------------- | ---------------------------- |
| **Classe de test**   | `OrderValidationHandlerTest` |
| **Coverage**         | ✅ 97 %                       |
| **Scénarios testés** |                              |

* ✅ Order sans produit → activation bloquée
* ✅ Order avec produit → activation autorisée
* ✅ Cas mixte (1 Order passe, 1 autre bloqué)
* ✅ Message d’erreur correct affiché
* ✅ `Order` ne change pas de statut → ignoré
* ✅ Autres transitions (non Draft → Activated) → ignorées
* ✅ `OrderItem` détecté par agrégation

---

## 5. ✅ Bonnes pratiques appliquées

| Bonne pratique                                  | Appliquée ? | Détail                                       |
| ----------------------------------------------- | ----------- | -------------------------------------------- |
| Traitement bulk-safe                            | ✅           | Regroupe tous les contrôles dans une requête |
| Lecture seule                                   | ✅           | Pas de DML                                   |
| Aucune boucle avec SOQL                         | ✅           | Une seule requête globale                    |
| Message utilisateur clair                       | ✅           | `addError()` explicite et fonctionnel        |
| Vérification des transitions uniquement ciblées | ✅           | Limité à Draft → Active/Activated            |
| Utilisation de constantes                       | ✅           | Statuts activants depuis `AppConfig`         |
| Comparaisons sécurisées                         | ✅           | `equalsIgnoreCase` + `String.valueOf()`      |
| Aucun effet collatéral                          | ✅           | Purement défensif, empêche une erreur métier |

---

## 6. 🧭 Schéma fonctionnel simplifié

```
OrderTrigger (before update)
    └──> OrderValidationHandler.handleStatusValidation(Trigger.new, Trigger.oldMap)
            ├──> Filtre les transitions Draft → Active/Activated
            ├──> Compte les OrderItem via requête agrégée
            └──> addError() si aucun produit trouvé
```

---

## 7. 📝 Exemple de message bloquant

Si un Order est activé sans produit associé :

```text
Activation refusée : aucun produit (OrderItem) associé à cette commande.
```

---
