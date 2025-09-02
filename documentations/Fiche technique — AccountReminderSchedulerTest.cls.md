# 📘 Fiche test — `AccountReminderSchedulerTest.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                           | Détail                                             |
| --------------------------------- | -------------------------------------------------- |
| **Nom de la classe de test**      | `AccountReminderSchedulerTest`                     |
| **Classe testée**                 | `AccountReminderScheduler.cls`                     |
| **Règle métier ciblée**           | RG-03 — Planification automatique du batch mensuel |
| **Type**                          | Classe `@isTest`                                   |
| **Utilise des données de test ?** | ✅ Oui (`createAccounts`)                           |
| **Utilise le scheduler Apex ?**   | ✅ Oui                                              |
| **Code Coverage**                 | ✅ 100 %                                            |

---

## 2. 🧪 Scénarios de test couverts

| Méthode de test                   | Cas testé                                         | Résultat attendu                               |
| --------------------------------- | ------------------------------------------------- | ---------------------------------------------- |
| `test_Scheduler_TriggersBatch`    | ✅ Planification via `System.schedule(...)`        | ✅ Retourne un `JobId` valide                   |
| `test_Scheduler_HelperAndExecute` | ✅ Vérifie le `CRON` + appel direct de `execute()` | ✅ `CRON` correct + batch s’exécute sans erreur |

---

## 3. ✅ Bonnes pratiques de test appliquées

| Pratique                                              | Appliquée ? | Détail                                           |
| ----------------------------------------------------- | ----------- | ------------------------------------------------ |
| Planification via `System.schedule()`                 | ✅           | Planification testée directement                 |
| Vérification du retour `JobId`                        | ✅           | Permet de confirmer la prise en compte du `CRON` |
| Test du helper `CRON_9AM_FIRST_MON()`                 | ✅           | Assure la bonne valeur de l’expression           |
| Appel direct de `execute()`                           | ✅           | Simule une exécution réelle du scheduler         |
| Exécution encapsulée dans `Test.startTest/stopTest()` | ✅           | Pour activer le batch dans le test               |
| Aucune dépendance inutile                             | ✅           | Classe autonome, test rapide                     |
| Utilisation de données factices                       | ✅           | Compte créé uniquement pour test                 |

---

## 4. 🔍 Expression CRON validée

| Méthode testée                                  | Résultat attendu    |
| ----------------------------------------------- | ------------------- |
| `AccountReminderScheduler.CRON_9AM_FIRST_MON()` | `'0 0 9 ? * MON#1'` |

> 📅 Cela correspond bien au **1er lundi du mois à 9h du matin**.

---

## 5. 🧭 Schéma fonctionnel testé

```
System.schedule(...) → AccountReminderScheduler.execute()
    └──> Database.executeBatch(new AccountReminderBatch())
        └──> Création des tâches de rappel (RG-03)
```

---
