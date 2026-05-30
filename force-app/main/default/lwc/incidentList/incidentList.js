import { LightningElement, wire, track } from 'lwc';
import getAllIncidents from '@salesforce/apex/IncidentController.getAllIncidents';

const COLUMNS = [
    { label: 'Incident ID', fieldName: 'Incident_ID__c' },
    { label: 'Name',        fieldName: 'Name'            },
    { label: 'Severity',    fieldName: 'Severity__c'     },
    { label: 'Status',      fieldName: 'Status__c'       },
    { label: 'Date',        fieldName: 'Incident_Date__c', type: 'date' }
];

export default class IncidentList extends LightningElement {
    @track selectedStatus = 'All';
    @track incidents = [];
    columns = COLUMNS;

    statusOptions = [
        { label: 'All',          value: 'All'         },
        { label: 'New',          value: 'New'          },
        { label: 'In Progress',  value: 'In Progress'  },
        { label: 'Escalated',    value: 'Escalated'    },
        { label: 'Resolved',     value: 'Resolved'     },
        { label: 'Closed',       value: 'Closed'       }
    ];

    @wire(getAllIncidents)
    wiredIncidents({ data }) {
        if (data) this.incidents = data;
    }

    get filteredIncidents() {
        if (this.selectedStatus === 'All') return this.incidents;
        return this.incidents.filter(i => i.Status__c === this.selectedStatus);
    }

    handleStatusFilter(event) { this.selectedStatus = event.target.value; }
}
