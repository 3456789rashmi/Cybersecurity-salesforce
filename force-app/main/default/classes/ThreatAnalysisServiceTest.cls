/**
 * ThreatAnalysisServiceTest
 * Test class for ThreatAnalysisService AI severity prediction engine.
 */
@isTest
private class ThreatAnalysisServiceTest {

    @isTest
    static void testPredictSeverityRansomware() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Ransomware', '45.33.32.10');
        Test.stopTest();

        System.assert(
            severity == 'Critical' || severity == 'High',
            'Ransomware from high-risk IP should be High or Critical, got: ' + severity
        );
    }

    @isTest
    static void testPredictSeverityBruteForce() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Brute Force', '8.8.8.8');
        Test.stopTest();

        System.assert(
            severity == 'Low' || severity == 'Medium',
            'Brute Force should be Low or Medium, got: ' + severity
        );
    }

    @isTest
    static void testPredictSeverityUnknownType() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Unknown', '1.2.3.4');
        Test.stopTest();

        System.assertNotEquals(null, severity);
        System.assert(
            new List<String>{'Low','Medium','High','Critical'}.contains(severity),
            'Should return valid severity level'
        );
    }

    @isTest
    static void testPredictSeverityBlankIP() {
        Test.startTest();
        String severity = ThreatAnalysisService.predictSeverity('Phishing', '');
        Test.stopTest();

        System.assertNotEquals(null, severity);
    }

    @isTest
    static void testGetRecommendationsRansomware() {
        Test.startTest();
        List<String> recs = ThreatAnalysisService.getRecommendations('Ransomware', 'Critical');
        Test.stopTest();

        System.assert(recs.size() > 0, 'Should return recommendations');
        Boolean hasRelevantRec = false;
        for (String rec : recs) {
            if (rec.containsIgnoreCase('ransom') || rec.containsIgnoreCase('network') || rec.containsIgnoreCase('backup')) {
                hasRelevantRec = true;
                break;
            }
        }
        System.assert(hasRelevantRec, 'Should contain ransomware-specific recommendations');
    }

    @isTest
    static void testGetRecommendationsDDoS() {
        Test.startTest();
        List<String> recs = ThreatAnalysisService.getRecommendations('DDoS', 'High');
        Test.stopTest();

        System.assert(recs.size() > 0);
    }

    @isTest
    static void testGetRecommendationsLowSeverity() {
        Test.startTest();
        List<String> recs = ThreatAnalysisService.getRecommendations('Phishing', 'Low');
        Test.stopTest();

        System.assert(recs.size() > 0);
    }

    @isTest
    static void testRescoreOpenIncidents() {
        // Create incidents with threat logs
        Incident__c inc = new Incident__c(
            Name        = 'Rescore Test',
            Severity__c = 'Low',
            Status__c   = 'New'
        );
        insert inc;

        Threat_Log__c log = new Threat_Log__c(
            Threat_Name__c   = 'Test Threat',
            Threat_Type__c   = 'Ransomware',
            Source_IP__c     = '45.33.32.10',
            Incident__c      = inc.Id,
            Threat_Level__c  = 'High'
        );
        insert log;

        Test.startTest();
        Integer updatedCount = ThreatAnalysisService.rescoreOpenIncidents();
        Test.stopTest();

        // The rescore should have updated severity
        Incident__c updated = [SELECT Severity__c FROM Incident__c WHERE Id = :inc.Id];
        System.assert(
            updated.Severity__c == 'High' || updated.Severity__c == 'Critical',
            'Ransomware should be rescored to High or Critical'
        );
    }

    @isTest
    static void testAllThreatTypes() {
        List<String> threatTypes = new List<String>{
            'Malware','Ransomware','Phishing','DDoS','SQL Injection',
            'XSS','Zero Day','Insider Threat','Data Exfiltration',
            'Brute Force','Social Engineering'
        };

        Test.startTest();
        for (String threatType : threatTypes) {
            String severity = ThreatAnalysisService.predictSeverity(threatType, '10.0.0.1');
            System.assertNotEquals(null, severity, 'Severity should not be null for: ' + threatType);
        }
        Test.stopTest();
    }
}
