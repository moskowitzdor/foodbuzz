import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  const body = await req.json().catch(() => ({}));

  return Response.json({
    provider: 'firebase_cloud_messaging',
    operation: 'send_notification',
    mode: 'stub',
    recipient_user_id: body.recipient_user_id,
    title: body.title,
    next_step: 'Use Firebase Admin credentials to send to registered device tokens.',
  });
});
