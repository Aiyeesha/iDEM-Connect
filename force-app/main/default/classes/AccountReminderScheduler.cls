// -----------------------------------------------------
// Planifie l'exécution du batch (1er lundi de chaque mois - 09:00)
global class AccountReminderScheduler implements Schedulable {
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new AccountReminderBatch(), 200);
    }
    public static String CRON_9AM_FIRST_MON() { return '0 0 9 ? * MON#1'; }
}
