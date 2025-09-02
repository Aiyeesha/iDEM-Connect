# 📘 Fiche technique — `AppConfig.cls`

---

## 1. 🗂️ Fiche signalétique

| Élément                        | Détail                                                                           |
| ------------------------------ | -------------------------------------------------------------------------------- |
| **Nom de la classe**           | `AppConfig`                                                                      |
| **Type**                       | Classe de configuration (statique, utilitaire)                                   |
| **Rôle**                       | Centraliser tous les paramètres fonctionnels liés aux règles RG-01, RG-02, RG-03 |
| **Règles concernées**          | RG-01, RG-02, RG-03                                                              |
| **Visibilité**                 | `public`                                                                         |
| **Modèle de données**          | Aucun DML, aucune logique métier                                                 |
| **Mutabilité des constantes**  | Toutes les constantes sont `static final`, sauf 1 flag                           |
| **Flag modifiable pour tests** | ✅ `DEDUPE_USING_AUTO_FLAG` (avec `@TestVisible`)                                 |
| **Couverture test**            | N/A (pas d'exécution logique)                                                    |

---

## 2. 🧠 Description fonctionnelle globale

La classe `AppConfig` joue le rôle de **source unique de vérité** pour les paramètres fonctionnels utilisés dans les différentes règles Apex de l'application.

Elle permet :

* d’éviter la duplication de chaînes/magic values,
* de centraliser le paramétrage (sujet des tâches, statut des orders, priorités, jours de rappel, etc.),
* de modifier le comportement de certaines règles via un flag de configuration.

---

## 3. ⚙️ Contenu détaillé des constantes

### 🔸 RG-01 — Validation d’un `Order` activé

```apex
public static final Set<String> ACTIVATION_STATUSES_LC
```

* Liste des statuts considérés comme "activants" (ex: `active`, `activated`)
* Stockés en **minuscules** pour une comparaison sûre et sans casse

Utilisé dans :

* `OrderValidationHandler.handleStatusValidation(...)`

---

### 🔸 RG-03 — Paramètres de création de tâche "Call"

```apex
public static final String TASK_SUBJECT   = 'Call';
public static final String TASK_TYPE_OPT  = 'Call';  // peut être vide
public static final String TASK_STATUS    = 'Nouvelle';
public static final String TASK_PRIORITY  = 'Normal';
public static final Integer REMINDER_DAYS = 5;
```

Utilisé dans :

* `AccountReminderBatch.execute(...)`

Ces constantes définissent les valeurs par défaut des champs de la `Task` :

* Sujet, Type, Statut, Priorité
* Délais du rappel = aujourd'hui + 5 jours

---

### 🔸 RG-03 — Flag de déduplication

```apex
@TestVisible public static Boolean DEDUPE_USING_AUTO_FLAG = false;
```

* Si `false` (valeur par défaut) :

  * La logique RG-03 vérifie **toute tâche “Call”** existante
* Si `true` :

  * La logique vérifie **uniquement les tâches marquées `Auto_Created__c = true`**

📌 Le flag est modifiable dans les tests grâce à `@TestVisible`, et **restauré proprement avec `try/finally`** dans les classes de test.

---

## 4. 🧪 Cas de test (indirects)

| Élément                      | Détail                                                                  |
| ---------------------------- | ----------------------------------------------------------------------- |
| **Test direct de la classe** | ❌ Aucun requis (pas de logique exécutable)                              |
| **Test indirect**            | ✅ Utilisée dans tous les tests liés à RG-01 / RG-02 / RG-03             |
| **Mutation contrôlée**       | ✅ Modifiée uniquement dans `AccountReminderBatchTest` via `try/finally` |

---

## 5. ✅ Bonnes pratiques appliquées

| Bonne pratique                           | Appliquée ? | Détail                                         |
| ---------------------------------------- | ----------- | ---------------------------------------------- |
| Centralisation des paramètres            | ✅           | Tous les libellés utilisés dans l'app sont ici |
| Utilisation de constantes `final static` | ✅           | Préserve l'immuabilité                         |
| Nommage clair                            | ✅           | Champs explicites, suffixes cohérents          |
| Encapsulation de flag configurable       | ✅           | `@TestVisible` + scope contrôlé                |
| Réutilisabilité dans plusieurs classes   | ✅           | Partagée sans redondance                       |
| Aucune logique métier                    | ✅           | Purement déclarative                           |
| Aucune dépendance vers d'autres classes  | ✅           | Classe totalement autonome                     |

---
