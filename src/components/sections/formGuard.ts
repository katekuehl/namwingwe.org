import type { PostgrestError } from "@supabase/supabase-js";

/** Name of the hidden field that people never see but form-filling bots do. */
export const HONEYPOT_FIELD = "website";

/** True when the database refused the submission because of the spam limits. */
export const isRateLimited = (error: Pick<PostgrestError, "message"> | null) =>
  !!error?.message?.startsWith("rate_limited");
