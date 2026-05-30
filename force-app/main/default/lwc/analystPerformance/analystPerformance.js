import { LightningElement, wire, track } from 'lwc';
import getAnalystPerformance from '@salesforce/apex/DashboardController.getAnalystPerformance';

const COLUMNS = [
    { label: 'Analyst Name',        fieldName: 'Analyst_Name__r.Name'       },
    { label: 'Cases Resolved',      fieldName: 'Cases_Resolved__c',       type: 'number' },
    { label: 'Avg Response (mins)', fieldName: 'Average_Response_Time__c', type: 'number' },
    { label: 'SLA Compliance (%)',  fieldName: 'SLA_Compliance__c',        type: 'percent' }
];

export default class AnalystPerformance extends LightningElement {
    @track performance = [];
    columns = COLUMNS;

    @wire(getAnalystPerformance)
    wiredPerf({ data }) {
        if (data) this.performance = data;
    }
}
