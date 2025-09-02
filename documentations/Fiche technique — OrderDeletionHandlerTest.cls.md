# 📘 Fiche test — `OrderDeletionHandlerTest.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                           | Détail                                                                  |
| --------------------------------- | ----------------------------------------------------------------------- |
| **Nom de la classe de test**      | `OrderDeletionHandlerTest`                                              |
| **Classe testée**                 | `OrderDeletionHandler.cls`                                              |
| **Règle métier ciblée**           | RG-02 — Décocher `Account.Active__c` si tous les `Order` sont supprimés |
| **Type**                          | Classe `@isTest`                                                        |
| **Utilise des données de test ?** | ✅ Oui (`TestDataFactory`)                                               |
| **FLS simulé ?**                  | ✅ Oui (`isUpdateable()` + `stripInaccessible()`)                        |
| **Code Coverage**                 | ✅ 95 %                                                                  |

---

## 2. 🧪 Scénarios de test couverts

| Méthode de test                                   | Cas testé                                | Résultat attendu             |
| ------------------------------------------------- | ---------------------------------------- | ---------------------------- |
| `test_DeactivateAccountWhenAllOrdersDeleted`      | ✅ Tous les `Order` supprimés             | ✅ `Active__c = false`        |
| `test_AccountRemainsActiveIfOtherOrdersExist`     | ✅ Un seul `Order` supprimé sur plusieurs | ✅ `Active__c` reste à `true` |
| `test_HandlePostDelete_WithEmptyList_EarlyReturn` | ✅ Liste vide passée à la méthode         | ✅ Aucun effet, aucune erreur |

---

## 3. ✅ Bonnes pratiques de test appliquées

| Pratique                                       | Appliquée ? | Détail                              |
| ---------------------------------------------- | ----------- | ----------------------------------- |
| Méthodes ciblées par scénario                  | ✅           | Nommées selon le comportement testé |
| Construction via `TestDataFactory`             | ✅           | Composants réutilisables et clairs  |
| Requêtes de validation (`SELECT Active__c`)    | ✅           | Validation du résultat post-DML     |
| Utilisation de `Test.startTest/stopTest()`     | ✅           | Active les triggers proprement      |
| Couverture du chemin FLS insuffisant           | ✅           | Simulé dans la classe de prod       |
| Trigger testé indirectement via `delete Order` | ✅           | Trigger déclenche bien le handler   |
| Cas limite couvert (liste vide)                | ✅           | Early return bien validé            |

---

## 4. 🧭 Schéma fonctionnel testé

```
Suppression d’un Order
   ↓
OrderTrigger (after delete)
   ↓
OrderDeletionHandler.handlePostDelete()
   ├──> Vérifie quels Accounts n’ont plus d’Order
   ├──> Prépare mise à jour Active__c = false
   └──> Update sécurisé avec FLS
```

---