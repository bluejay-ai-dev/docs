Add the Bluejay SDK to this codebase. Bluejay tests and monitors AI agents that talk over voice, chat, or SMS. Do the work end to end: read the code, make the changes, and run the checks at the end. Ask me only for what you cannot find in the code.

## What I want

- Observability: send every production conversation (transcript, model calls, tool calls, and audio for voice) to Bluejay.
- Simulations: a script I can run locally or in CI that runs my Bluejay simulation and fails when a test fails.

## SDK facts. Use only these APIs. Do not guess others.

Install:
- Python 3.10+: pip install "bluejay-sdk>=0.5.0". LiveKit: "bluejay-sdk[livekit]>=0.5.0". Pipecat (Python 3.11+): "bluejay-sdk[pipecat]>=0.5.0". Use the project's package manager and lockfile.
- Node.js 22+: package @getbluejay/sdk (preview tarball, not on npm yet). If it is not installed, ask me for the tarball path.

Configuration:
- The API key comes from the BLUEJAY_API_KEY environment variable. Never hardcode it. Add it to .env.example (or the project's equivalent) and to the README.
- Every conversation needs the agent's external ID (external_agent_id) or its Bluejay ID (agent_id). Read it from BLUEJAY_EXTERNAL_AGENT_ID. Ask me for the value if no config has it.

Client:
- Python: from bluejay import BluejayClient, models. BluejayClient() calls the API. BluejayClient(tracing=True) also sends traces. Create one client per process at startup and reuse it.
- Python asyncio apps: AsyncBluejayClient. Await its API methods and end_session(). turn(), span(), and session() are not awaited.
- Node.js: import { BluejayClient } from "@getbluejay/sdk"; new BluejayClient({ tracing: true }). API methods return promises.

## Observability. Pick the one path that matches this code.

1. LiveKit Agents
   - Python: in the job entrypoint, after creating the AgentSession and before session.start(...), call bluejay.instrument_livekit(ctx, session, external_agent_id=...). It captures turns, spans, and audio, and ends the conversation at hang-up.
   - Node.js: import { instrumentLiveKit } from "@getbluejay/sdk/livekit". Replace session.start(...) with await instrumentLiveKit(client, ctx, session, { externalAgentId }, { room: ctx.room, agent, record: { audio: true } }). FFmpeg must be on the worker's PATH.
2. Pipecat (Python only)
   - tap = bluejay.instrument_pipecat(external_agent_id=...)
   - Put tap in the Pipeline immediately after transport.output() and before the assistant context aggregator. Keep the user and assistant aggregators.
   - Create the worker with PipelineWorker(pipeline, enable_tracing=True, conversation_id=tap.session_id).
3. Chat, SMS, or HTTP message handler
   - Python: decorate the function that handles one message with @bluejay.session(lambda <same args as the function>: <conversation id>, external_agent_id=...). Inside it, call bluejay.turn("USER", text) before generating and bluejay.turn("AGENT", reply) after. For SMS, record the agent turn after the send succeeds.
   - Node.js: wrap the handler body in client.session({ sessionId, externalAgentId }, async () => { ... }) and call client.turn("USER" | "AGENT", text).
   - Use the same conversation ID for every message in one conversation.
   - If the app knows when a conversation ends, call bluejay.end_session(conversation_id, external_agent_id=...) in Python or await client.endSession(conversationId, { external_agent_id }) in Node.js. Otherwise Bluejay builds the conversation after it goes idle.
4. Custom voice stack
   - with bluejay.session(call_id, external_agent_id=...) as conversation: then conversation.turn("USER" or "AGENT", text, start_time=..., end_time=..., interrupted=...) for each finalized line. Use timezone-aware datetimes. Record only finalized caller text and the agent text that actually played.
   - Call conversation.end() at hang-up.

Model and tool calls:
- With tracing on, Python traces OpenAI, Anthropic, Gemini, and Bedrock Converse calls automatically. Node.js traces OpenAI automatically. Create the Bluejay client before importing openai.
- For any other model call: with bluejay.span("generate reply", kind="llm", model=model_name, input=messages) as span: ... then span.set_output(text, input_tokens=..., output_tokens=...).
- Decorate tool functions with @bluejay.observe(kind="tool").

Rules:
- turn() raises an error outside a session.
- Short-lived scripts must call bluejay.flush() before they exit.
- If the code handles health, payment, or other sensitive data, ask me whether to turn on redaction: client = BluejayClient(); client.init_tracing(redact_pii=True).

## Simulations

API facts:
- client.simulations.run(simulation_id="...") takes the ID as a string. It returns simulation_run_id and run_url as soon as the run is queued.
- client.simulation_results.list(simulation_run_id, limit=100, offset=0) returns simulation_run with status ("RUNNING" or "COMPLETED"), tests_passed, tests_failed, total_tests, and success_rate. Each item in simulation_results has metrics, a list with name, value, and reasoning.
- To create objects from code:
  - client.custom_metrics.create(metrics=[models.CreateMetricRequest(name=..., response_type="pass_fail", prompt=..., agent_ids=[int(agent_id)])]).metrics[0].id
  - client.simulations.create(agent_id=str(agent_id), name=..., max_call_duration=5, selected_custom_metrics=[metric_id]).simulation_id, which is a number
  - client.digital_humans.create(simulation_ids=[simulation_id], digital_humans=[models.DigitalHumanRequestData(name=..., intent=..., success_criteria=...)]). Check the errors field of the response.

What to build:
- A script, such as scripts/run_bluejay_simulation.py, that reads BLUEJAY_SIMULATION_ID, queues the run, polls every 15 seconds with a 30 minute timeout, prints run_url, the pass count, and the reasoning of each failed metric, and exits with code 1 if any test failed.
- If the repository has CI config, add an opt-in job that runs the script with BLUEJAY_API_KEY and BLUEJAY_SIMULATION_ID from CI secrets.
- Do not run the script without asking me. Each run places real test calls and uses credits.

## Check your work

- Install dependencies and run the project's lint, type check, and tests.
- For observability, run the app or one test conversation and confirm the SDK logs no errors. Tell me to open Logs in Bluejay to see it.
- Finish with a list of the files you changed and the environment variables I need to set.

Full docs: https://docs.getbluejay.ai/sdk/overview
