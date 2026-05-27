import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  const body = await req.json().catch(() => ({}));
  const influencerId = body.influencer_id ?? 'sandbox_influencer';

  return Response.json({
    provider: 'phyllo',
    operation: 'import_creator_metrics',
    influencer_id: influencerId,
    mode: 'staged_stub',
    imported_accounts: 0,
    next_step: 'Create Phyllo SDK token, import connected accounts, store metric snapshots.',
  });
});
