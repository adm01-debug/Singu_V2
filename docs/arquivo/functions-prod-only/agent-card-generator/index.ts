import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
// M31 — A2A Agent Card Generator v2-hardened
// verify_jwt=true
Deno.serve(async (req)=>{
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization"
      }
    });
  }
  try {
    const url = new URL(req.url);
    const agentId = url.searchParams.get("agent_id");
    const agentName = url.searchParams.get("name") || "Nexus Agent";
    const agentDesc = url.searchParams.get("description") || "AI agent powered by Nexus Agents Studio";
    let skills = [];
    let agentUrl = url.origin;
    if (agentId) {
      const supabase = createClient(Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
      const { data: agent } = await supabase.from("agents").select("*").eq("id", agentId).single();
      if (agent) {
        const config = agent.config || {};
        skills = (config.tools || []).map((t, i)=>({
            id: `skill-${i}`,
            name: t.name || `Tool ${i}`,
            description: t.description || "",
            tags: t.tags || [],
            examples: t.examples || []
          }));
      }
    }
    if (req.method === "POST") {
      try {
        const body = await req.json();
        if (body.skills) skills = body.skills;
        if (body.name) Object.assign({}, {
          agentName: body.name
        });
      } catch  {}
    }
    const agentCard = {
      name: agentName,
      description: agentDesc,
      url: `${agentUrl}/functions/v1/a2a-server${agentId ? `?agent_id=${agentId}` : ""}`,
      version: "2.0.0-hardened",
      capabilities: {
        streaming: true,
        pushNotifications: false,
        stateTransitionHistory: true
      },
      skills,
      authentication: {
        schemes: [
          "bearer"
        ]
      },
      defaultInputModes: [
        "text/plain",
        "application/json"
      ],
      defaultOutputModes: [
        "text/plain",
        "application/json"
      ],
      provider: {
        organization: "Promo Brindes — Nexus Agents Studio",
        url: agentUrl
      }
    };
    return new Response(JSON.stringify(agentCard, null, 2), {
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Cache-Control": "public, max-age=3600"
      }
    });
  } catch (error) {
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : "Error"
    }), {
      status: 500
    });
  }
});
