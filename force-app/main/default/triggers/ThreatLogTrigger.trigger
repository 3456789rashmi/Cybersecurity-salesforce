/**
 * ThreatLogTrigger
 * Auto-predict severity when a new Threat Log is attached to an Incident.
 */
trigger ThreatLogTrigger on Threat_Log__c (after insert) {

    if (Trigger.isAfter && Trigger.isInsert) {
        Set<Id> incidentIds = new Set<Id>();

        for (Threat_Log__c log : Trigger.new) {
            if (log.Incident__c != null) {
                incidentIds.add(log.Incident__c);
            }
        }

        if (incidentIds.isEmpty()) return;

        List<Incident__c> incidentsToUpdate = new List<Incident__c>();
        Map<Id, Threat_Log__c> latestLogByIncident = new Map<Id, Threat_Log__c>();

        for (Threat_Log__c log : Trigger.new) {
            latestLogByIncident.put(log.Incident__c, log);
        }

        for (Id incId : incidentIds) {
            Threat_Log__c log = latestLogByIncident.get(incId);
            String predictedSeverity = ThreatAnalysisService.predictSeverity(
                log.Threat_Type__c,
                log.Source_IP__c
            );
            incidentsToUpdate.add(new Incident__c(
                Id         = incId,
                Severity__c = predictedSeverity
            ));
        }

        update incidentsToUpdate;
    }
}
