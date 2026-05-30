/**
 * DashboardController
 * Provides aggregated analytics data for the SOC dashboard LWC.
 */
public with sharing class DashboardController {

    /**
     * Returns total incident counts grouped by severity.
     * Used for pie/donut charts.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getIncidentsBySeverity() {
        List<Map<String, Object>> chartData = new List<Map<String, Object>>();

        AggregateResult[] results = [
            SELECT Severity__c label, COUNT(Id) value
            FROM Incident__c
            GROUP BY Severity__c
            ORDER BY COUNT(Id) DESC
        ];

        for (AggregateResult ar : results) {
            chartData.add(new Map<String, Object>{
                'label' => ar.get('label'),
                'value' => ar.get('value')
            });
        }

        return chartData;
    }

    /**
     * Returns incident counts grouped by status.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getIncidentsByStatus() {
        List<Map<String, Object>> chartData = new List<Map<String, Object>>();

        AggregateResult[] results = [
            SELECT Status__c label, COUNT(Id) value
            FROM Incident__c
            GROUP BY Status__c
        ];

        for (AggregateResult ar : results) {
            chartData.add(new Map<String, Object>{
                'label' => ar.get('label'),
                'value' => ar.get('value')
            });
        }

        return chartData;
    }

    /**
     * Returns monthly incident trend for the past 6 months.
     * Used for line/bar trend charts.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMonthlyTrend() {
        List<Map<String, Object>> trend = new List<Map<String, Object>>();

        AggregateResult[] results = [
            SELECT CALENDAR_MONTH(CreatedDate) month,
                   CALENDAR_YEAR(CreatedDate) year,
                   COUNT(Id) cnt
            FROM Incident__c
            WHERE CreatedDate = LAST_N_MONTHS:6
            GROUP BY CALENDAR_MONTH(CreatedDate), CALENDAR_YEAR(CreatedDate)
            ORDER BY CALENDAR_YEAR(CreatedDate), CALENDAR_MONTH(CreatedDate)
        ];

        for (AggregateResult ar : results) {
            Integer month = (Integer) ar.get('month');
            Integer year  = (Integer) ar.get('year');
            trend.add(new Map<String, Object>{
                'label' => getMonthName(month) + ' ' + year,
                'value' => ar.get('cnt')
            });
        }

        return trend;
    }

    /**
     * Returns top 5 analysts by resolved cases count.
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getTopAnalysts() {
        List<Map<String, Object>> analysts = new List<Map<String, Object>>();

        AggregateResult[] results = [
            SELECT Assigned_Analyst__r.Name analyst, COUNT(Id) cnt
            FROM Incident__c
            WHERE Status__c = 'Resolved'
              AND Assigned_Analyst__c != null
            GROUP BY Assigned_Analyst__r.Name
            ORDER BY COUNT(Id) DESC
            LIMIT 5
        ];

        for (AggregateResult ar : results) {
            analysts.add(new Map<String, Object>{
                'name'     => ar.get('analyst'),
                'resolved' => ar.get('cnt')
            });
        }

        return analysts;
    }

    /**
     * Returns overall SOC KPI metrics summary.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getKPISummary() {
        Integer totalIncidents   = [SELECT COUNT() FROM Incident__c];
        Integer openIncidents    = [SELECT COUNT() FROM Incident__c WHERE Status__c IN ('New','In Progress')];
        Integer criticalCount    = [SELECT COUNT() FROM Incident__c WHERE Severity__c = 'Critical' AND Status__c != 'Closed'];
        Integer resolvedToday    = [SELECT COUNT() FROM Incident__c WHERE Status__c = 'Resolved' AND CreatedDate = TODAY];

        AggregateResult avgResult = [
            SELECT AVG(Resolution_Time__c) avgTime
            FROM Incident__c
            WHERE Status__c = 'Resolved'
              AND Resolution_Time__c != null
        ];
        Decimal avgResolutionTime = (Decimal) avgResult.get('avgTime');

        return new Map<String, Object>{
            'totalIncidents'    => totalIncidents,
            'openIncidents'     => openIncidents,
            'criticalActive'    => criticalCount,
            'resolvedToday'     => resolvedToday,
            'avgResolutionMins' => avgResolutionTime != null ? avgResolutionTime.setScale(1) : 0
        };
    }

    /**
     * Returns analyst performance records for the leaderboard.
     */
    @AuraEnabled(cacheable=true)
    public static List<Analyst_Performance__c> getAnalystPerformance() {
        return [
            SELECT Id, Analyst_Name__r.Name, Cases_Resolved__c,
                   Average_Response_Time__c, SLA_Compliance__c
            FROM Analyst_Performance__c
            ORDER BY Cases_Resolved__c DESC
            LIMIT 20
        ];
    }

    // ─── Private Helpers ─────────────────────────────────────────────────────

    private static String getMonthName(Integer month) {
        String[] months = new String[]{
            'Jan','Feb','Mar','Apr','May','Jun',
            'Jul','Aug','Sep','Oct','Nov','Dec'
        };
        return (month >= 1 && month <= 12) ? months[month - 1] : 'Unknown';
    }
}
