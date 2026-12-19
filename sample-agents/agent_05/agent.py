from google.adk.agents.llm_agent import Agent
from google.adk.models.anthropic_llm import Claude

root_agent = Agent(
    model=Claude(model='claude-haiku-4-5'),
    name='root_agent',
    description='A helpful assistant for user questions.',
    instruction='Answer user questions to the best of your knowledge',
)