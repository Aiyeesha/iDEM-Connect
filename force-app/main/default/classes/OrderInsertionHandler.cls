// OrderInsertionHandler.cls
public with sharing class OrderInsertionHandler {
    /**
     * RG-02 (after insert) :
     * Coche Account.Active__c = true pour chaque Order inséré.
     * Respect bulk, CRUD/FLS, et ne fait rien si newOrders est null ou vide.
     */
    public static void handlePostInsert(List<Order> newOrders) {
        // 1) Guard null/empty
        if (newOrders == null || newOrders.isEmpty()) {
            return;
        }

        // 2) Collecte des AccountIds
        Set<Id> accountIds = new Set<Id>();
        for (Order o : newOrders) {
            if (o.AccountId != null) {
                accountIds.add(o.AccountId);
            }
        }
        if (accountIds.isEmpty()) {
            return;
            
        }

         if (!Schema.sObjectType.Account.isUpdateable() ||
            !Schema.sObjectType.Account.fields.Active__c.isUpdateable()) {
            System.debug(LoggingLevel.WARN, 'CRUD/FLS: mise à jour Account.Active__c non autorisée – ignorée.');
            return;
        }

        // 3) Prépare les mises à jour
        List<Account> toUpdate = new List<Account>();
        for (Id accId : accountIds) {
            toUpdate.add(new Account(
                Id       = accId,
                Active__c = true
            ));
        }

        SObjectAccessDecision dec = Security.stripInaccessible(AccessType.UPDATABLE, toUpdate);
Database.SaveResult[] res = Database.update(dec.getRecords(), false);
for (Database.SaveResult r : res) {
    if (!r.isSuccess()) {
        for (Database.Error e : r.getErrors()) {
            System.debug(LoggingLevel.WARN, 'Account update error: ' + e.getMessage());
        }
    }
}

    }
}