/**
 * APIIntegrationService
 * Handles REST API calls to external security tools:
 *   - VirusTotal (malware / IP reputation)
 *   - Splunk     (log fetching / SIEM)
 *   - IBM QRadar (threat intelligence)
 *
 * Named Credentials must be configured in Setup for each service:
 *   - VirusTotal_NC
 *   - Splunk_NC
 *   - QRadar_NC
 */
public with sharing class APIIntegrationService {

    // ─── VirusTotal Integration ───────────────────────────────────────────────

    /**
     * Check IP reputation against VirusTotal.
     * Returns threat score 0-100 (higher = more malicious).
     */
    @AuraEnabled
    public static Map<String, Object> checkIPReputation(String ipAddress) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:VirusTotal_NC/api/v3/ip_addresses/' + EncodingUtil.urlEncode(ipAddress, 'UTF-8'));
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        HttpResponse res = new Http().send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            Map<String, Object> data = (Map<String, Object>) body.get('data');
            Map<String, Object> attributes = (Map<String, Object>) data.get('attributes');
            Map<String, Object> stats = (Map<String, Object>) attributes.get('last_analysis_stats');

            Integer maliciousCount = (Integer) stats.get('malicious');
            Integer totalEngines   = (Integer) stats.get('harmless')
                + (Integer) stats.get('malicious')
                + (Integer) stats.get('suspicious')
                + (Integer) stats.get('undetected');

            Integer threatScore = totalEngines > 0
                ? (Integer) Math.round((maliciousCount * 100.0) / totalEngines)
                : 0;

            return new Map<String, Object>{
                'ipAddress'      => ipAddress,
                'threatScore'    => threatScore,
                'maliciousCount' => maliciousCount,
                'totalEngines'   => totalEngines,
                'status'         => threatScore >= 50 ? 'MALICIOUS' : threatScore >= 20 ? 'SUSPICIOUS' : 'CLEAN'
            };
        } else {
            throw new AuraHandledException('VirusTotal API error: ' + res.getStatus());
        }
    }

    /**
     * Check file hash against VirusTotal.
     */
    @AuraEnabled
    public static Map<String, Object> checkFileHash(String fileHash) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:VirusTotal_NC/api/v3/files/' + fileHash);
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');

        HttpResponse res = new Http().send(req);

        if (res.getStatusCode() == 200) {
            Map<String, Object> body = (Map<String, Object>) JSON.deserializeUntyped(res.getBody());
            Map<String, Object> data = (Map<String, Object>) body.get('data');
            Map<String, Object> attrs = (Map<String, Object>) data.get('attributes');
            Map<String, Object> stats = (Map<String, Object>) attrs.get('last_analysis_stats');

            return new Map<String, Object>{
                'hash'           => fileHash,
                'maliciousCount' => (Integer) stats.get('malicious'),
                'suspicious'     => (Integer) stats.get('suspicious'),
                'harmless'       => (Integer) stats.get('harmless'),
                'fileName'       => attrs.get('meaningful_name')
            };
        } else {
            throw new AuraHandledException('VirusTotal hash check failed: ' + res.getStatus());
        }
    }

    // ─── Splunk Integration ───────────────────────────────────────────────────

    /**
     * Fetch recent security logs from Splunk SIEM.
     * Returns list of log entries as maps.
     */
    @AuraEnabled
    public static List<Map<String, Object>> fetchSplunkLogs(String searchQuery, Integer maxResults) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Splunk_NC/services/search/jobs/export');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/x-www-form-urlencoded');
        req.setHeader('Accept', 'application/json');

        String query = 'search=' + EncodingUtil.urlEncode(searchQuery, 'UTF-8')
            + '&output_mode=json'
            + '&count=' + maxResults;
        req.setBody(query);

        HttpResponse res = new Http().send(req);
        List<Map<String, Object>> logs = new List<Map<String, Object>>();

        if (res.getStatusCode() == 200) {
            // Splunk returns newline-delimited JSON
            String[] lines = res.getBody().split('\n');
            for (String line : lines) {
                if (String.isNotBlank(line)) {
                    try {
                        Map<String, Object> entry = (Map<String, Object>) JSON.deserializeUntyped(line);
                        Map<String, Object> result = (Map<String, Object>) entry.get('result');
                        if (result != null) {
                            logs.add(result);
                        }
                    } catch (Exception e) {
                        // Skip malformed lines
                    }
                }
            }
        } else {
            throw new AuraHandledException('Splunk API error: ' + res.getStatus());
        }

        return logs;
    }

    /**
     * Push a Salesforce incident to Splunk as a notable event.
     */
    @AuraEnabled
    public static Boolean pushIncidentToSplunk(Id incidentId) {
        Incident__c inc = [
            SELECT Id, Name, Severity__c, Status__c, Incident_ID__c, Description__c
            FROM Incident__c
            WHERE Id = :incidentId
            LIMIT 1
        ];

        Map<String, Object> payload = new Map<String, Object>{
            'event' => new Map<String, Object>{
                'incident_id'  => inc.Incident_ID__c,
                'name'         => inc.Name,
                'severity'     => inc.Severity__c,
                'status'       => inc.Status__c,
                'description'  => inc.Description__c,
                'source'       => 'Salesforce-SOC',
                'timestamp'    => DateTime.now().format('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'')
            }
        };

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Splunk_NC/services/collector/event');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(JSON.serialize(payload));

        HttpResponse res = new Http().send(req);
        return res.getStatusCode() == 200;
    }

    // ─── IBM QRadar Integration ───────────────────────────────────────────────

    /**
     * Fetch offenses (threat alerts) from IBM QRadar.
     */
    @AuraEnabled
    public static List<Map<String, Object>> fetchQRadarOffenses() {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:QRadar_NC/api/siem/offenses?status=OPEN&sort=-start_time&range=0-19');
        req.setMethod('GET');
        req.setHeader('Accept', 'application/json');
        req.setHeader('Version', '14.0');

        HttpResponse res = new Http().send(req);
        List<Map<String, Object>> offenses = new List<Map<String, Object>>();

        if (res.getStatusCode() == 200) {
            List<Object> raw = (List<Object>) JSON.deserializeUntyped(res.getBody());
            for (Object item : raw) {
                offenses.add((Map<String, Object>) item);
            }
        } else {
            throw new AuraHandledException('QRadar API error: ' + res.getStatus());
        }

        return offenses;
    }

    /**
     * Sync QRadar offenses into Salesforce as Incidents (scheduled job).
     */
    @AuraEnabled
    public static Integer syncQRadarToSalesforce() {
        List<Map<String, Object>> offenses = fetchQRadarOffenses();
        List<Incident__c> newIncidents = new List<Incident__c>();

        for (Map<String, Object> offense : offenses) {
            String severity = mapQRadarSeverity((Integer) offense.get('severity'));
            Incident__c inc = new Incident__c();
            inc.Name           = 'QRadar-' + offense.get('id');
            inc.Description__c = (String) offense.get('description');
            inc.Severity__c    = severity;
            inc.Status__c      = 'New';
            inc.Incident_Date__c = DateTime.now();
            newIncidents.add(inc);
        }

        if (!newIncidents.isEmpty()) {
            insert newIncidents;
        }

        return newIncidents.size();
    }

    // ─── Private Helpers ─────────────────────────────────────────────────────

    private static String mapQRadarSeverity(Integer qradarSev) {
        if (qradarSev >= 9)  return 'Critical';
        if (qradarSev >= 7)  return 'High';
        if (qradarSev >= 4)  return 'Medium';
        return 'Low';
    }
}
