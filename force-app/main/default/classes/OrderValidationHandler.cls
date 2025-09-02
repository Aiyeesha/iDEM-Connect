/**
 * OrderValidationHandler
 * -----------------------------------------------------
 *  - Bloque l'activation d'un Order S'IL N'A AUCUN OrderItem.
 *  - Ne contrôle QUE les transitions de statut **Draft → Activated/Active**.
 *
 * Bonnes pratiques :
 *  - Exécuté en BEFORE UPDATE (pour utiliser addError et empêcher l'enregistrement).
 *  - Bulkifié (1 requête agrégée pour tous les Orders à vérifier).
 *  - Aucune requête ni DML dans des boucles.
 *  - Respect des limites plateforme (Governor Limits).
 *
 * Dépendances :
 *  - AppConfig.ACTIVATION_STATUSES (ex. {'Activated','Active'})
 *
 * Effet :
 *  - Si un Order passe de Draft vers un statut "activant" et qu'il n'a aucun OrderItem,
 *    on ajoute une erreur sur le champ Status (addError) afin de bloquer l'update.
 */
public with sharing class OrderValidationHandler {
    /**
     * Vérifie si un Order passant de Draft à "Activated/Active" a bien des Order Products.
     * Sinon, bloque la modification avec un message d'erreur.
     *
     * @param newOrders   Liste des Orders (valeurs après modif) – Trigger.new
     * @param oldOrderMap Map des Orders avant modification – Trigger.oldMap
     */
    public static void handleStatusValidation(List<Order> newOrders, Map<Id, Order> oldOrderMap) {
        if (newOrders == null || newOrders.isEmpty() || oldOrderMap == null || oldOrderMap.isEmpty()) {
            return;
        }

        // 1) Identifier les Orders dont le statut change de Draft → Activated/Active
        Set<Id> orderIdsToCheck = new Set<Id>();

        for (Order oNew : newOrders) {
            // Récupérer l'ancien enregistrement
            Order oOld = oldOrderMap.get(oNew.Id);
            if (oOld == null) continue;

            // Normalisation sûre (évite NPE)
            String oldStatus = String.valueOf(oOld.Status);
            String newStatus = String.valueOf(oNew.Status);

            // Le statut a-t-il changé ?
            Boolean statusChanged = !oldStatus.equals(newStatus);

            // Variante B (stricte) :
            //  - On contrôle UNIQUEMENT si on vient de 'Draft'
            //  - Vers un statut d'activation (Configured dans AppConfig.ACTIVATION_STATUSES)
            Boolean fromDraft    = 'Draft'.equalsIgnoreCase(oldStatus);
            Boolean toActivation = AppConfig.ACTIVATION_STATUSES_LC.contains(newStatus == null ? '' : newStatus.toLowerCase());

            if (statusChanged && fromDraft && toActivation) {
                orderIdsToCheck.add(oNew.Id);
            }
        }

        if (orderIdsToCheck.isEmpty()) {
            return; // Rien à contrôler
        }

        // 2) Compter les OrderItem pour les Orders candidats (UNE requête agrégée)
        Map<Id, Integer> orderItemCountByOrder = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT OrderId oid, COUNT(Id) cnt
            FROM OrderItem
            WHERE OrderId IN :orderIdsToCheck
            GROUP BY OrderId
        ]) {
            orderItemCountByOrder.put(
                (Id) ar.get('oid'),
                (Integer) ar.get('cnt')
            );
        }

        // 3) Bloquer les Orders sans OrderItem
        for (Order oNew : newOrders) {
            if (!orderIdsToCheck.contains(oNew.Id)) continue;

            Integer cnt = orderItemCountByOrder.get(oNew.Id);
            Boolean hasNoItems = (cnt == null || cnt == 0);

            if (hasNoItems) {
                // addError sur le champ Status → message affiché à l'utilisateur,
                // et DmlException/SaveResult côté DML si update programmatique.
                oNew.Status.addError('Activation refusée : aucun produit (OrderItem) associé à cette commande.');
            }
        }
    }
}