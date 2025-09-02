// -----------------------------------------------------
// Classe de configuration centralisée (sans CMDT pour l’instant).
// -----------------------------------------------------
public class AppConfig {
    // Statuts considérés comme "activation" de l'Order (RG-01)
    public static final Set<String> ACTIVATION_STATUSES_LC =
        new Set<String>{ 'activated', 'active' };

    // Paramètres Task (RG-03)
    public static final String  TASK_SUBJECT   = 'Call';    // API value
    public static final String  TASK_TYPE_OPT  = 'Call';    // optionnel (peut être vide)
    public static final String  TASK_STATUS    = 'Nouvelle';
    public static final String  TASK_PRIORITY  = 'Normal';  // API "Normal" (FR label "Normale")
    public static final Integer REMINDER_DAYS  = 5;         // J+5

    // Option de déduplication : en Option 1, on désactive (la grille ne le demande pas)
     @TestVisible public static Boolean DEDUPE_USING_AUTO_FLAG = false;
}
