import { LightningElement, track, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getAllIncidents from '@salesforce/apex/IncidentController.getAllIncidents';
import getKPISummary   from '@salesforce/apex/DashboardController.getKPISummary';

const COLUMNS = [
    { label: 'Incident ID',  fieldName: 'Incident_ID__c',              sortable: true },
    { label: 'Name',         fieldName: 'Name',                         sortable: true },
    {
        label: 'Severity', fieldName: 'Severity__c', sortable: true,
        cellAttributes: {
            class: { fieldName: 'severityClass' }
        }
    },
    { label: 'Status',       fieldName: 'Status__c',                    sortable: true },
    { label: 'Analyst',      fieldName: 'Assigned_Analyst_Name__c',     sortable: true },
    {
        label: 'Date', fieldName: 'Incident_Date__c', type: 'date',
        typeAttributes: { year: 'numeric', month: 'short', day: '2-digit',
                          hour: '2-digit', minute: '2-digit' },
        sortable: true
    },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: 'View',     name: 'view'     },
                { label: 'Escalate', name: 'escalate' },
                { label: 'Resolve',  name: 'resolve'  }
            ]
        }
    }
];

export default class IncidentDashboard extends LightningElement {
    @track incidents       = [];
    @track kpi             = {};
    @track isLoading       = false;
    @track hasError        = false;
    @track errorMessage    = '';
    @track showCreateModal = false;
    @track sortBy          = 'Incident_Date__c';
    @track sortDirection   = 'desc';

    columns = COLUMNS;
    _wiredIncidentsResult;

    @wire(getAllIncidents)
    wiredIncidents(result) {
        this._wiredIncidentsResult = result;
        if (result.data) {
            this.incidents = result.data.map(inc => ({
                ...inc,
                Assigned_Analyst_Name__c : inc.Assigned_Analyst__r?.Name || 'Unassigned',
                severityClass : this.getSeverityClass(inc.Severity__c)
            }));
            this.hasError = false;
        } else if (result.error) {
            this.handleError(result.error);
        }
    }

    @wire(getKPISummary)
    wiredKPI({ data, error }) {
        if (data)  this.kpi = data;
        if (error) this.handleError(error);
    }

    handleSort(event) {
        this.sortBy        = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData();
    }

    sortData() {
        const data       = [...this.incidents];
        const key        = this.sortBy;
        const isReversed = this.sortDirection === 'asc' ? 1 : -1;

        data.sort((a, b) => {
            const valA = a[key] || '';
            const valB = b[key] || '';
            return isReversed * ((valA > valB) ? 1 : (valA < valB) ? -1 : 0);
        });

        this.incidents = data;
    }

    handleRowAction(event) {
        const action = event.detail.action.name;
        const row    = event.detail.row;

        if (action === 'view') {
            this.navigateToRecord(row.Id);
        } else if (action === 'escalate') {
            this.escalateIncident(row.Id);
        } else if (action === 'resolve') {
            this.resolveIncident(row.Id);
        }
    }

    navigateToRecord(recordId) {
        const navEvt = new CustomEvent('navigate', { detail: { recordId } });
        this.dispatchEvent(navEvt);
    }

    escalateIncident(recordId) {
        this.dispatchEvent(new CustomEvent('escalate', { detail: { recordId } }));
    }

    resolveIncident(recordId) {
        this.dispatchEvent(new CustomEvent('resolve', { detail: { recordId } }));
    }

    openCreateModal()  { this.showCreateModal = true;  }
    closeCreateModal() { this.showCreateModal = false; }

    handleIncidentCreated(event) {
        this.showCreateModal = false;
        this.refreshData();
        this.dispatchEvent(new ShowToastEvent({
            title   : 'Success',
            message : 'Incident ' + event.detail.incidentName + ' created successfully.',
            variant : 'success'
        }));
    }

    refreshData() {
        refreshApex(this._wiredIncidentsResult);
    }

    handleError(error) {
        this.hasError     = true;
        this.errorMessage = error?.body?.message || error?.message || 'An unexpected error occurred.';
    }

    getSeverityClass(severity) {
        const map = {
            'Critical' : 'slds-text-color_error slds-text-font_monospace',
            'High'     : 'slds-text-color_destructive',
            'Medium'   : 'slds-text-color_warning',
            'Low'      : 'slds-text-color_success'
        };
        return map[severity] || '';
    }
}
