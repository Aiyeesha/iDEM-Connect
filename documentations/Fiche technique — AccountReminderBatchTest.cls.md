# 📘 Fiche test — `AccountReminderBatchTest.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                           | Détail                                       |
| --------------------------------- | -------------------------------------------- |
| **Nom de la classe de test**      | `AccountReminderBatchTest`                   |
| **Classe testée**                 | `AccountReminderBatch.cls`                   |
| **Règle métier ciblée**           | RG-03 — Création automatique de tâche “Call” |
| **Type**                          | Classe `@isTest` privée                      |
| **Utilise des données de test ?** | ✅ Oui (`TestDataFactory`)                    |
| **FLS simulé ?**                  | ✅ Partiellement (via stripInaccessible)      |
| **Planification testée ?**        | ✅ Oui (simulateur `Scheduler`)               |
| **Couverture estimée**            | ✅ Très élevée (86% pour la classe cible)     |

---

## 2. 🧪 Scénarios de test couverts

| Méthode de test                                 | Cas testé                           | Résultat attendu            |
| ----------------------------------------------- | ----------------------------------- | --------------------------- |
| `test_CreatesReminder_WhenNoOrderAndNoCall`     | ✅ Compte sans Order ni tâche        | ✅ Tâche créée               |
| `test_Skips_WhenManualOpenCallExists`           | ✅ Tâche manuelle existante          | ⛔ Aucun doublon             |
| `test_Skips_WhenAutoClosedOldCallExists`        | ✅ Ancienne tâche auto fermée        | ⛔ Aucun doublon             |
| `test_Skips_WhenAccountHasOrder`                | ✅ Account avec un Order             | ⛔ Tâche non créée           |
| `test_TaskHasOwner_Fallback`                    | ✅ Owner inactif ou null             | ✅ Owner = user courant      |
| `test_ActivityAndReminderDates_AreJPlus5`       | ✅ Date de rappel J+5                | ✅ OK                        |
| `test_Bulk_250Accounts`                         | ✅ Volume important (250)            | ✅ Une tâche par compte      |
| `test_SchedulerLikeExecution`                   | ✅ Exécution simulée planifiée       | ✅ Fonctionne                |
| `test_Dedupe_UsingAutoFlag_True_BlocksCreation` | ✅ Flag activé, tâche auto existante | ⛔ Bloqué                    |
| `test_StripInaccessible_Creatable`              | ✅ FLS simulé (champ non créable)    | ✅ Tâche insérée sans erreur |

---

## 3. ✅ Bonnes pratiques de test appliquées

| Pratique                                   | Appliquée ? | Détail                                   |
| ------------------------------------------ | ----------- | ---------------------------------------- |
| Méthodes unitaires courtes                 | ✅           | Une méthode = un scénario                |
| Nommage explicite                          | ✅           | Méthodes nommées selon comportement      |
| Utilisation de `Test.startTest/stopTest()` | ✅           | Présent pour chaque exécution            |
| `System.assert*` cohérents                 | ✅           | Vérifie les comportements et les données |
| Requête après traitement                   | ✅           | Pour vérification précise                |
| Test de fallback                           | ✅           | Cas Owner invalide simulé                |
| Test bulkifié                              | ✅           | 250 enregistrements testés               |
| Test du flag dynamique                     | ✅           | Via `AppConfig.DEDUPE_USING_AUTO_FLAG`   |
| Isolation du comportement                  | ✅           | Chaque test est indépendant              |
| Réinitialisation du flag                   | ✅           | Avec `try/finally`                       |
| Test partiel / FLS                         | ✅           | Vérifie stripInaccessible                |

---

## 4. 🧭 Schéma testé

```
Account sans Order + sans tâche "Call"
    └──> Lancement du batch
         ├──> Tâche "Call" créée (Auto_Created__c = true)
         ├──> Si tâche déjà existante → rien
         └──> Si Order présent → ignoré
```

---
