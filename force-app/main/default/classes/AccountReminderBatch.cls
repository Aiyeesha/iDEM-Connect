// -----------------------------------------------------
// RG-03 : AccountReminderBatch
// -----------------------------------------------------
// Crée une Task "Call" pour chaque Account SANS Order ET SANS aucune Task "Call"
// existante (peu importe statut ou ancienneté).
// - Owner = propriétaire de l'Account (fallback : user courant si owner inactif/absent)
// - Rappel J+5 (IsReminderSet = true, ReminderDateTime = now()+5j, ActivityDate = today()+5)
// - Respect CRUD/FLS : stripInaccessible + tests d’accessibilité lecture/écriture
// - Marquage : Task.Auto_Created__c = true
// - Option de dédup (désactivée par défaut) : ne considère QUE les Tasks auto (Auto_Created__c = true)
// -----------------------------------------------------
global with sharing class AccountReminderBatch implements Database.Batchable<SObject> {

    // -------------------------------------------------
    // START : sélectionne les Accounts sans Order
    // -------------------------------------------------
    global Database.QueryLocator start(Database.BatchableContext bc) {
        // ⚠️ Ici, `WITH SECURITY_ENFORCED` est en général supporté sur une requête simple.
        // Si jamais ta compilation échouait ici aussi, supprime `WITH SECURITY_ENFORCED`
        // et ajoute un early-return basé sur isAccessible() (comme on le fait pour Task).
        return Database.getQueryLocator([
            SELECT Id, OwnerId
            FROM Account
            WHERE Id NOT IN (
                SELECT AccountId
                FROM Order
                WHERE AccountId != null
            )
            WITH SECURITY_ENFORCED
        ]);
    }

    // -------------------------------------------------
    // EXECUTE : crée les Tasks sur le scope d’Accounts
    // -------------------------------------------------
    global void execute(Database.BatchableContext bc, List<Account> scope) {
        if (scope == null || scope.isEmpty()) return;
        List<Account> accounts = (List<Account>) scope;

        // Collecte des Ids d’Account
        Set<Id> accIds = new Set<Id>();
        for (Account a : accounts) accIds.add(a.Id);
        if (accIds.isEmpty()) return;

        // === Détection "existe-t-il au moins une Task 'Call' ?"
        // Mode A : DEDUPE_USING_AUTO_FLAG = true -> on ne regarde que les tasks auto
        // Mode B : false (par défaut) -> on regarde toute Task 'Call' (manuelle OU auto)
        Set<Id> hasAnyCall = new Set<Id>();

        if (AppConfig.DEDUPE_USING_AUTO_FLAG) {
            // 🔐 Sécurité lecture CRUD/FLS AVANT la requête agrégée
            if (!Schema.sObjectType.Task.isAccessible()
                || !Schema.sObjectType.Task.fields.WhatId.isAccessible()
                || !Schema.sObjectType.Task.fields.Subject.isAccessible()
                || !Schema.sObjectType.Task.fields.Auto_Created__c.isAccessible()) {
                System.debug(LoggingLevel.WARN,
                    'AccountReminderBatch: lecture Task (auto flag) non autorisée (CRUD/FLS). Abandon du traitement sur ce lot.');
                return;
            }

            for (AggregateResult ar : [
                SELECT WhatId w
                FROM Task
                WHERE WhatId IN :accIds
                  AND Subject = :AppConfig.TASK_SUBJECT
                  AND Auto_Created__c = true
                GROUP BY WhatId
            ]) {
                hasAnyCall.add((Id) ar.get('w'));
            }
        } else {
            // 🔐 Sécurité lecture CRUD/FLS AVANT la requête agrégée
            if (!Schema.sObjectType.Task.isAccessible()
                || !Schema.sObjectType.Task.fields.WhatId.isAccessible()
                || !Schema.sObjectType.Task.fields.Subject.isAccessible()) {
                System.debug(LoggingLevel.WARN,
                    'AccountReminderBatch: lecture Task non autorisée (CRUD/FLS). Abandon du traitement sur ce lot.');
                return;
            }
            
            for (AggregateResult ar : [
                SELECT WhatId w
                FROM Task
                WHERE WhatId IN :accIds
                  AND Subject = :AppConfig.TASK_SUBJECT
                GROUP BY WhatId
            ]) {
                hasAnyCall.add((Id) ar.get('w'));
            }
        }

        // -------------------------------------------------
        // 🔐 Sécurité création Task (CRUD global sur l’objet)
        // -------------------------------------------------
        if (!Schema.sObjectType.Task.isCreateable()) {
            System.debug(LoggingLevel.WARN,
                'AccountReminderBatch: création de Task non autorisée (CRUD). Abandon du traitement sur ce lot.');
            return;
        }

        // Récupérer les owners des comptes et vérifier l’activité (fallback si inactif/absent)
        Set<Id> ownerIds = new Set<Id>();
        for (Account a : accounts) if (a.OwnerId != null) ownerIds.add(a.OwnerId);

        Map<Id, User> ownersById = new Map<Id, User>();
        if (!ownerIds.isEmpty()) {
            for (User u : [SELECT Id, IsActive FROM User WHERE Id IN :ownerIds]) {
                ownersById.put(u.Id, u);
            }
        }

        // Dates J+5 pour rappel
        Date activityDate  = Date.today().addDays(AppConfig.REMINDER_DAYS);
        Datetime remindDt  = Datetime.now().addDays(AppConfig.REMINDER_DAYS);

        // Construire la liste des Tasks à insérer
        List<Task> toInsert = new List<Task>();
        for (Account a : accounts) {
            // Skip si une Task 'Call' existe déjà (selon le mode choisi)
            if (hasAnyCall.contains(a.Id)) continue;

            // Déterminer l'owner (fallback user courant si absent/inactif)
            Id ownerId = a.OwnerId;
            User u = (ownerId != null) ? ownersById.get(ownerId) : null;
            if (ownerId == null || u == null || !u.IsActive) {
                ownerId = UserInfo.getUserId();
            }

            Task t = new Task();
            t.OwnerId          = ownerId;
            t.WhatId           = a.Id;                        // Related To = Account
            t.Subject          = AppConfig.TASK_SUBJECT;      // "Call"
            t.Status           = AppConfig.TASK_STATUS;       // "Nouvelle"
            t.Priority         = AppConfig.TASK_PRIORITY;     // API "Normal"
            t.IsReminderSet    = true;
            t.ReminderDateTime = remindDt;                    // rappel J+5
            t.ActivityDate     = activityDate;                // date d’échéance J+5
            t.Auto_Created__c  = true;                        // marquage auto

            if (!String.isBlank(AppConfig.TASK_TYPE_OPT)) {
                // Optionnel : Type = "Call" (FR label "Appel")
                t.Type = AppConfig.TASK_TYPE_OPT;
            }

            toInsert.add(t);
        }

        if (toInsert.isEmpty()) return;

        // -------------------------------------------------
        // 🔐 FLS création champ par champ : stripInaccessible(CREATABLE)
        //   - Retire des enregistrements tout champ non créable par l’utilisateur courant
        //   - Empêche les FieldIntegrityExceptions sans devoir hardcoder les FLS
        // -------------------------------------------------
        SObjectAccessDecision decision = Security.stripInaccessible(AccessType.CREATABLE, toInsert);
        List<SObject> safeRecords = decision.getRecords();

        // Insert en mode partial success (allOrNone = false)
        Database.SaveResult[] results = Database.insert(safeRecords, false);

        // Logging en cas d’erreur partielle
        for (Integer i = 0; i < results.size(); i++) {
            if (!results[i].isSuccess()) {
                String whatIdStr = 'unknown';
                try {
                    Task orig = (Task) toInsert[i];
                    whatIdStr = String.valueOf(orig.WhatId);
                } catch (Exception e) { /* ignore */ }

                for (Database.Error err : results[i].getErrors()) {
                    System.debug(LoggingLevel.WARN,
                        'AccountReminderBatch - Task insert failed (Account=' + whatIdStr + '): '
                        + err.getStatusCode() + ' / ' + err.getMessage());
                }
            }
        }
    }

    // -------------------------------------------------
    // FINISH : hook de fin (journalisation, PE, etc.)
    // -------------------------------------------------
    global void finish(Database.BatchableContext bc) {
        System.debug('AccountReminderBatch finished.');
    }
}
