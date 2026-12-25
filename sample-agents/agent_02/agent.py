from google.adk.agents.llm_agent import Agent
from google.adk.models import Gemini
root_agent = Agent(
    # Wrap the model name in Gemini() to pass client_kwargs
    model=Gemini(
        model="gemini-3.8-flash",
        client_kwargs={"location": "global"},
    ),

    name='root_agent',
    description='A helpful assistant for user questions.',
    instruction='Answer user questions to the best of your knowledge',
)
