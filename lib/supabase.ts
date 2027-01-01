import { createClient } from '@supabase/supabase-js';
const url = process.env.EXPO_PUBLIC_SUPABASE_URL;
const anonKey = process.env.EXPO_PUBLIC_SUPABASE_ANON_KEY;
if (!url || !anonKey) console.warn('Supabase environment variables are missing. Add them to .env.');
export const supabase = createClient(url ?? 'https://example.supabase.co', anonKey ?? 'missing-anon-key');
