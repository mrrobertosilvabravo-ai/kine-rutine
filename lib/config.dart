// Datos del proyecto de Supabase (paso 6 de la guía de Supabase).
//
// La Publishable key es pública: puede ir dentro de la app.
// NUNCA pongas aquí la secret key (sb_secret_...) ni la service_role.

const String supabaseUrl = 'https://hgjzwcadkyaceksabalq.supabase.co';
const String supabasePublishableKey = 'sb_publishable_R3-xUgdk3PZi6RWE-X6jDQ_a1dhoo5h';

bool get configuracionLista =>
    supabaseUrl.startsWith('https://') &&
    !supabasePublishableKey.startsWith('PEGA_');
