/**
 * IncidentTrigger
 * Handles incident lifecycle events: auto-notify on insert, validate on update.
 */
trigger IncidentTrigger on Incident__c (before insert, before update, after insert, after update) {

    // ─── Before Insert ────────────────────────────────────────────────────────
    if (Trigger.isBefore && Trigger.isInsert) {
        for (Incident__c inc : Trigger.new) {
            // Default incident date to now if not provided
            if (inc.Incident_Date__c == null) {
                inc.Incident_Date__c = DateTime.now();
            }
            // Default status
            if (String.isBlank(inc.Status__c)) {
                inc.Status__c = 'New';
            }
        }
    }

    // ─── Before Update ────────────────────────────────────────────────────────
    if (Trigger.isBefore && Trigger.isUpdate) {
        for (Incident__c inc : Trigger.new) {
            Incident__c oldInc = Trigger.oldMap.get(inc.Id);

            // Capture resolution time when marked Resolved
            if (inc.Status__c == 'Resolved' && oldInc.Status__c != 'Resolved') {
                if (inc.Incident_Date__c != null && inc.Resolution_Time__c == null) {
                    Long diffMs = DateTime.now().getTime() - inc.Incident_Date__c.getTime();
                    inc.Resolution_Time__c = diffMs / 60000; // Convert to minutes
                }
            }

            // Prevent re-opening a Closed incident without admin override
            if (oldInc.Status__c == 'Closed' && inc.Status__c != 'Closed') {
                if (!FeatureManagement.checkPermission('Reopen_Closed_Incidents')) {
                    inc.Status__c.addError(
                        'Closed incidents cannot be reopened. Contact your administrator.'
                    );
                }
            }
        }
    }

    // ─── After Insert ─────────────────────────────────────────────────────────
    if (Trigger.isAfter && Trigger.isInsert) {
        // Collect critical incidents for immediate alerts
        List<Incident__c> criticalIncidents = new List<Incident__c>();
        for (Incident__c inc : Trigger.new) {
            if (inc.Severity__c == 'Critical') {
                criticalIncidents.add(inc);
            }
        }

        if (!criticalIncidents.isEmpty()) {
            for (Incident__c inc : criticalIncidents) {
                NotificationService.sendEscalationAlert(inc);
            }
        }
    }

    // ─── After Update ─────────────────────────────────────────────────────────
    if (Trigger.isAfter && Trigger.isUpdate) {
        List<Incident__c> newlyEscalated   = new List<Incident__c>();
        List<Incident__c> newlyResolved    = new List<Incident__c>();

        for (Incident__c inc : Trigger.new) {
            Incident__c oldInc = Trigger.oldMap.get(inc.Id);

            if (inc.Status__c == 'Escalated' && oldInc.Status__c != 'Escalated') {
                newlyEscalated.add(inc);
            }

            if (inc.Status__c == 'Resolved' && oldInc.Status__c != 'Resolved') {
                newlyResolved.add(inc);
            }
        }

        for (Incident__c inc : newlyEscalated) {
            NotificationService.sendEscalationAlert(inc);
        }

        for (Incident__c inc : newlyResolved) {
            NotificationService.sendResolutionConfirmation(inc);
        }
    }
}
