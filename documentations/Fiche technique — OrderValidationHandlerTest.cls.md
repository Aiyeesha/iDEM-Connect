# 📘 Fiche test — `OrderValidationHandlerTest.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                           | Détail                                                   |
| --------------------------------- | -------------------------------------------------------- |
| **Nom de la classe de test**      | `OrderValidationHandlerTest`                             |
| **Classe testée**                 | `OrderValidationHandler.cls`                             |
| **Règle métier ciblée**           | RG-01 — Empêcher l’activation d’un `Order` sans produits |
| **Type**                          | Classe `@isTest`                                         |
| **Utilise des données de test ?** | ✅ Oui (`TestDataFactory`)                                |
| **AddError() testé ?**            | ✅ Oui                                                    |
| **Code Coverage**                 | ✅ 97 %                                                   |

---

## 2. 🧪 Scénarios de test couverts

| Méthode de test                           | Cas testé                                                    | Résultat attendu                              |
| ----------------------------------------- | ------------------------------------------------------------ | --------------------------------------------- |
| `test_BlockActivationWithoutProducts`     | ✅ `Order` passe à `"Activated"` sans `OrderItem`             | ❌ Erreur bloquante via `addError()`           |
| `test_AllowActivationWithProducts`        | ✅ `Order` avec au moins un `OrderItem`                       | ✅ Activation autorisée                        |
| `test_MixedOrders_SomeBlockedSomeAllowed` | ✅ Cas mixte dans un même lot                                 | ✅ Seuls les `Order` sans produit sont bloqués |
| `test_IgnoreWhenStatusDoesNotChange`      | ✅ Pas de changement de statut                                | ⏭️ Aucun contrôle déclenché                   |
| `test_IgnoreOtherStatusChanges`           | ✅ Transition non concernée (ex: `"Pending"` → `"Activated"`) | ⏭️ Aucun blocage                              |

---

## 3. ✅ Bonnes pratiques de test appliquées

| Pratique                                       | Appliquée ? | Détail                                                        |
| ---------------------------------------------- | ----------- | ------------------------------------------------------------- |
| Validation explicite via `addError()`          | ✅           | Assertion sur la présence de l’erreur                         |
| Données réalistes                              | ✅           | `Order`, `OrderItem`, `Contract`, `Account` créés via factory |
| Test de comportement différentiel (old vs new) | ✅           | Simulation d’un `before update`                               |
| Bulk-safe                                      | ✅           | Cas avec plusieurs `Order` dans un même test                  |
| Test positif + négatif                         | ✅           | Les deux sont couverts                                        |
| Couverture de tous les chemins logiques        | ✅           | Transitions ciblées vs ignorées                               |
| Aucun SOQL dans boucle                         | ✅           | Validé indirectement par la logique de la classe cible        |
| Champs manipulés en minuscules                 | ✅           | Cas de statut en différentes casses simulé                    |
| Trigger simulé proprement                      | ✅           | `Trigger.new`, `Trigger.oldMap` passés explicitement          |

---

## 4. 🧭 Schéma fonctionnel testé

```
OrderTrigger (before update)
   ↓
OrderValidationHandler.handleStatusValidation()
   ├──> Compare statut actuel vs précédent
   ├──> Vérifie présence de OrderItems
   └──> Appelle addError() si aucun produit
```

---
