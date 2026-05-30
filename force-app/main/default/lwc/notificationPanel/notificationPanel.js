import { LightningElement, wire, track } from 'lwc';
import getAllIncidents from '@salesforce/apex/IncidentController.getAllIncidents';

export default class NotificationPanel extends LightningElement {
    @track recentIncidents = [];

    @wire(getAllIncidents)
    wiredIncidents({ data }) {
        if (data) {
            this.recentIncidents = data
                .filter(i => i.Status__c !== 'Closed')
                .slice(0, 10);
        }
    }

    get criticalCount() {
        return this.recentIncidents.filter(i => i.Severity__c === 'Critical').length;
    }

    get hasCritical() { return this.criticalCount > 0; }
    get hasIncidents() { return this.recentIncidents.length > 0; }
}
