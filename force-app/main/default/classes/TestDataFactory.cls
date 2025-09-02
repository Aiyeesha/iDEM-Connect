@isTest
public class TestDataFactory {

    // =============================
    // 📦 1. MÉTHODES "GENERATE" (Sans DML)
    // =============================

    /**
     * Génère une liste d'objets Account non insérés.
     * @param count Nombre de comptes à générer
     * @param prefix Préfixe du nom du compte
     * @return Liste d'Account non insérés
     */
    public static List<Account> generateAccounts(Integer count, String prefix) {
        List<Account> accounts = new List<Account>();
        for (Integer i = 0; i < count; i++) {
            accounts.add(new Account(
                Name = prefix + ' ' + i,
                Active__c = false
            ));
        }
        return accounts;
    }

    /**
     * Génère une liste de contrats à partir d'accounts insérés.
     */
    public static List<Contract> generateContracts(List<Account> accounts, Date startDate, String status) {
        for (Account acc : accounts) {
            System.assertNotEquals(null, acc.Id, '⚠️ Chaque Account doit être inséré avant de créer un Contract');
        }

        List<Contract> contracts = new List<Contract>();
        for (Account acc : accounts) {
            contracts.add(new Contract(
                AccountId = acc.Id,
                StartDate = startDate,
                Status = status
            ));
        }
        return contracts;
    }

    /**
     * Génère une liste de produits actifs avec une famille donnée.
     */
    public static List<Product2> generateProducts(Integer count, String family) {
        List<Product2> products = new List<Product2>();
        Long timestamp = DateTime.now().getTime();

        for (Integer i = 0; i < count; i++) {
            products.add(new Product2(
                Name = family + ' - Produit ' + i + ' - ' + timestamp,
                ProductCode = 'CODE' + i,
                Family = family,
                IsActive = true
            ));
        }
        return products;
    }

    /**
     * Génère des entrées de Pricebook standard à partir de produits.
     */
    public static List<PricebookEntry> generatePricebookEntries(List<Product2> products, Decimal unitPrice) {
        Id standardPB = Test.getStandardPricebookId();
        List<PricebookEntry> entries = new List<PricebookEntry>();

        for (Product2 p : products) {
            System.assertNotEquals(null, p.Id, '⚠️ Product2 doit être inséré avant PricebookEntry');
            entries.add(new PricebookEntry(
                Product2Id = p.Id,
                Pricebook2Id = standardPB,
                UnitPrice = unitPrice,
                IsActive = true
            ));
        }
        return entries;
    }

    /**
     * Génère des Orders à partir d'une liste de contrats.
     */
    public static List<Order> generateOrders(List<Contract> contracts, Integer ordersPerContract, String status) {
        for (Contract con : contracts) {
            System.assertNotEquals(null, con.Id, '⚠️ Chaque Contract doit être inséré avant de générer un Order');
        }

        Id pricebookId = Test.getStandardPricebookId();
        List<Order> orders = new List<Order>();

        for (Contract con : contracts) {
            for (Integer i = 0; i < ordersPerContract; i++) {
                orders.add(new Order(
                    ContractId = con.Id,
                    AccountId = con.AccountId,
                    Pricebook2Id = pricebookId,
                    EffectiveDate = Date.today(),
                    Status = status
                ));
            }
        }
        return orders;
    }

    /**
     * Génère des OrderItem aléatoires à partir d'Orders et de PricebookEntry.
     */
    public static List<OrderItem> generateOrderItems(List<Order> orders, List<PricebookEntry> entries, Integer itemsPerOrder, Integer minQty, Integer maxQty) {
        List<OrderItem> items = new List<OrderItem>();
        if (entries.isEmpty()) return items;

        for (Order o : orders) {
            System.assertNotEquals(null, o.Id, '⚠️ Chaque Order doit être inséré avant OrderItem');
            for (Integer j = 0; j < itemsPerOrder; j++) {
                Integer randomIndex = getRandomIndex(entries.size());
                PricebookEntry pbe = entries[randomIndex];
                System.assertNotEquals(null, pbe.Id, '⚠️ PricebookEntry doit être inséré');

                Integer qty = Math.max(minQty, Math.mod(Math.abs(Crypto.getRandomInteger()), maxQty + 1));
                items.add(new OrderItem(
                    OrderId = o.Id,
                    PricebookEntryId = pbe.Id,
                    Quantity = qty,
                    UnitPrice = pbe.UnitPrice
                ));
            }
        }
        return items;
    }

