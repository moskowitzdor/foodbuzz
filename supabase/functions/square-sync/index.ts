import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  const body = await req.json().catch(() => ({}));
  const restaurantId = body.restaurant_id ?? 'sandbox_restaurant';

  return Response.json({
    provider: 'square',
    operation: 'aggregate_orders',
    restaurant_id: restaurantId,
    mode: 'sandbox_stub',
    inserted_windows: 0,
    next_step: 'Exchange Square OAuth code, fetch orders, store hourly aggregates.',
  });
});
