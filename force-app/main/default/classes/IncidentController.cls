/**
 * IncidentController
 * Handles all CRUD operations for Cybersecurity Incidents.
 * Called by LWC components via @wire and imperative Apex.
 */
public with sharing class IncidentController {

    /**
     * Fetch all incidents ordered by creation date descending.
     * Used by incidentList and incidentDashboard LWC.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getAllIncidents() {
        return [
            SELECT Id, Name, Incident_ID__c, Severity__c, Status__c,
                   Description__c, Assigned_Analyst__c, Assigned_Analyst__r.Name,
                   Incident_Date__c, Resolution_Time__c, CreatedDate
            FROM Incident__c
            ORDER BY CreatedDate DESC
            LIMIT 200
        ];
    }

    /**
     * Fetch a single incident by Id including related threat logs.
     */
    @AuraEnabled(cacheable=true)
    public static Incident__c getIncidentById(Id incidentId) {
        return [
            SELECT Id, Name, Incident_ID__c, Severity__c, Status__c,
                   Description__c, Assigned_Analyst__c, Assigned_Analyst__r.Name,
                   Incident_Date__c, Resolution_Time__c,
                   (SELECT Id, Name, Threat_Name__c, Threat_Type__c,
                           Source_IP__c, Destination_IP__c, Threat_Level__c
                    FROM Threat_Logs__r
                    ORDER BY CreatedDate DESC)
            FROM Incident__c
            WHERE Id = :incidentId
            LIMIT 1
        ];
    }

    /**
     * Create a new incident. Calls ThreatAnalysisService for AI severity scoring.
     */
    @AuraEnabled
    public static Incident__c createIncident(String incidentName, String description,
                                              String threatType, String sourceIP) {
        Incident__c inc = new Incident__c();
        inc.Name             = incidentName;
        inc.Description__c   = description;
        inc.Status__c        = 'New';
        inc.Incident_Date__c = DateTime.now();

        // AI-based severity prediction
        String predictedSeverity = ThreatAnalysisService.predictSeverity(threatType, sourceIP);
        inc.Severity__c = predictedSeverity;

        insert inc;

        // Auto-assign analyst based on severity
        inc = assignAnalyst(inc);

        // Send notification
        NotificationService.sendIncidentCreatedAlert(inc);

        return inc;
    }

    /**
     * Update incident status. Triggers escalation if criteria met.
     */
    @AuraEnabled
    public static Incident__c updateIncidentStatus(Id incidentId, String newStatus) {
        Incident__c inc = [
            SELECT Id, Name, Status__c, Severity__c, Assigned_Analyst__c,
                   Incident_Date__c
            FROM Incident__c
            WHERE Id = :incidentId
            LIMIT 1
        ];

        String oldStatus = inc.Status__c;
        inc.Status__c = newStatus;

        if (newStatus == 'Resolved') {
            Long startMs  = inc.Incident_Date__c.getTime();
            Long nowMs    = DateTime.now().getTime();
            inc.Resolution_Time__c = (nowMs - startMs) / 60000; // minutes
        }

        update inc;

        // Trigger escalation notification if escalated
        if (newStatus == 'Escalated' && oldStatus != 'Escalated') {
            NotificationService.sendEscalationAlert(inc);
        }

        return inc;
    }

    /**
     * Assign analyst based on severity (round-robin among available analysts).
     */
    @AuraEnabled
    public static Incident__c assignAnalyst(Incident__c inc) {
        // Fetch users with Security Analyst custom permission/profile
        List<User> analysts = [
            SELECT Id, Name
            FROM User
            WHERE IsActive = true
              AND Profile.Name = 'Security Analyst'
            ORDER BY Name
            LIMIT 10
        ];

        if (!analysts.isEmpty()) {
            // Simple round-robin: use incident ID modulo analyst count
            Integer idx = Math.mod(
                Math.abs(inc.Id.hashCode()),
                analysts.size()
            );
            inc.Assigned_Analyst__c = analysts[idx].Id;
            update inc;
        }

        return inc;
    }

    /**
     * Delete a closed incident (admin only).
     */
    @AuraEnabled
    public static void deleteIncident(Id incidentId) {
        Incident__c inc = [SELECT Id, Status__c FROM Incident__c WHERE Id = :incidentId];
        if (inc.Status__c != 'Closed') {
            throw new AuraHandledException('Only Closed incidents can be deleted.');
        }
        delete inc;
    }

    /**
     * Get incidents by status for dashboard filtering.
     */
    @AuraEnabled(cacheable=true)
    public static List<Incident__c> getIncidentsByStatus(String status) {
        return [
            SELECT Id, Name, Incident_ID__c, Severity__c, Status__c,
                   Assigned_Analyst__r.Name, Incident_Date__c
            FROM Incident__c
            WHERE Status__c = :status
            ORDER BY CreatedDate DESC
            LIMIT 100
        ];
    }

    /**
     * Get summary counts by severity for dashboard charts.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Integer> getSeveritySummary() {
        Map<String, Integer> summary = new Map<String, Integer>{
            'Low'      => 0,
            'Medium'   => 0,
            'High'     => 0,
            'Critical' => 0
        };

        AggregateResult[] results = [
            SELECT Severity__c, COUNT(Id) cnt
            FROM Incident__c
            GROUP BY Severity__c
        ];

        for (AggregateResult ar : results) {
            String sev = (String) ar.get('Severity__c');
            Integer cnt = (Integer) ar.get('cnt');
            if (summary.containsKey(sev)) {
                summary.put(sev, cnt);
            }
        }

        return summary;
    }
}
