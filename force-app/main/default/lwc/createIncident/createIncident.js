import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import createIncident       from '@salesforce/apex/IncidentController.createIncident';
import getRecommendations   from '@salesforce/apex/ThreatAnalysisService.getRecommendations';
import predictSeverity      from '@salesforce/apex/ThreatAnalysisService.predictSeverity';

const THREAT_OPTIONS = [
    { label: 'Malware',            value: 'Malware'            },
    { label: 'Ransomware',         value: 'Ransomware'         },
    { label: 'Phishing',           value: 'Phishing'           },
    { label: 'DDoS',               value: 'DDoS'               },
    { label: 'SQL Injection',      value: 'SQL Injection'       },
    { label: 'XSS',                value: 'XSS'                },
    { label: 'Zero Day',           value: 'Zero Day'           },
    { label: 'Insider Threat',     value: 'Insider Threat'     },
    { label: 'Data Exfiltration',  value: 'Data Exfiltration'  },
    { label: 'Brute Force',        value: 'Brute Force'        },
    { label: 'Social Engineering', value: 'Social Engineering' },
    { label: 'Unknown',            value: 'Unknown'            }
];

export default class CreateIncident extends LightningElement {
    @track incidentName       = '';
    @track threatType         = '';
    @track sourceIP           = '';
    @track description        = '';
    @track isLoading          = false;
    @track predictedSeverity  = '';
    @track recommendations    = [];
    @track showSeverityPreview = false;

    threatTypeOptions = THREAT_OPTIONS;

    get isCreateDisabled() {
        return !this.incidentName || !this.threatType || !this.description;
    }

    get hasRecommendations() {
        return this.recommendations && this.recommendations.length > 0;
    }

    get severityBannerClass() {
        const base = 'slds-notify slds-notify_alert slds-m-bottom_medium slds-p-around_small';
        const map = {
            'Critical' : base + ' slds-alert_error',
            'High'     : base + ' slds-theme_error',
            'Medium'   : base + ' slds-theme_warning',
            'Low'      : base + ' slds-theme_success'
        };
        return map[this.predictedSeverity] || base;
    }

    handleNameChange(event)        { this.incidentName  = event.target.value; }
    handleSourceIPChange(event)    { this.sourceIP      = event.target.value; this.updatePrediction(); }
    handleDescriptionChange(event) { this.description   = event.target.value; }

    handleThreatTypeChange(event) {
        this.threatType = event.target.value;
        this.updatePrediction();
        this.loadRecommendations();
    }

    async updatePrediction() {
        if (!this.threatType) return;
        try {
            this.predictedSeverity  = await predictSeverity({ threatType: this.threatType, sourceIP: this.sourceIP || '' });
            this.showSeverityPreview = true;
        } catch (e) {
            // Prediction optional — don't block UI
        }
    }

    async loadRecommendations() {
        if (!this.threatType) return;
        try {
            this.recommendations = await getRecommendations({
                threatType : this.threatType,
                severity   : this.predictedSeverity || 'Medium'
            });
        } catch (e) {
            this.recommendations = [];
        }
    }

    async handleCreate() {
        if (this.isCreateDisabled) return;

        this.isLoading = true;
        try {
            const incident = await createIncident({
                incidentName : this.incidentName,
                description  : this.description,
                threatType   : this.threatType,
                sourceIP     : this.sourceIP
            });

            this.dispatchEvent(new CustomEvent('created', {
                detail: { incidentId: incident.Id, incidentName: incident.Name }
            }));

        } catch (error) {
            this.dispatchEvent(new ShowToastEvent({
                title   : 'Error Creating Incident',
                message : error?.body?.message || 'An error occurred.',
                variant : 'error'
            }));
        } finally {
            this.isLoading = false;
        }
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }
}
