/**
 * ThreatAnalysisService
 * AI-based threat severity prediction engine.
 * Scores threats based on type, IP reputation, and historical patterns.
 */
public with sharing class ThreatAnalysisService {

    // Threat type base scores (1-5 scale)
    private static final Map<String, Integer> THREAT_SCORES = new Map<String, Integer>{
        'Malware'            => 4,
        'Ransomware'         => 5,
        'Phishing'           => 3,
        'DDoS'               => 4,
        'SQL Injection'      => 4,
        'XSS'                => 3,
        'Zero Day'           => 5,
        'Insider Threat'     => 4,
        'Data Exfiltration'  => 5,
        'Brute Force'        => 2,
        'Social Engineering' => 3,
        'Unknown'            => 3
    };

    // Known malicious IP ranges (simplified for demo)
    private static final Set<String> HIGH_RISK_IP_PREFIXES = new Set<String>{
        '192.168.100', '10.0.0', '172.16.0', '45.33.32', '198.51.100'
    };

    /**
     * Main severity prediction method.
     * Returns: Low | Medium | High | Critical
     */
    @AuraEnabled
    public static String predictSeverity(String threatType, String sourceIP) {
        Integer score = 0;

        // Factor 1: Threat type score (weight: 50%)
        Integer typeScore = THREAT_SCORES.containsKey(threatType)
            ? THREAT_SCORES.get(threatType)
            : THREAT_SCORES.get('Unknown');
        score += typeScore * 2; // max 10 points

        // Factor 2: IP reputation (weight: 30%)
        score += scoreIPReputation(sourceIP) * 1; // max 5 points (x1 weight)

        // Factor 3: Historical frequency (weight: 20%)
        score += scoreHistoricalFrequency(threatType); // max 4 points

        // Map total score to severity label (max 19 points)
        return mapScoreToSeverity(score);
    }

    /**
     * Predict severity for a full Threat_Log__c record.
     */
    @AuraEnabled
    public static String predictSeverityFromThreatLog(Id threatLogId) {
        Threat_Log__c log = [
            SELECT Id, Threat_Type__c, Source_IP__c
            FROM Threat_Log__c
            WHERE Id = :threatLogId
            LIMIT 1
        ];
        return predictSeverity(log.Threat_Type__c, log.Source_IP__c);
    }

    /**
     * Batch re-score all open incidents.
     */
    @AuraEnabled
    public static Integer rescoreOpenIncidents() {
        List<Incident__c> openIncidents = [
            SELECT Id, Severity__c,
                   (SELECT Threat_Type__c, Source_IP__c
                    FROM Threat_Logs__r
                    ORDER BY CreatedDate DESC
                    LIMIT 1)
            FROM Incident__c
            WHERE Status__c IN ('New', 'In Progress')
        ];

        List<Incident__c> toUpdate = new List<Incident__c>();
        for (Incident__c inc : openIncidents) {
            if (!inc.Threat_Logs__r.isEmpty()) {
                Threat_Log__c latestLog = inc.Threat_Logs__r[0];
                String newSeverity = predictSeverity(
                    latestLog.Threat_Type__c,
                    latestLog.Source_IP__c
                );
                if (inc.Severity__c != newSeverity) {
                    inc.Severity__c = newSeverity;
                    toUpdate.add(inc);
                }
            }
        }

        if (!toUpdate.isEmpty()) {
            update toUpdate;
        }

        return toUpdate.size();
    }

    /**
     * Get recommendations based on threat type and severity.
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getRecommendations(String threatType, String severity) {
        List<String> recommendations = new List<String>();

        if (severity == 'Critical' || severity == 'High') {
            recommendations.add('Isolate affected systems immediately');
            recommendations.add('Notify CISO and incident response team');
            recommendations.add('Preserve forensic evidence');
        }

        if (threatType == 'Ransomware') {
            recommendations.add('Disconnect from network immediately');
            recommendations.add('Do NOT pay the ransom');
            recommendations.add('Restore from verified clean backups');
            recommendations.add('Report to law enforcement (FBI IC3)');
        } else if (threatType == 'Phishing') {
            recommendations.add('Reset compromised credentials');
            recommendations.add('Enable MFA on all accounts');
            recommendations.add('Block malicious sender domain');
            recommendations.add('Alert all employees about the phishing campaign');
        } else if (threatType == 'DDoS') {
            recommendations.add('Enable DDoS protection (Cloudflare / AWS Shield)');
            recommendations.add('Block attacking IP ranges at firewall');
            recommendations.add('Contact ISP for upstream filtering');
        } else if (threatType == 'SQL Injection') {
            recommendations.add('Take vulnerable application offline');
            recommendations.add('Apply parameterized queries / prepared statements');
            recommendations.add('Audit database access logs');
        } else if (threatType == 'Data Exfiltration') {
            recommendations.add('Block outbound connections to suspicious IPs');
            recommendations.add('Identify and revoke compromised credentials');
            recommendations.add('Assess and notify affected data subjects per GDPR/CCPA');
        }

        if (severity == 'Low' || severity == 'Medium') {
            recommendations.add('Monitor closely for 24-48 hours');
            recommendations.add('Update threat signatures and IDS rules');
        }

        return recommendations;
    }

    // ─── Private Helpers ──────────────────────────────────────────────────────

    private static Integer scoreIPReputation(String sourceIP) {
        if (String.isBlank(sourceIP)) return 2; // unknown = moderate risk

        for (String prefix : HIGH_RISK_IP_PREFIXES) {
            if (sourceIP.startsWith(prefix)) return 5; // high risk
        }

        // Simple heuristic: check if IP is private/internal
        if (sourceIP.startsWith('192.168.') || sourceIP.startsWith('10.')
                || sourceIP.startsWith('172.')) {
            return 3; // internal — moderate (insider threat possible)
        }

        return 2; // external unknown IP — baseline risk
    }

    private static Integer scoreHistoricalFrequency(String threatType) {
        Integer recentCount = [
            SELECT COUNT()
            FROM Incident__c
            WHERE CreatedDate = LAST_N_DAYS:30
              AND Name LIKE :('%' + threatType + '%')
        ];

        if (recentCount >= 10) return 4;
        if (recentCount >= 5)  return 3;
        if (recentCount >= 2)  return 2;
        return 1;
    }

    private static String mapScoreToSeverity(Integer score) {
        if (score >= 15) return 'Critical';
        if (score >= 10) return 'High';
        if (score >= 6)  return 'Medium';
        return 'Low';
    }
}
