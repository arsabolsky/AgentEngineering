import os
from openai import OpenAI
from dotenv import load_dotenv

load_dotenv()

api_key = os.getenv("OPENAI_API_KEY")
client = OpenAI(api_key=os.getenv("OPENAI_API_KEY"))

def main() -> None:
    response = client.responses.create(
        model="gpt-6-luna",
        input="Hello, world! Can you explain recursion in one sentence?",
    )
    print(response.output_text)
    print("Hello from 1a-prompt-engineering!")