    /**
     * Génère des tâches de rappel pour une liste d'accounts.
     */
    public static List<Task> generateTasks(List<Account> accounts, String subject, Integer daysFromNow) {
        List<Task> tasks = new List<Task>();
        for (Account acc : accounts) {
            tasks.add(new Task(
                Subject = subject,
                Status = 'Nouvelle',
                Priority = 'Normal',
                ActivityDate = Date.today().addDays(daysFromNow),
                WhatId = acc.Id
            ));
        }
        return tasks;
    }

    // =============================
    // 🛠️ 2. MÉTHODES "CREATE" (Avec DML)
    // =============================

    public static List<Account> createAccounts(Integer count, String prefix) {
        List<Account> accs = generateAccounts(count, prefix);
        insert accs;
        return accs;
    }

    public static List<Account> createAccounts() {
        return createAccounts(1, 'Client');
    }

    public static List<Contract> createContracts(List<Account> accounts, Date startDate, String status) {
        List<Contract> cons = generateContracts(accounts, startDate, status);
        insert cons;
        return cons;
    }

    public static List<Product2> createProducts(Integer count, String family) {
        List<Product2> products = generateProducts(count, family);
        insert products;
        return products;
    }

    public static List<PricebookEntry> createPricebookEntries(List<Product2> products, Decimal unitPrice) {
        List<PricebookEntry> entries = generatePricebookEntries(products, unitPrice);
        insert entries;
        return entries;
    }

    public static List<Order> createOrders(List<Contract> contracts, Integer ordersPerContract, String status) {
        List<Order> orders = generateOrders(contracts, ordersPerContract, status);
        insert orders;
        return orders;
    }

    public static List<Order> createOrders(List<Contract> contracts) {
        return createOrders(contracts, 1, 'Draft');
    }

    public static List<OrderItem> createOrderItems(List<Order> orders, List<PricebookEntry> entries, Integer itemsPerOrder, Integer minQty, Integer maxQty) {
        List<OrderItem> items = generateOrderItems(orders, entries, itemsPerOrder, minQty, maxQty);
        insert items;
        return items;
    }

    public static List<Task> createTasks(List<Account> accounts, String subject, Integer daysFromNow) {
        List<Task> tasks = generateTasks(accounts, subject, daysFromNow);
        insert tasks;
        return tasks;
    }

    // =============================
    // 👤 3. UTILISATEUR DE TEST
    // =============================

    /**
     * Crée un utilisateur de test avec ou sans rôle.
     */
    public static User createTestUser(String aliasPrefix, Boolean withRole) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User u = new User(
            Username = aliasPrefix + DateTime.now().getTime() + '@test.com',
            Alias = aliasPrefix.substring(0, Math.min(8, aliasPrefix.length())),
            LastName = aliasPrefix + '_Test',
            Email = aliasPrefix + '@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Europe/Paris',
            ProfileId = p.Id
        );

        if (withRole) {
            List<UserRole> roles = [SELECT Id FROM UserRole LIMIT 1];
            if (!roles.isEmpty()) {
                u.UserRoleId = roles[0].Id;
            } else {
                insert new UserRole(Name = 'Test Role');
                u.UserRoleId = [SELECT Id FROM UserRole WHERE Name = 'Test Role' LIMIT 1].Id;
            }
        }

        insert u;
        return u;
    }

    /**
     * Exécute une méthode en contexte runAs User.
     */
    public static void runAsTestUser(User u, RunnableBlock block) {
        System.runAs(u) {
            block.run();
        }
    }

    // =============================
    // 🧼 4. NETTOYAGE DES DONNÉES TEST
    // =============================

    @isTest
    public static void deleteTestData() {
        delete [SELECT Id FROM Task];
        delete [SELECT Id FROM OrderItem];
        delete [SELECT Id FROM Order];
        delete [SELECT Id FROM Contract];
        delete [SELECT Id FROM Account];
        delete [SELECT Id FROM PricebookEntry WHERE Pricebook2Id = :Test.getStandardPricebookId()];
        delete [SELECT Id FROM Product2];
    }

    // =============================
    // 🎲 5. MÉTHODES UTILITAIRES
    // =============================

    /**
     * Retourne un index aléatoire valide pour une liste.
     */
    private static Integer getRandomIndex(Integer listSize) {
        return Math.mod(Math.abs(Crypto.getRandomInteger()), listSize);
    }

    /**
     * Interface simple pour exécuter des blocs runAs avec User.
     */
    public interface RunnableBlock {
        void run();
    }
}