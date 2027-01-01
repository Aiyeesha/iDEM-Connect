@isTest
public class OrderValidationHandlerTest {

    /**
     * ⚙️ Test principal : l'activation d'un Order sans produit est interdite.
     */
    @isTest
    static void test_OrderWithoutOrderItems_shouldFail() {
        // 1. Données : créer 1 compte, 1 contrat, 1 Order sans produits
        List<Account> accounts = TestDataFactory.createAccounts(1, 'Client RG01');
        List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
        List<Order> orders = TestDataFactory.createOrders(contracts, 1, 'Draft');

        Test.startTest();
        orders[0].Status = 'Activated';
        Database.SaveResult sr = Database.update(orders[0], false);
        Test.stopTest();

        System.assertEquals(false, sr.isSuccess(), '✅ L’activation d’un Order sans produit doit échouer');
        System.assertEquals(true, sr.getErrors().size() > 0, '⚠️ Une erreur aurait dû être levée');
        System.assert(sr.getErrors()[0].getMessage().contains('aucun produit'), '🧾 Message d’erreur attendu non détecté');
    }


    @isTest
static void test_RG01_Mass_MixedSaveResults() {
    // 1 account → 1 contract
    List<Account> accs = TestDataFactory.createAccounts(1, 'RG01 MASS');
    List<Contract> cons = TestDataFactory.createContracts(accs, Date.today(), 'Draft');

    // Activer le SEUL contract et le persister
    cons[0].Status = 'Activated';
    update cons;

    // 2 orders pour ce contract
    List<Order> two = TestDataFactory.createOrders(cons, 2, 'Draft');

    // Ajouter des items seulement au 1er order
    List<Product2> prods = TestDataFactory.createProducts(1, 'Fibre');
    List<PricebookEntry> pbes = TestDataFactory.createPricebookEntries(prods, 10);
    TestDataFactory.createOrderItems(new List<Order>{ two[0] }, pbes, 1, 1, 1);

    // Activation : 1er OK, 2nd KO
    Test.startTest();
    two[0].Status = 'Activated';
    two[1].Status = 'Activated';
    Database.SaveResult[] srs = Database.update(two, false);
    Test.stopTest();

    System.assertEquals(true,  srs[0].isSuccess(), 'Le 1er doit passer');
    System.assertEquals(false, srs[1].isSuccess(), 'Le 2nd doit être bloqué');
}



    /**
     * ✅ Test de succès : Order avec produits peut être activé.
     */
    @isTest
static void test_OrderWithOrderItems_shouldSucceed() {
    List<Account> accounts = TestDataFactory.createAccounts(1, 'Client RG01 OK');

    // 👉 Crée le contrat en statut valide
    List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
    contracts[0].Status = 'Activated';
    update contracts;

    List<Product2> products = TestDataFactory.createProducts(1, 'Internet');
    List<PricebookEntry> entries = TestDataFactory.createPricebookEntries(products, 49.99);
    List<Order> orders = TestDataFactory.createOrders(contracts, 1, 'Draft');
    List<OrderItem> items = TestDataFactory.createOrderItems(orders, entries, 1, 1, 3); // au moins 1 produit

    Test.startTest();
    orders[0].Status = 'Activated'; // ⚠️ Attention à la casse ici aussi
    update orders;
    Test.stopTest();

    System.assertEquals('Activated', orders[0].Status, '✅ L’Order avec produit a bien été activé');
}
    /**
     * Un Order sans produit reste modifiable tant qu'il n'est pas activé.
     */
    @isTest
    static void test_DraftOrderWithoutItems_canStillBeEdited() {
        List<Account> accounts = TestDataFactory.createAccounts(1, 'Client RG01 brouillon');
        List<Contract> contracts = TestDataFactory.createContracts(accounts, Date.today(), 'Draft');
        List<Order> orders = TestDataFactory.createOrders(contracts, 1, 'Draft');

        Test.startTest();
        orders[0].Description = 'Commande à compléter';
        Database.SaveResult sr = Database.update(orders[0], false);
        Test.stopTest();

        System.assertEquals(true, sr.isSuccess(), 'La règle ne doit bloquer que l\'activation');
        Order saved = [SELECT Status, Description FROM Order WHERE Id = :orders[0].Id];
        System.assertEquals('Draft', saved.Status);
        System.assertEquals('Commande à compléter', saved.Description);
    }
}
