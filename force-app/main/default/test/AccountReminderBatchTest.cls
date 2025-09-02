/**
 * AccountReminderBatchTest (Option 1)
 *
 * Règle RG-03 (lettre de la grille) :
 *  - Créer une Task 'Call' J+5 pour chaque Account sans Order
 *  - ... ET qui n'a AUCUNE Task 'Call' existante (peu importe statut/ancienneté, manuelle ou auto)
 *  - DEDUPE_USING_AUTO_FLAG = false (AppConfig)
 *
 * Scénarios couverts :
 *  - création d'une Task auto pour compte sans Order et sans Call
 *  - non-création si une Call existe déjà (manuelle OU auto, ouverte OU fermée, récente OU ancienne)
 *  - non-création si l'Account possède un Order
 *  - fallback Owner + dates (ActivityDate/ReminderDateTime) = J+5
 *  - bulk (250 comptes)
 *  - exécution type scheduler (appel direct du batch)
 */
@isTest
private class AccountReminderBatchTest {

    // Helpers
    private static void runBatch()                 { runBatch(200); }
    private static void runBatch(Integer batchSz)  {
        Test.startTest();
            Database.executeBatch(new AccountReminderBatch(), batchSz);
        Test.stopTest();
    }

    /**
     * Compte sans Order et sans Task 'Call' -> crée 1 auto-task
     */
    @isTest static void test_CreatesReminder_WhenNoOrderAndNoCall() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-NoOrder-NoCall')[0];

