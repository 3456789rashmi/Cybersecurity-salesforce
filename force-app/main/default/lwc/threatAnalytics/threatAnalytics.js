import { LightningElement, wire, track } from 'lwc';
import getIncidentsBySeverity from '@salesforce/apex/DashboardController.getIncidentsBySeverity';
import getIncidentsByStatus   from '@salesforce/apex/DashboardController.getIncidentsByStatus';

export default class ThreatAnalytics extends LightningElement {
    @track severityData = [];
    @track statusData   = [];
    @track isLoading    = true;

    @wire(getIncidentsBySeverity)
    wiredSeverity({ data }) {
        if (data) { this.severityData = data; this.isLoading = false; }
    }

    @wire(getIncidentsByStatus)
    wiredStatus({ data }) {
        if (data) this.statusData = data;
    }
}
