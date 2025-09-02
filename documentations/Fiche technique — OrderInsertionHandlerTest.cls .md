# 📘 Fiche test — `OrderInsertionHandlerTest.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                           | Détail                                                        |
| --------------------------------- | ------------------------------------------------------------- |
| **Nom de la classe de test**      | `OrderInsertionHandlerTest`                                   |
| **Classe testée**                 | `OrderInsertionHandler.cls`                                   |
| **Règle métier ciblée**           | RG-02 — Cocher `Account.Active__c` à l’insertion d’un `Order` |
| **Type**                          | Classe `@isTest`                                              |
| **Utilise des données de test ?** | ✅ Oui (`TestDataFactory`)                                     |
| **FLS simulé ?**                  | ✅ Oui (`isUpdateable()` + `stripInaccessible()`)              |
| **Code Coverage**                 | ✅ 91 %                                                        |

---

## 2. 🧪 Scénarios de test couverts

| Méthode de test                                | Cas testé                               | Résultat attendu                      |
| ---------------------------------------------- | --------------------------------------- | ------------------------------------- |
| `test_AccountActivatedOnOrderInsert`           | ✅ Insertion d’un Order lié à un Account | ✅ `Active__c = true`                  |
| `test_SkipUpdateWhenAccountFieldNotUpdateable` | ❌ FLS refusé sur `Active__c`            | ✅ Aucun update effectué, pas d’erreur |
| `test_EarlyReturnOnEmptyList`                  | ✅ `handlePostInsert(null)` ou `[]`      | ✅ Aucun effet, pas d'erreur           |

---

## 3. ✅ Bonnes pratiques de test appliquées

| Pratique                                          | Appliquée ? | Détail                                         |
| ------------------------------------------------- | ----------- | ---------------------------------------------- |
| Requêtes post-DML pour validation                 | ✅           | Vérifie `Active__c` après insertion            |
| Construction via `TestDataFactory`                | ✅           | Génération d’`Account`, `Contract`, `Order`    |
| Appel explicite de `handlePostInsert()`           | ✅           | Permet de tester la méthode isolément          |
| FLS simulé via configuration                      | ✅           | Test indirect de `stripInaccessible()`         |
| Test du guard clause (early return)               | ✅           | Liste vide ou `null` ne provoque aucune erreur |
| Tests encapsulés dans `Test.startTest/stopTest()` | ✅           | Bonnes pratiques de gouvernance                |
| Assertions explicites                             | ✅           | `System.assertEquals(...)` cohérents           |

---

## 4. 🧭 Schéma fonctionnel testé

```
Insertion d’un Order
   ↓
OrderTrigger (after insert)
   ↓
OrderInsertionHandler.handlePostInsert()
   ├──> Récupère AccountId
   ├──> Vérifie FLS
   ├──> Met Active__c = true
   └──> Update sécurisé
```

---

