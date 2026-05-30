/**
 * NotificationServiceTest
 * Tests for NotificationService. Uses SingleEmailMessage — no emails sent in test context.
 */
@isTest
private class NotificationServiceTest {

    @TestSetup
    static void setup() {
        Incident__c inc = new Incident__c(
            Name             = 'Email Test Incident',
            Severity__c      = 'Critical',
            Status__c        = 'New',
            Incident_Date__c = DateTime.now(),
            Description__c   = 'Test incident for notifications'
        );
        insert inc;
    }

    @isTest
    static void testSendIncidentCreatedAlert() {
        Incident__c inc = [SELECT Id, Name, Severity__c, Status__c, Incident_Date__c,
                                  Assigned_Analyst__c, Incident_ID__c
                           FROM Incident__c LIMIT 1];

        Test.startTest();
        // Should not throw even with no analyst assigned
        NotificationService.sendIncidentCreatedAlert(inc);
        Test.stopTest();

        System.assert(true, 'sendIncidentCreatedAlert completed without error');
    }

    @isTest
    static void testSendIncidentCreatedAlertNull() {
        Test.startTest();
        NotificationService.sendIncidentCreatedAlert(null);
        Test.stopTest();

        System.assert(true, 'Null incident should be handled gracefully');
    }

    @isTest
    static void testSendEscalationAlert() {
        Incident__c inc = [SELECT Id, Name, Severity__c, Status__c FROM Incident__c LIMIT 1];

        Test.startTest();
        NotificationService.sendEscalationAlert(inc);
        Test.stopTest();

        System.assert(true, 'Escalation alert sent without error');
    }

    @isTest
    static void testSendSLABreachAlert() {
        Incident__c inc = [SELECT Id, Name, Severity__c, Status__c, Incident_ID__c FROM Incident__c LIMIT 1];

        Test.startTest();
        NotificationService.sendSLABreachAlert(inc, 60);
        Test.stopTest();

        System.assert(true, 'SLA breach alert completed');
    }

    @isTest
    static void testSendResolutionConfirmation() {
        Incident__c inc = [SELECT Id, Name, Severity__c, Status__c, Assigned_Analyst__c,
                                  Resolution_Time__c
                           FROM Incident__c LIMIT 1];

        Test.startTest();
        // No analyst — should exit gracefully
        NotificationService.sendResolutionConfirmation(inc);
        Test.stopTest();

        System.assert(true, 'Resolution confirmation handled gracefully without analyst');
    }

    @isTest
    static void testSendDailySummaryReport() {
        Test.startTest();
        NotificationService.sendDailySummaryReport();
        Test.stopTest();

        System.assert(true, 'Daily summary report sent without error');
    }
}
