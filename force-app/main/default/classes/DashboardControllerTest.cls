
@isTest
private class DashboardControllerTest {

    @TestSetup
    static void setup() {
        List<Incident__c> incidents = new List<Incident__c>();
        String[] sevs    = new String[]{ 'Low', 'Medium', 'High', 'Critical' };
        String[] statuses = new String[]{ 'New', 'In Progress', 'Resolved', 'Closed' };

        for (Integer i = 0; i < 12; i++) {
            incidents.add(new Incident__c(
                Name               = 'Dashboard Test ' + i,
                Severity__c        = sevs[Math.mod(i, 4)],
                Status__c          = statuses[Math.mod(i, 4)],
                Incident_Date__c   = DateTime.now().addDays(-i),
                Resolution_Time__c = (Math.mod(i, 4) == 2) ? 30 + i : null
            ));
        }
        insert incidents;

        List<Analyst_Performance__c> perf = new List<Analyst_Performance__c>();
        perf.add(new Analyst_Performance__c(
            Cases_Resolved__c       = 10,
            Average_Response_Time__c = 45.5,
            SLA_Compliance__c       = 95.0
        ));
        insert perf;
    }

    @isTest
    static void testGetIncidentsBySeverity() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getIncidentsBySeverity();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.size() > 0);
        for (Map<String, Object> item : result) {
            System.assert(item.containsKey('label'));
            System.assert(item.containsKey('value'));
        }
    }

    @isTest
    static void testGetIncidentsByStatus() {
        Test.startTest();
        List<Map<String, Object>> result = DashboardController.getIncidentsByStatus();
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.size() > 0);
    }

    @isTest
    static void testGetMonthlyTrend() {
        Test.startTest();
        List<Map<String, Object>> trend = DashboardController.getMonthlyTrend();
        Test.stopTest();

        System.assertNotEquals(null, trend);
    }

    @isTest
    static void testGetTopAnalysts() {
        Test.startTest();
        List<Map<String, Object>> analysts = DashboardController.getTopAnalysts();
        Test.stopTest();

        System.assertNotEquals(null, analysts);
    }

    @isTest
    static void testGetKPISummary() {
        Test.startTest();
        Map<String, Object> kpi = DashboardController.getKPISummary();
        Test.stopTest();

        System.assertNotEquals(null, kpi);
        System.assert(kpi.containsKey('totalIncidents'));
        System.assert(kpi.containsKey('openIncidents'));
        System.assert(kpi.containsKey('criticalActive'));
        System.assert(kpi.containsKey('resolvedToday'));
        System.assert(kpi.containsKey('avgResolutionMins'));
        System.assert((Integer) kpi.get('totalIncidents') >= 12);
    }

    @isTest
    static void testGetAnalystPerformance() {
        Test.startTest();
        List<Analyst_Performance__c> perf = DashboardController.getAnalystPerformance();
        Test.stopTest();

        System.assertNotEquals(null, perf);
        System.assert(perf.size() > 0);
    }
}
