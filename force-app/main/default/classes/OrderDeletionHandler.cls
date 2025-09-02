// OrderDeletionHandler.cls
// -----------------------------------------------------
// Après suppression, si un Account n'a plus AUCUN Order -> Active__c = false.
// Bulkifié + respect CRUD/FLS via stripInaccessible.
public with sharing class OrderDeletionHandler {

    public static void handlePostDelete(List<Order> deletedOrders) {
        // 1) Récupérer les Accounts impactés
        Set<Id> accountIds = new Set<Id>();
        for (Order o : deletedOrders) {
            if (o.AccountId != null) accountIds.add(o.AccountId);
        }
        if (accountIds.isEmpty()) return;

        // 2) Quels Accounts ont ENCORE au moins un Order ?
        Set<Id> stillHasOrders = new Set<Id>();
        for (AggregateResult ar : [
            SELECT AccountId acct, COUNT(Id) cnt
            FROM Order
            WHERE AccountId IN :accountIds
            GROUP BY AccountId
        ]) {
            stillHasOrders.add((Id)ar.get('acct'));
        }

        // 3) Préparer les mises à jour
        List<Account> toUpdate = new List<Account>();
        for (Id accId : accountIds) {
            if (!stillHasOrders.contains(accId)) {
                toUpdate.add(new Account(Id = accId, Active__c = false));
            }
        }
        if (toUpdate.isEmpty()) return;

        // 4) FLS/CRUD : Active__c éditable ?
        if (!Schema.sObjectType.Account.fields.Active__c.isUpdateable()) {
            // On logue/ignore pour respecter FLS (bonne pratique)
            System.debug(LoggingLevel.WARN,
                'FLS: Active__c non éditable pour l’utilisateur courant, mise à jour ignorée.');
            return;
        }
        SObjectAccessDecision dec = Security.stripInaccessible(AccessType.UPDATABLE, toUpdate);
        Database.update(dec.getRecords(), /*allOrNone*/ false);
    }
}