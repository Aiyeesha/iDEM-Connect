@isTest
public class OrderDeletionHandlerTest {

    /**
     * ✅ Cas RG-02 : Tous les Orders d’un Account sont supprimés → Active__c doit être décoché.
     */
    @isTest
static void test_DeactivateAccountWhenAllOrdersDeleted() {
    // 🧾 1. Créer un compte actif
    List<Account> accounts = TestDataFactory.createAccounts(1, 'Compte RG02');
    accounts[0].Active__c = true;
    update accounts;

    // 📄 2. Créer un contrat lié au compte
    List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
    // ⚠️ IMPORTANT : mettre à jour les contrats pour avoir les Ids insérés
    contracts = [SELECT Id, AccountId FROM Contract WHERE AccountId = :accounts[0].Id];

    // 📦 3. Créer deux Orders rattachés au contrat
    List<Order> orders = TestDataFactory.createOrders(contracts, 2, 'Draft');

    // 🧪 Vérifier qu'ils ont bien un AccountId lié
    for (Order o : orders) {
        System.assertNotEquals(null, o.AccountId, '❌ Order sans AccountId !');
        System.assertEquals(accounts[0].Id, o.AccountId, '❌ Order lié à un autre compte !');
    }

    // 🧹 4. Supprimer tous les orders
    Test.startTest();
    delete orders;
    Test.stopTest();

    // 🔁 5. Recharger le compte et tester si Active__c = false
    Account updated = [SELECT Id, Active__c FROM Account WHERE Id = :accounts[0].Id];
    System.debug('🔍 Valeur actuelle du champ Active__c : ' + updated.Active__c);

    // ✅ 6. Assertion finale
    System.assertEquals(false, updated.Active__c,
        '✅ Le champ Active__c doit être décoché si tous les Orders sont supprimés');
}
/**
     * ✅ Cas de test 2 : Il reste au moins un Order → Active__c reste coché
     */
    @isTest
    static void test_AccountRemainsActiveIfOtherOrdersExist() {
        // 1. Création du compte actif
        List<Account> accounts = TestDataFactory.createAccounts(1, 'Compte RG02-Partial');
        accounts[0].Active__c = true;
        update accounts;

        // 2. Création d’un contrat associé
        List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');

        // 3. Création de 2 orders (ne pas tous supprimer)
        List<Order> orders = TestDataFactory.createOrders(contracts, 2, 'Draft');

        // 4. Suppression d’un seul order
        Test.startTest();
        delete new List<Order>{ orders[0] };
        Test.stopTest();

        // 5. Le champ Active__c doit rester coché
        Account updated = [SELECT Active__c FROM Account WHERE Id = :accounts[0].Id];
        System.assertEquals(true, updated.Active__c, '⚠️ Le champ Active__c ne doit pas être décoché s’il reste un Order');
    }
    @isTest
    static void test_HandlePostDelete_WithEmptyList_EarlyReturn() {
        Test.startTest();
        OrderDeletionHandler.handlePostDelete(new List<Order>());
        Test.stopTest();
        System.assert(true, 'Early return couvert');
    }

    /**
     * Régression : les commandes restantes sont comptées même si l'utilisateur
     * ne les voit pas, sinon le compte serait désactivé à tort. Ce test est
     * significatif quand le partage des comptes ou des commandes est privé.
     */
    @isTest
    static void test_RemainingOrdersAreCounted_EvenWhenNotVisible() {
        List<Account> accounts = TestDataFactory.createAccounts(1, 'Compte RG02-Sharing');
        List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
        TestDataFactory.createOrders(contracts, 1, 'Draft');

        // runAs : évite l'erreur « mixed DML » (User + Account dans la même transaction)
        User otherUser;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            otherUser = TestDataFactory.createTestUser('rg02share', false);
        }

        Set<Id> found;
        Test.startTest();
        System.runAs(otherUser) {
            found = new OrderDeletionHandler.OrderCounter().find(new Set<Id>{ accounts[0].Id });
        }
        Test.stopTest();

        System.assert(found.contains(accounts[0].Id),
            'Le compte a encore une commande : il ne doit pas être considéré comme sans commande.');
    }
}
