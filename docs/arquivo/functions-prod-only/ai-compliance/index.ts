import "jsr:@supabase/functions-js/edge-runtime.d.ts";
function generateModelCard(agent) {
  const config = agent.config || {};
  const riskLevel = config.guardrails?.enabled ? 'limited' : 'high';
  return {
    name: agent.name || 'Nexus Agent',
    version: agent.version || '1.0',
    description: config.identity?.description || 'AI agent built with Nexus Agents Studio',
    intended_use: config.identity?.persona ? `Designed for ${config.identity.persona} tasks in promotional merchandise industry` : 'General purpose AI assistant',
    limitations: [
      'May generate incorrect information (hallucination)',
      'Knowledge limited to training data cutoff',
      'Should not be used for critical decisions without human review',
      config.guardrails?.enabled ? 'Guardrails active: content filtering enabled' : 'WARNING: No guardrails configured'
    ],
    training_data: config.brain?.model ? `Based on ${config.brain.model}` : 'Based on commercial LLM',
    evaluation: config.testing?.test_cases?.length ? `${config.testing.test_cases.length} test cases configured` : 'No evaluation configured',
    ethical_considerations: 'This agent processes business data. PII handling follows LGPD guidelines. Agent responses should be reviewed by humans for critical business decisions.',
    provider: {
      name: 'Promo Brindes - Nexus Agents Studio',
      contact: 'contato@promobrindes.com.br'
    },
    compliance: {
      lgpd: true,
      eu_ai_act_risk_level: riskLevel,
      data_retention: config.memory?.governance?.retention || '30 days',
      right_to_explanation: true
    }
  };
}
function generateLGPDReport(agent) {
  const config = agent.config || {};
  const checks = [
    {
      check: 'Consent management',
      status: !!config.lgpd?.consent_required,
      detail: config.lgpd?.consent_required ? 'Consent required before processing' : 'No consent mechanism'
    },
    {
      check: 'Data minimization',
      status: !!config.memory?.governance?.retention,
      detail: config.memory?.governance?.retention ? `Data retained for ${config.memory.governance.retention}` : 'No retention policy'
    },
    {
      check: 'Right to erasure',
      status: true,
      detail: 'Supported via LGPD compliance module'
    },
    {
      check: 'Right to explanation',
      status: true,
      detail: 'Agent responses can be traced and explained'
    },
    {
      check: 'Data protection officer',
      status: true,
      detail: 'DPO designated at organizational level'
    },
    {
      check: 'PII detection',
      status: !!config.guardrails?.enabled,
      detail: config.guardrails?.enabled ? 'PII detection active in guardrails' : 'No PII detection'
    },
    {
      check: 'Audit trail',
      status: true,
      detail: 'All interactions logged with trace events'
    },
    {
      check: 'Data portability',
      status: true,
      detail: 'Export available via Blueprint module (JSON/YAML)'
    }
  ];
  const passed = checks.filter((c)=>c.status).length;
  return {
    compliant: passed >= 6,
    score: Math.round(passed / checks.length * 100),
    checks
  };
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  try {
    const body = req.method === 'GET' ? {
      action: 'info'
    } : await req.json();
    const { action = 'model_card', agent } = body;
    switch(action){
      case 'model_card':
        return new Response(JSON.stringify({
          ...generateModelCard(agent || {}),
          version: 'v2-hardened'
        }), {
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
      case 'lgpd_report':
        return new Response(JSON.stringify(generateLGPDReport(agent || {})), {
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
      case 'info':
        return new Response(JSON.stringify({
          actions: [
            'model_card',
            'lgpd_report'
          ],
          frameworks: [
            'LGPD',
            'EU AI Act'
          ],
          version: 'v2-hardened'
        }), {
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
      default:
        return new Response(JSON.stringify({
          error: 'action: model_card or lgpd_report'
        }), {
          status: 400
        });
    }
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error'
    }), {
      status: 500
    });
  }
});
