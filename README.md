# iDEM Connect — Backend Apex (RG-01 / RG-02 / RG-03)

> **Projet de formation** OpenClassrooms (titre RNCP niveau 6), réalisé sur un scénario d'entreprise fictif. Ce n'est pas une mission client.

> Backend **Salesforce Apex** pour iDEM Connect (FAI international) afin de **sécuriser l’activation des Orders**, **synchroniser l’état des Accounts** et **automatiser les relances commerciales** (Tasks “Call” J+5).

## TL;DR

* **RG-01** : Bloquer l’activation d’un **Order** sans **OrderItem**.
* **RG-02** : Mettre **`Account.Active__c = true`** à l’**insertion** d’un Order ; **`false`** à la **suppression du dernier** Order.
* **RG-03** : Chaque **1er lundi 09:00** → créer une **Task “Call” J+5** pour chaque **Account sans Order** et **sans “Call”** existante.

---

## Sommaire

1. [Contexte & objectifs](#contexte--objectifs)
2. [Fonctionnalités](#fonctionnalités)
3. [Architecture technique](#architecture-technique)
4. [Arborescence SFDX](#arborescence-sfdx)
5. [Pré-requis & configuration org](#pré-requis--configuration-org)
6. [Installation & déploiement (SFDX)](#installation--déploiement-sfdx)
7. [Planification du scheduler](#planification-du-scheduler)
8. [Sécurité (CRUD/FLS/Sharing)](#sécurité-crudflssharing)
9. [Tests & couverture](#tests--couverture)
10. [Utilisation / Vérifications rapides](#utilisation--vérifications-rapides)
11. [Limitations connues & pistes](#limitations-connues--pistes)

---

## Contexte & objectifs

* **Contexte** : iDEM Connect souhaite fiabiliser la **qualité de données** lors de l’activation des commandes et **outiller la relance commerciale** automatique.
* **Objectif** : implémenter trois **règles métiers** (RG-01/02/03) avec une **architecture Apex propre** (trigger léger, handlers dédiés, batch + scheduler), **sécurisée** (CRUD/FLS) et **testée**.

---

## Fonctionnalités

### RG-01 — Guard d’activation (Order sans produits)

* **Règle** : un `Order` **ne peut pas** passer **Draft → Activated/Active** **sans `OrderItem`**.
* **Implémentation** : `before update` → `OrderValidationHandler.handleStatusValidation()` ; **`addError(Status)`** si `COUNT(OrderItem)=0`.

### RG-02 — Drapeau d’activité sur Account

* **Insertion d’Order** : `Account.Active__c = true`.
* **Suppression d’Order** : si **aucun** `Order` ne reste pour le compte, `Account.Active__c = false`.
* **Implémentation** : `after insert` → `OrderInsertionHandler`; `after delete` → `OrderDeletionHandler` (agrégat `COUNT(Order)` groupé par `AccountId`).

### RG-03 — Relance mensuelle (Task “Call” J+5)

* **Planification** : **1er lundi** du mois, **09:00** (`0 0 9 ? * MON#1`).
* **Cible** : chaque `Account` **sans `Order`** et **sans `Task` “Call”** existante.
* **Création** : `Task` marquée `Auto_Created__c = true`, `ActivityDate = today()+5`, `ReminderDateTime = now()+5j`, `Status = 'Nouvelle'`, `Priority = 'Normal'`.
* **Implémentation** : `AccountReminderBatch` (+ `AccountReminderScheduler`).
* **Dédoublonnage** : par défaut **toute** “Call” bloque ; **option stricte** via `AppConfig.DEDUPE_USING_AUTO_FLAG` → ne considère **que** les tasks auto.

---

## Architecture technique

* **Trigger** (léger, 1/objet) : `OrderTrigger`
  → délègue à 3 **handlers** :

  * `OrderValidationHandler` (RG-01)
  * `OrderInsertionHandler` (RG-02)
  * `OrderDeletionHandler` (RG-02)
* **Batch** (RG-03) : `AccountReminderBatch` (with sharing, FLS, agrégats, insert `allOrNone=false`)
* **Scheduler** : `AccountReminderScheduler` (CRON `0 0 9 ? * MON#1`)
* **Config centralisée** : `AppConfig` (constantes métiers : sujet “Call”, status/priority, J+5, flags…)
* **Tests** : classes dédiées + `TestDataFactory` pour une **usine à données**.

---

## Arborescence SFDX

```
force-app/
└─ main/
   └─ default/
      ├─ classes/
      │  ├─ AppConfig.cls (+ .meta.xml)
      │  ├─ OrderValidationHandler.cls (+ .meta.xml)
      │  ├─ OrderInsertionHandler.cls (+ .meta.xml)
      │  ├─ OrderDeletionHandler.cls (+ .meta.xml)
      │  ├─ AccountReminderBatch.cls (+ .meta.xml)
      │  ├─ AccountReminderScheduler.cls (+ .meta.xml)
      │  └─ TestDataFactory.cls (@isTest) (+ .meta.xml)
      ├─ test/
      │  ├─ OrderValidationHandlerTest.cls (+ .meta.xml)
      │  ├─ OrderInsertionHandlerTest.cls (+ .meta.xml)
      │  ├─ OrderDeletionHandlerTest.cls (+ .meta.xml)
      │  ├─ AccountReminderBatchTest.cls (+ .meta.xml)
      │  └─ AccountReminderSchedulerTest.cls (+ .meta.xml)
      ├─ triggers/
      │  └─ OrderTrigger.trigger (+ .meta.xml)
      └─ objects/
         ├─ Account/fields/Active__c.field-meta.xml
         └─ Task/fields/Auto_Created__c.field-meta.xml
         
```

---

## Pré-requis & configuration org

* **Activer** : *Orders* et *Reduction Orders* (Setup → Order Settings).
* **Contract** : déjà activé (par défaut).
* **Champs custom** :

  * `Account.Active__c` (Checkbox)
  * `Task.Auto_Created__c` (Checkbox)
* **Picklists** :

  * `Task.Subject = 'Call'` (API), `Task.Status = 'Nouvelle'`, `Task.Priority = 'Normal'`
* **(Optionnel) Validation Rule** : `Order` nécessite un `ContractId`.
* **Pas** de Permission Sets / Custom Metadata (choix projet) → **`AppConfig`**.

---

## Installation & déploiement (SFDX)

> **Windows 11** — nécessite **Salesforce CLI (sfdx)** et un accès à l’org.

```bash
# 1) Auth vers l’org (ouvre le navigateur)
sfdx auth:web:login -a IDEM_DEV

# 2) Définir l’org par défaut
sfdx force:config:set defaultusername=IDEM_DEV

# 3) (Optionnel) Vérifier la source locale
sfdx force:source:status

# 4) Déployer (tout le package force-app)
sfdx force:source:deploy -p force-app/main/default -u IDEM_DEV

# 5) Lancer les tests locaux pour vérification
sfdx force:apex:test:run -l RunLocalTests -r human -c -w 20
sfdx force:apex:test:report -i <TEST_RUN_ID> -r human
```

> **Validation étape majeure** : si les tests passent (100%) et la couverture est > 85% org-wide, on peut planifier le scheduler.

---

## Planification du scheduler

**UI** (recommandé) :
Setup → **Apex Classes** → **Schedule Apex**

* Job Name : `AccountReminderScheduler`
* Weekly : **Monday**
* Time : **09:00** (l’UI calcule le prochain 1er lundi, CRON interne : `0 0 9 ? * MON#1`)

**Apex (Execute Anonymous)** :

```apex
System.schedule('AccountReminderScheduler', '0 0 9 ? * MON#1', new AccountReminderScheduler());
```

---

## Sécurité (CRUD/FLS/Sharing)

* **with sharing** sur les classes métier. Exception : le comptage des commandes restantes (RG-02) est en **without sharing**, car la règle porte sur toutes les commandes du compte, même celles que l'utilisateur ne voit pas.
* **Lecture sécurisée** : `WITH SECURITY_ENFORCED` sur la requête du batch ; **vérifs explicites** (`Task.isAccessible`, accès champs) sur la dé-duplication, car cette clause ne contrôle pas les champs utilisés seulement dans le `WHERE`.
* **Écriture sécurisée** : `isCreateable`/`isUpdateable` + `Security.stripInaccessible(CREATABLE/UPDATABLE)`.
* **Gouvernance** : **aucun SOQL/DML en boucle**, agrégats, `Database.insert(..., false)` (résilience), batch en **QueryLocator**.

---

## Tests & couverture

* **Dernier rapport enregistré** (septembre 2025, dossier `report/`) : 23 tests, tous réussis, couverture org-wide de **90 %**.
* Un 24e test, ajouté depuis (visibilité des commandes, RG-02), n'est pas compris dans ce rapport.
* **Couverture par classe (extrait)** :

  * `OrderTrigger` **100%**
  * `AppConfig` **100%**
  * `AccountReminderScheduler` **100%**
  * `OrderValidationHandler` **\~97%**
  * `OrderDeletionHandler` **\~95%**
  * `OrderInsertionHandler` **\~91%**
  * `AccountReminderBatch` **\~86%**

**Commandes utiles**

```bash
# Lancer les tests
sfdx force:apex:test:run -l RunLocalTests -r junit -c -w 30 -d ./doc/

# Rapport humain + export
sfdx force:apex:test:report -i <TEST_RUN_ID> -r human > ./doc/TestReport.txt

# Couverture JSON
sfdx force:apex:test:report -i <TEST_RUN_ID> -c > ./doc/coverage.json
```

---

## Utilisation / Vérifications rapides

### RG-01 (Activation guard)

1. Créer un **Order** (Status = `Draft`) **sans** `OrderItem`.
2. Tenter de passer `Status = Activated`.
3. **Attendu** : message d’erreur “Activation refusée : aucun produit (OrderItem) associé.”

### RG-02 (Active\_\_c sur Account)

1. Créer un **Order** lié à un `Account` → **`Active__c` doit passer à `true`**.
2. Supprimer **tous** les `Order` de cet `Account` → **`Active__c` = `false`**.

### RG-03 (Task “Call” J+5)

1. Identifier un `Account` **sans `Order`** et **sans `Task` “Call”**.
2. Lancer le **Batch** manuellement (ou attendre la planification) :

   * Execute Anonymous : `Database.executeBatch(new AccountReminderBatch(), 200);`
3. **Attendu** : `Task` “Call” **auto** (`Auto_Created__c = true`) **J+5** + **Reminder J+5**.
4. **Dédoublonnage** : si une “Call” existe déjà → **aucune Task** créée.

> **Paramètres** dans `AppConfig` :
> `TASK_SUBJECT = 'Call'`, `TASK_STATUS = 'Nouvelle'`, `TASK_PRIORITY = 'Normal'`, `REMINDER_DAYS = 5`, `DEDUPE_USING_AUTO_FLAG = false` (par défaut).

---

## Limitations connues & pistes

* **Transition ciblée** RG-01 : **Draft → Activated/Active** (volontairement stricte).
  → Évolution possible : couvrir d’autres transitions si nécessaire.
* **RG-02** : `Active__c` n'est pas recalculé quand une commande est restaurée depuis la corbeille ou déplacée vers un autre compte.
  → Évolution : traiter `after undelete` et `after update` dans `OrderTrigger`.
* **Config sans CMDT/PS** (choix projet/mentor) : `AppConfig` centralise les constantes.
  → Évolution : CMDT pour activer/désactiver la dé-dup “auto-only” en prod.
* **Logs** : journaux `System.debug` pour erreurs partielles (batch insert/update).
  → Évolution : Event Monitoring ou Custom Log object si besoin d’audit poussé.

---

### Auteurs / Crédit

* **Développement Apex** : Aïcha Imène DAHOUMANE
