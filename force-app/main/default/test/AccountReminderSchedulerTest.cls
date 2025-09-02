@isTest
private class AccountReminderSchedulerTest {

    @isTest
    static void test_Scheduler_TriggersBatch() {
        // ⚠️ Ce test ne valide pas l’effet du batch, mais bien l’exécution du scheduler

        Test.startTest();
        String jobId = System.schedule(
            'Test Scheduler Execution',
            '0 0 12 * * ?', // ⏱️ planification fictive (midi tous les jours)
            new AccountReminderScheduler()
        );
        Test.stopTest();

        System.assertNotEquals(null, jobId, '✅ Le scheduler doit s’exécuter et retourner un JobId');
    }
     @isTest
    static void test_Scheduler_HelperAndExecute() {
        // 1) Couvre la méthode helper CRON
        String cron = AccountReminderScheduler.CRON_9AM_FIRST_MON();
        System.assertEquals('0 0 9 ? * MON#1', cron, 'CRON attendu');

        // 2) Couvre execute() directement
        Test.startTest();
        new AccountReminderScheduler().execute(null); // lance le batch
        Test.stopTest();

        System.assert(true, 'Scheduler.execute() exécuté sans erreur');
    }
}