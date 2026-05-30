/**
 * IncidentControllerTest
 * Test class for IncidentController — ensures ≥75% code coverage for deployment.
 */
@isTest
private class IncidentControllerTest {

    @TestSetup
    static void setupTestData() {
        // Create test incidents
        List<Incident__c> incidents = new List<Incident__c>();
        String[] severities = new String[]{ 'Low', 'Medium', 'High', 'Critical' };
        String[] statuses   = new String[]{ 'New', 'In Progress', 'Escalated', 'Resolved' };

        for (Integer i = 0; i < 8; i++) {
            incidents.add(new Incident__c(
                Name             = 'Test Incident ' + i,
                Severity__c      = severities[Math.mod(i, 4)],
                Status__c        = statuses[Math.mod(i, 4)],
                Description__c   = 'Test description ' + i,
                Incident_Date__c = DateTime.now().addDays(-i),
                Resolution_Time__c = (statuses[Math.mod(i, 4)] == 'Resolved') ? 45 : null
            ));
        }
        insert incidents;
    }

    @isTest
    static void testGetAllIncidents() {
        Test.startTest();
        List<Incident__c> result = IncidentController.getAllIncidents();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Should return a list');
        System.assert(result.size() > 0, 'Should return incidents');
    }

    @isTest
    static void testGetIncidentById() {
        Incident__c inc = [SELECT Id FROM Incident__c LIMIT 1];

        Test.startTest();
        Incident__c result = IncidentController.getIncidentById(inc.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(inc.Id, result.Id);
    }

    @isTest
    static void testCreateIncident() {
        Test.startTest();
        Incident__c created = IncidentController.createIncident(
            'SQL Injection Attack',
            'Detected SQL injection attempt on login endpoint',
            'SQL Injection',
            '192.168.100.50'
        );
        Test.stopTest();

        System.assertNotEquals(null, created);
        System.assertNotEquals(null, created.Severity__c, 'Severity should be predicted');
        System.assertEquals('New', created.Status__c);
    }

    @isTest
    static void testUpdateIncidentStatus() {
        Incident__c inc = [SELECT Id, Status__c FROM Incident__c WHERE Status__c = 'New' LIMIT 1];

        Test.startTest();
        Incident__c updated = IncidentController.updateIncidentStatus(inc.Id, 'In Progress');
        Test.stopTest();

        System.assertEquals('In Progress', updated.Status__c);
    }

    @isTest
    static void testUpdateIncidentStatusToResolved() {
        Incident__c inc = [SELECT Id FROM Incident__c WHERE Status__c = 'In Progress' LIMIT 1];

        Test.startTest();
        Incident__c updated = IncidentController.updateIncidentStatus(inc.Id, 'Resolved');
        Test.stopTest();

        System.assertEquals('Resolved', updated.Status__c);
        System.assertNotEquals(null, updated.Resolution_Time__c);
    }

    @isTest
    static void testGetIncidentsByStatus() {
        Test.startTest();
        List<Incident__c> result = IncidentController.getIncidentsByStatus('New');
        Test.stopTest();

        for (Incident__c inc : result) {
            System.assertEquals('New', inc.Status__c);
        }
    }

    @isTest
    static void testGetSeveritySummary() {
        Test.startTest();
        Map<String, Integer> summary = IncidentController.getSeveritySummary();
        Test.stopTest();

        System.assertNotEquals(null, summary);
        System.assert(summary.containsKey('Critical'));
        System.assert(summary.containsKey('High'));
    }

    @isTest
    static void testDeleteClosedIncident() {
        Incident__c inc = new Incident__c(
            Name        = 'To Delete',
            Severity__c = 'Low',
            Status__c   = 'Closed'
        );
        insert inc;

        Test.startTest();
        IncidentController.deleteIncident(inc.Id);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM Incident__c WHERE Id = :inc.Id];
        System.assertEquals(0, count);
    }

    @isTest
    static void testDeleteNonClosedIncidentThrows() {
        Incident__c inc = [SELECT Id FROM Incident__c WHERE Status__c = 'New' LIMIT 1];

        Test.startTest();
        try {
            IncidentController.deleteIncident(inc.Id);
            System.assert(false, 'Should have thrown AuraHandledException');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Closed'), 'Error message should mention Closed');
        }
        Test.stopTest();
    }
}
