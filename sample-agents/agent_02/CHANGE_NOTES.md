# Agent 02 change notes

- `Gemini` is imported from `google.adk.models` and wraps the model name so the
  Google Gen AI client can receive explicit client options.
- `client_kwargs={"location": "global"}` sets the **model API location** to
  `global`. This keeps model requests global even when the Agent Engine runs in
  a regional deployment.
- `adk deploy agent_engine --region=us-west1` sets the **Agent Engine deployment
  region** to `us-west1`; it does not change the explicit model client location.
- `GOOGLE_CLOUD_LOCATION` in `.env` can be omitted if every deployment command
  specifies `--region`. If `--region` is omitted, keep `GOOGLE_CLOUD_LOCATION`
  set to the desired deployment region.
- `GOOGLE_CLOUD_PROJECT` and `GOOGLE_GENAI_USE_ENTERPRISE` remain in `.env` for
  the Google Cloud-backed model client configuration.
