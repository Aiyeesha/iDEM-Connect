# 📘 Fiche technique — `AccountReminderScheduler.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                    | Détail                                                                        |
| -------------------------- | ----------------------------------------------------------------------------- |
| **Nom de la classe**       | `AccountReminderScheduler`                                                    |
| **Type**                   | Classe Apex `Schedulable`                                                     |
| **Règle métier concernée** | RG-03 — Déclenche automatiquement le batch de rappel chaque 1er lundi du mois |
| **Objet Salesforce ciblé** | Aucun en direct (appel du batch sur `Account`)                                |
| **Point d’entrée**         | Planification via `System.schedule(...)`                                      |
| **Visibilité**             | `global`                                                                      |
| **Dépendances directes**   | `AccountReminderBatch`                                                        |
| **Appelée dans les tests** | `AccountReminderSchedulerTest`                                                |
| **Code Coverage**          | ✅ 100 %                                                                       |
| **DML interne**            | ❌ Aucun                                                                       |
| **Modèle de sécurité**     | ✅ N/A (pas de requête ni DML)                                                 |
| **Comportement en bulk**   | ❌ Non concerné (exécuté une fois selon CRON)                                  |

---

## 2. 🧠 Description fonctionnelle globale

Cette classe est un **scheduler Apex** qui déclenche automatiquement la classe batch `AccountReminderBatch`.

Elle applique la règle RG-03 :

> Le traitement des rappels doit se lancer automatiquement **le premier lundi de chaque mois à 9h du matin**.

Ce comportement est entièrement autonome une fois planifié dans l’org via un `System.schedule(...)`.

---

## 3. 🔍 Détail des méthodes

### 🔹 `execute(SchedulableContext sc)`

```apex
global void execute(SchedulableContext sc)
```

| Élément       | Détail                                                 |
| ------------- | ------------------------------------------------------ |
| **But**       | Déclenche l'exécution du batch `AccountReminderBatch`  |
| **Paramètre** | `SchedulableContext sc` — obligatoire, non utilisé ici |
| **Logique**   | Lance le batch avec un `batchSize = 200`               |
| **Sécurité**  | Pas de DML, aucune vérification nécessaire             |

---

### 🔹 `CRON_9AM_FIRST_MON()`

```apex
public static String CRON_9AM_FIRST_MON()
```

| Élément     | Détail                                                                    |
| ----------- | ------------------------------------------------------------------------- |
| **Retour**  | `'0 0 9 ? * MON#1'`                                                       |
| **But**     | Fournit l'expression CRON correspondant à “le premier lundi du mois à 9h” |
| **Utilité** | Facilite la lisibilité et la planification dans `System.schedule(...)`    |

---

## 4. 🧪 Cas de test et couverture

| Élément              | Détail                         |
| -------------------- | ------------------------------ |
| **Classe de test**   | `AccountReminderSchedulerTest` |
| **Couverture**       | ✅ 100 %                        |
| **Scénarios testés** |                                |

* ✅ `System.schedule(...)` retourne un `JobId` valide
* ✅ Appel direct de `execute(...)` → déclenche le batch sans erreur
* ✅ La méthode `CRON_9AM_FIRST_MON()` retourne la bonne expression

---

## 5. 🧭 Diagramme fonctionnel simplifié

```
⏰ Planification CRON :
   "0 0 9 ? * MON#1"

         │
         ▼
System.schedule(...) → AccountReminderScheduler.execute()
         │
         ▼
  Database.executeBatch(new AccountReminderBatch(), 200)
         │
         ▼
  Exécution des rappels par batch (RG-03)
```

---

## 6. ✅ Bonnes pratiques appliquées

| Bonne pratique                                   | Appliquée ? | Détail                                      |
| ------------------------------------------------ | ----------- | ------------------------------------------- |
| Classe dédiée pour la planification              | ✅           | Ne mélange pas logique métier et scheduling |
| Expression CRON isolée dans une méthode statique | ✅           | Améliore la lisibilité et réutilisabilité   |
| Nom clair et auto-documenté                      | ✅           | `AccountReminderScheduler` est explicite    |
| Pas de logique métier dans le scheduler          | ✅           | La logique est bien dans la classe batch    |
| Test du scheduling via `System.schedule`         | ✅           | Teste le fonctionnement réel                |
| Appel direct testé de `execute()`                | ✅           | Bonne couverture                            |
| Pas de DML / SOQL inutiles                       | ✅           | Minimaliste et efficace                     |

---
