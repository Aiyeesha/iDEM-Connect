# 📘 Fiche technique — `AccountReminderBatch.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément | Détail |
| --- | --- |
| **Nom de la classe** | `AccountReminderBatch` |
| **Type** | Classe Apex (`Database.Batchable<SObject>`) |
| **Règle métier concernée** | RG-03 — Créer une tâche de rappel “Call” sur les comptes sans `Order` et sans tâche existante |
| **Objet Salesforce ciblé** | `Account`, indirectement `Order`, `Task` |
| **Point d’entrée** | `AccountReminderScheduler` (`Schedulable`) |
| **Visibilité** | `global with sharing` |
| **Dépendances directes** | `AppConfig`, `Task`, `Order`, `User` |
| **Appelée dans les tests** | `AccountReminderBatchTest`, `AccountReminderSchedulerTest` |
| **Code Coverage** | ✅ 86 % |
| **DML interne** | ✅ Insertion de `Task` |
| **Modèle de sécurité** | ✅ `isCreateable()`, `stripInaccessible()`, tests FLS/CRUD |
| **Comportement en bulk** | ✅ Oui (traitement par scope) |

---

## 2. 🧠 Description fonctionnelle globale

Cette classe applique la **règle métier RG-03** :

> Chaque 1er lundi du mois, envoyer une tâche de rappel “Call” au propriétaire des comptes sans Order et sans tâche “Call” déjà existante.
> 

### 🎯 Objectif :

- Réactiver les comptes inactifs ou oubliés par les commerciaux.
- Relancer les clients potentiels via une tâche de rappel automatique.

### 📅 Tâche générée automatiquement :

```json
{
  "Subject": "Call",
  "Status": "Nouvelle",
  "Priority": "Normal",
  "IsReminderSet": true,
  "ReminderDateTime": "Aujourd'hui + 5 jours",
  "ActivityDate": "Aujourd'hui + 5 jours",
  "Auto_Created__c": true
}

```

---

## 3. 🔍 Détail des méthodes

### 🔹 `start(Database.BatchableContext bc)`

```
global Database.QueryLocator start(Database.BatchableContext bc)

```

| Élément | Détail |
| --- | --- |
| **But** | Récupère les `Account` sans `Order` |
| **Query** | SOQL avec `WITH SECURITY_ENFORCED` |
| **Champs** | `Id`, `OwnerId` |
| **Sécurité** | Compatible FLS via `SECURITY_ENFORCED` |
| **Fallback** | Commenté dans le code (utiliser `isAccessible()` en cas d’échec de compilation) |

---

### 🔹 `execute(Database.BatchableContext bc, List<SObject> scope)`

```
global void execute(Database.BatchableContext bc, List<SObject> scope)

```

| Élément | Détail |
| --- | --- |
| **Scope** | Liste d’`Account` (castée) |
| **Sécurité** | Toutes les vérifications FLS/CRUD sont faites avant chaque requête ou DML |
| **Fallback Owner** | Si `Owner` est inactif → user courant (`UserInfo.getUserId()`) |

### 🛠 Étapes internes :

1. Collecte des `Account.Id` dans le scope.
2. Vérifie si une tâche `"Call"` existe déjà :
    - Mode 1 (par défaut) : toute tâche `"Call"`.
    - Mode 2 (`AppConfig.DEDUPE_USING_AUTO_FLAG = true`) : uniquement celles marquées `Auto_Created__c = true`.
3. Construction des `Task` :
    - Dates calculées à J+5.
    - `Auto_Created__c = true`.
    - `Type` ajouté si configuré.
4. Sécurisation via :
    - `Task.isCreateable()`
    - `Security.stripInaccessible(CREATABLE, ...)`
5. Insertion en `allOrNone = false` (partially successful inserts gérés).
6. Logs en cas d’erreurs.

---

### 🔹 `finish(Database.BatchableContext bc)`

```
global void finish(Database.BatchableContext bc)

```

| Élément | Détail |
| --- | --- |
| **Rôle** | Hook de fin. Actuellement vide, mais extensible pour logs, notifications, ou déclenchement en chaîne |

---

## 4. 🧪 Cas de test et couverture

| Élément | Détail |
| --- | --- |
| **Classe de test** | `AccountReminderBatchTest` |
| **Couverture** | ✅ 86 % |
| **Données** | Générées via `TestDataFactory` |
| **Scénarios testés** |  |
- ✅ Création de tâche si pas de tâche existante
- ⛔ Skip si tâche `"Call"` manuelle déjà présente
- ⛔ Skip si tâche auto déjà présente (`Auto_Created__c`)
- ⛔ Skip si compte a un `Order`
- ✅ Tâche a bien le fallback Owner
- ✅ J+5 sur `ActivityDate` et `ReminderDateTime`
- ✅ Bulk de 250 comptes en une seule passe
- ✅ FLS partiel → `stripInaccessible` agit sans erreur
- ✅ `AppConfig.DEDUPE_USING_AUTO_FLAG` modifié dans test avec `@TestVisible`

---

## 5. 🔐 Sécurité & robustesse

| Vérification | Appliquée ? | Détail |
| --- | --- | --- |
| **CRUD `Task`** | ✅ | `isCreateable()` |
| **FLS `Task`** | ✅ | `stripInaccessible(CREATABLE)` |
| **FLS lecture Task** | ✅ | `isAccessible()` sur `Subject`, `WhatId`, `Auto_Created__c` |
| **Sécurité lecture User** | ✅ | Lecture de `User.IsActive` uniquement |
| **Fallback si FLS KO** | ✅ | Return silencieux + `System.debug()` |
| **Insert partiel** | ✅ | `Database.insert(..., false)` |
| **Logs d’erreur précis** | ✅ | `System.debug` avec Account lié, message d’erreur exact |
| **Doublon évité** | ✅ | Via détection préalable de tâches `"Call"` |
| **Requêtes bulk-safe** | ✅ | Pas de requête en boucle, agrégées via `IN` |
| **Mutabilité contrôlée** | ✅ | Flag `DEDUPE_USING_AUTO_FLAG` modifiable avec `@TestVisible` et restauré dans `finally` |

---

## 6. 🧭 Diagramme fonctionnel simplifié

```
AccountReminderScheduler (CRON mensuel)
    └──> AccountReminderBatch.start()
             └──> Sélection des comptes sans Order
                    └──> execute() :
                          ├── Vérifie les tâches existantes
                          ├── Crée Task si besoin
                          └── insert sécurisé

```

---

## 7. ✅ Bonnes pratiques appliquées

| Bonne pratique | Appliquée ? | Détail |
| --- | --- | --- |
| Separation of concerns | ✅ | Scheduler ↔ Batch ↔ Config séparés |
| Requêtes SOQL hors des boucles | ✅ | Tout est regroupé et bulkifié |
| Utilisation de constantes centralisées | ✅ | Via `AppConfig` |
| Respect strict du FLS/CRUD | ✅ | Sur tous les objets et champs |
| Fallback propriétaire Account | ✅ | Si `Owner` inactif → `UserInfo.getUserId()` |
| Reprise sur erreur d’insert | ✅ | `allOrNone = false` + logs |
| Insertion conditionnelle | ✅ | Aucune Task si déjà existante |
| Code maintenable et lisible | ✅ | Structure claire, logique découpée |

---