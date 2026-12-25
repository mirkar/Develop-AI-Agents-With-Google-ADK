# Sample Agents

This project contains six small Google ADK agents. They share the same assistant description and instruction; the differences are their model/provider integrations and authentication configuration.

## Deployment

From the `agent_01` directory, run `uv run powershell -File .\deployment.ps1` in PowerShell or `uv run sh ./deployment.sh` in a Unix shell. Both scripts deploy the current directory and use the project's Agent Platform SDK dependency. After a successful deployment, both scripts save the deployed resource ID as `RESOURCE_ID` in `agent_01/.env`.

To update that existing deployment, run `uv run powershell -File .\update-deployment.ps1` in PowerShell or `uv run sh ./updated-deployment.sh` in a Unix shell from `agent_01`. Both update scripts read the numeric `RESOURCE_ID` from the same `.env` file and pass it as `--agent_engine_id`; they fail if the ID is missing, duplicated, or invalid.

For `agent_02`, run the same commands from its directory using `deployment.ps1` or `deployment.sh` to deploy, and `update-deployment.ps1` or `updated-deployment.sh` to update. These scripts use `GOOGLE_CLOUD_PROJECT` from `agent_02/.env`, deploy to `us-west1`, and save or read `RESOURCE_ID` in that same file. Set a valid project ID and make sure Google Cloud ADC is available before running them.

## Agent differences

| Agent | Model and integration | Main distinction |
| --- | --- | --- |
| `agent_01` | `gemini-3.5-flash`, passed directly to the ADK `Agent` | Uses the Gemini Developer API with a Google API key in the current local configuration. |
| `agent_02` | `gemini-3.8-flash`, passed directly to the ADK `Agent` | Uses a different Gemini model and Google Cloud project/location configuration. |
| `agent_03` | `gemini-3.5-flash`, passed directly to the ADK `Agent` | Its agent code matches `agent_01`, but its local configuration selects Google Cloud and a service-account credential file. |
| `agent_04` | `openai/gpt-6-luna`, wrapped with ADK's `LiteLlm` integration | Uses LiteLLM to call the OpenAI provider rather than Google's Gemini API. |
| `agent_05` | `claude-haiku-4-5`, wrapped with ADK's `Claude` integration | Uses the Claude model through the Google Cloud backend. |
| `agent_06` | `gemini-3.8-flash`, passed directly to the ADK `Agent` | Uses a Google Cloud Console Gemini Platform API key with the `aiplatform.googleapis.com` endpoint. |

## What they share

Every `agent.py` exports an agent named `root_agent` with the description "A helpful assistant for user questions" and the instruction "Answer user questions to the best of your knowledge." None defines tools, memory, or a specialized workflow. As a result, differences in answers come from the selected model/provider, not from different agent logic.

The model IDs and integrations are configured in each agent's [`agent.py`](./agent_01/agent.py), [`agent_02/agent.py`](./agent_02/agent.py), [`agent_03/agent.py`](./agent_03/agent.py), [`agent_04/agent.py`](./agent_04/agent.py), [`agent_05/agent.py`](./agent_05/agent.py), and [`agent_06/agent.py`](./agent_06/agent.py).

## Authentication differences

The model declaration in `agent.py` does not contain credentials. Authentication is selected separately by the provider and local environment. The `.env` files are ignored by Git; the settings below describe the current workspace and are not included in a fresh clone.

| Agent | Authentication configured in this workspace | What it means |
| --- | --- | --- |
| `agent_01` | `GOOGLE_API_KEY`; `GOOGLE_GENAI_USE_ENTERPRISE=0` | Calls Gemini using the API-key route. The key is supplied at runtime and is not part of `agent.py`. |
| `agent_02` | Google Cloud project/location; `GOOGLE_GENAI_USE_ENTERPRISE=1` | Uses Google Cloud authentication through Application Default Credentials (ADC). No per-agent credential-file path is set in its local `.env`; ADC must be available from the local user or runtime identity. |
| `agent_03` | Google Cloud project/location; `GOOGLE_GENAI_USE_ENTERPRISE=1`; `GOOGLE_APPLICATION_CREDENTIALS` | Uses the service account referenced by `GOOGLE_APPLICATION_CREDENTIALS`. The configured path is relative to the workspace root in this checkout; the service account needs model access in the target project. |
| `agent_04` | No provider credential is declared in the agent code or local `.env` | LiteLLM's OpenAI provider expects `OPENAI_API_KEY` from the process environment or a secret manager. It is an OpenAI credential, not a Google Cloud credential. |
| `agent_05` | Google Cloud project/location; `GOOGLE_GENAI_USE_ENTERPRISE=1` | The `Claude` model class uses Google Cloud and ADC. Claude must be enabled for the project in Vertex AI Model Garden; this configuration does not use an Anthropic API key. |
| `agent_06` | Google Cloud Console Gemini Platform key in `GOOGLE_API_KEY`; `GOOGLE_GENAI_USE_ENTERPRISE=1` | Sends requests to the Gemini Platform API at `aiplatform.googleapis.com`. Unlike `agent_01`, this is not the Gemini Developer API key/endpoint; unlike `agent_02` and `agent_03`, the model request is authenticated with an API key rather than ADC credentials. |

### Provider-specific behavior

For the Google Cloud-backed agents (`agent_02`, `agent_03`, and `agent_05`), ADC obtains credentials from the environment, a local user credential, or the cloud runtime identity. `agent_03` explicitly selects a service-account key file, which takes precedence over other ADC sources. Cloud project access must permit the selected model.

`agent_01` uses a Google API key rather than Google Cloud IAM. `agent_06` also uses an API key, but it is a Google Cloud Console Gemini Platform key and requests go to `aiplatform.googleapis.com`. `agent_04` uses the OpenAI provider through LiteLLM and requires that provider's API key. `agent_05` is configured for Claude through Google Cloud, so it uses Google Cloud ADC rather than the direct Anthropic API-key backend.

### Credential safety

Never put API keys or service-account private keys in source control. The local `.env` files and `agent_03/sa-key.json` are ignored by Git.
