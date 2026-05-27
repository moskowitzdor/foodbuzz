import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  const body = await req.json().catch(() => ({}));

  return Response.json({
    provider: 'stripe',
    operation: 'create_checkout_session',
    mode: 'test_stub',
    boost_id: body.boost_id,
    amount_cents: body.amount_cents,
    checkout_url: 'https://checkout.stripe.com/c/pay/demo_foodbuzz',
    next_step: 'Replace stub with Stripe Checkout Session creation in test mode.',
  });
});
