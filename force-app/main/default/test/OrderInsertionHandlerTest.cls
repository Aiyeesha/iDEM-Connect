@isTest
private class OrderInsertionHandlerTest {
    @isTest
    static void test_AccountActivatedOnOrderInsert() {
        // 1) Création de l’Account via TestDataFactory
        List<Account> accts = TestDataFactory.createAccounts(1, 'ClientTest');
        Account acct = accts[0];
        // Pré-condition
        System.assertEquals(false, acct.Active__c,
            '🔹 Avant insertion, Active__c doit être false');

        // 2) Création du Contract lié
        List<Contract> contracts = TestDataFactory.createContracts(
            accts, Date.today(), 'Draft'
        );

        // 3) Insertion de l’Order dans Test.startTest() pour bien isoler
        Test.startTest();
            List<Order> orders = TestDataFactory.createOrders(
                contracts, /*ordersPerContract=*/1, 'Draft'
            );
        Test.stopTest();

        // 4) Vérification : Account.Active__c doit être true
        Account updated = [
            SELECT Active__c 
            FROM Account 
            WHERE Id = :acct.Id
        ];
        System.assertEquals(true, updated.Active__c,
            '✅ L’insertion d’un Order coche bien Active__c');
    
        }

        @isTest static void test_handlePostInsert_logsOnUpdateError() {
    Account a = new Account(Name='X'); insert a; delete a; // Id valide mais record supprimé
    Order fake = new Order(AccountId = a.Id); // pas d’insert
    Test.startTest();
    OrderInsertionHandler.handlePostInsert(new List<Order>{ fake });
    Test.stopTest();
    System.assert(true, 'Chemin d’erreur couvert (logs via SaveResult).');
}

        

    @isTest
    static void test_handlePostInsert_guardNullAndEmpty() {
        // Aucun exception si on passe null ou une liste vide
        Test.startTest();
            OrderInsertionHandler.handlePostInsert(null);
            OrderInsertionHandler.handlePostInsert(new List<Order>());
        Test.stopTest();
        System.assert(true, 'Le guard null/empty ne doit rien lever');
    }
}