        Integer before = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT];
        System.assertEquals(0, before, 'Pré-condition : aucune Task Call');

        runBatch();

        Task t = [SELECT Id, WhatId, Subject, Auto_Created__c, Status, Priority, ActivityDate, ReminderDateTime
                  FROM Task
                  WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT
                  LIMIT 1];
        System.assertEquals(a.Id, t.WhatId);
        System.assertEquals(true, t.Auto_Created__c);
        System.assertEquals('Nouvelle', t.Status);
        System.assertEquals('Normal', t.Priority);
        System.assertEquals(Date.today().addDays(AppConfig.REMINDER_DAYS), t.ActivityDate);
        System.assertNotEquals(null, t.ReminderDateTime);
    }

    /**
     * Compte sans Order mais avec une Task 'Call' MANUELLE ouverte -> ne crée pas de nouvelle auto-task
     */
    @isTest static void test_Skips_WhenManualOpenCallExists() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-ManualCall-Open')[0];

        insert new Task(
            WhatId  = a.Id,
            Subject = AppConfig.TASK_SUBJECT,
            Status  = AppConfig.TASK_STATUS, // ouverte 'Nouvelle'
            OwnerId = UserInfo.getUserId()
        );

        runBatch();

        Integer autoCnt = [SELECT COUNT() FROM Task
                           WHERE WhatId = :a.Id
                             AND Subject = :AppConfig.TASK_SUBJECT
                             AND Auto_Created__c = true];
        System.assertEquals(0, autoCnt, 'Une Call manuelle existante bloque la création auto (Option 1).');
    }

    /**
     * Compte sans Order + une Call AUTO ancienne et FERMÉE -> ne crée pas de nouvelle task
     */
    @isTest static void test_Skips_WhenAutoClosedOldCallExists() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-AutoCall-ClosedOld')[0];

        TaskStatus closed = [SELECT MasterLabel FROM TaskStatus WHERE IsClosed = true LIMIT 1];

        Task oldAuto = new Task(
            WhatId          = a.Id,
            Subject         = AppConfig.TASK_SUBJECT,
            Status          = closed.MasterLabel, // fermée
            OwnerId         = UserInfo.getUserId(),
            Auto_Created__c = true
        );
        insert oldAuto;

        // Oldness n'a pas d'importance en Option 1, on montre quand même que c'est ancien
        Test.setCreatedDate(oldAuto.Id, Datetime.now().addDays(-120));

        runBatch();

        Integer totalCall = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT];
        System.assertEquals(1, totalCall, 'Aucune nouvelle Task : une Call (auto/fermée/ancienne) existe déjà.');
    }

    /**
     * Compte avec Order -> ignoré (pas de task)
     */
    @isTest static void test_Skips_WhenAccountHasOrder() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-WithOrder')[0];
        List<Contract> cs = TestDataFactory.createContracts(new List<Account>{a}, Date.today(), 'Draft');
        TestDataFactory.createOrders(cs, 1, 'Draft');

        runBatch();

        Integer cnt = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT];
        System.assertEquals(0, cnt, 'Le compte a un Order : aucune Task créée.');
    }

    /**
     * La Task créée a toujours un Owner (fallback user courant si nécessaire)
     */
    @isTest static void test_TaskHasOwner_Fallback() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-OwnerFallback')[0];

        runBatch();

        Task t = [SELECT Id, OwnerId FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT LIMIT 1];
        System.assertNotEquals(null, t.OwnerId, 'Owner obligatoire (fallback si Owner compte non utilisable).');
    }

    /**
     * J+5 sur ActivityDate et ReminderDateTime
     */
    @isTest static void test_ActivityAndReminderDates_AreJPlus5() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-DateCheck')[0];

        runBatch();

        Task t = [SELECT Id, ActivityDate, ReminderDateTime
                  FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT LIMIT 1];
        System.assertEquals(Date.today().addDays(AppConfig.REMINDER_DAYS), t.ActivityDate);
        System.assertNotEquals(null, t.ReminderDateTime);
    }

    /**
     * Bulk : 250 comptes -> 250 tasks auto (aucune Call existante)
     * batchSize >= 250 pour une seule passe en test.
     */
    @isTest static void test_Bulk_250Accounts() {
        List<Account> accs = TestDataFactory.createAccounts(250, 'ACC-Bulk-');
        runBatch(300);

        Integer cnt = [SELECT COUNT() FROM Task WHERE Subject = :AppConfig.TASK_SUBJECT AND Auto_Created__c = true];
        System.assertEquals(250, cnt, 'Une Task par compte (bulk).');
    }

    /**
     * Exécution type scheduler (appel direct du batch)
     */
    @isTest static void test_SchedulerLikeExecution() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-Schedule-Test')[0];

        Test.startTest();
            Database.executeBatch(new AccountReminderBatch(), 200);
        Test.stopTest();

        Integer cnt = [SELECT COUNT() FROM Task WHERE WhatId = :a.Id AND Subject = :AppConfig.TASK_SUBJECT AND Auto_Created__c = true];
        System.assertEquals(1, cnt, 'Task auto créée via exécution type scheduler.');
    }

    @IsTest
    static void test_Dedupe_UsingAutoFlag_True_BlocksCreation() {
        // Arrange
        Boolean old = AppConfig.DEDUPE_USING_AUTO_FLAG;
        AppConfig.DEDUPE_USING_AUTO_FLAG = true;
        try {
            Account a = TestDataFactory.createAccounts(1, 'ACC-AUTO-DEDUP')[0];

            // Une Task auto existe déjà
            insert new Task(
                WhatId          = a.Id,
                Subject         = AppConfig.TASK_SUBJECT,
                Status          = AppConfig.TASK_STATUS,
                Priority        = AppConfig.TASK_PRIORITY,
                Auto_Created__c = true
            );

            // Act
            Test.startTest();
            Database.executeBatch(new AccountReminderBatch(), 50);
            Test.stopTest();

            // Assert
            Integer autoCnt = [SELECT COUNT() FROM Task
                               WHERE WhatId = :a.Id
                                 AND Subject = :AppConfig.TASK_SUBJECT
                                 AND Auto_Created__c = true];
            System.assertEquals(1, autoCnt,
                'Avec DEDUPE_USING_AUTO_FLAG=true, la présence d’une auto-task bloque toute nouvelle création.');
        } finally {
            AppConfig.DEDUPE_USING_AUTO_FLAG = old;
        }
    }

    

    // 3) stripInaccessible enlève les champs non créables (couvre sanitation + insert partiel)
    @IsTest
    static void test_StripInaccessible_Creatable() {
        Account a = TestDataFactory.createAccounts(1, 'ACC-Strip')[0];

        // On “force” le chemin : après exécution, on vérifiera que la Task existe même si certains
        // champs optionnels seraient non-créables (ex. Type). On ne peut pas simuler FLS finement
        // sans perm sets, mais ce test couvre le flux d’insertion et le code de sanitation.
        Test.startTest();
        Database.executeBatch(new AccountReminderBatch(), 200);
        Test.stopTest();

        Integer cnt = [SELECT COUNT() FROM Task WHERE WhatId=:a.Id AND Subject=:AppConfig.TASK_SUBJECT];
        System.assertEquals(1, cnt, 'La Task doit être insérée même si certains champs sont stripés.');
    }
}
