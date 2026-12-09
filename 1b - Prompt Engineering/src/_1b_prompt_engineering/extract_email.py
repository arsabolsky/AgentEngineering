"""Pull structured fields out of an email with a JSON schema."""

import json

from dotenv import load_dotenv
from openai import OpenAI as Client
from .usage import print_usage

load_dotenv()

MODEL = "gpt-6.1-sol"

# The schema is sent with the request, so the model has to fill in every field.
EMAIL_SCHEMA = {
    "type": "object",
    "properties": {
        "verdict": {"type": "string", "enum": ["malicious", "benign"]},
        "confidence": {"type": "number"},
        "sender_claims_to_be": {"type": "string"},
        "requested_action": {"type": "string"},
        "urgency_tactics": {"type": "array", "items": {"type": "string"}},
        "links": {"type": "array", "items": {"type": "string"}},
        "reasons": {"type": "array", "items": {"type": "string"}},
    },
    "required": [
        "verdict",
        "confidence",
        "sender_claims_to_be",
        "requested_action",
        "urgency_tactics",
        "links",
        "reasons",
    ],
    "additionalProperties": False,
}

SAMPLE_SUBJECT = "Action required: your BYU account will be closed"
SAMPLE_BODY = """Dear Student,

Our records show your BYU NetID password expires in 24 hours. To avoid losing
access to Learning Suite and your email, verify your account now:

http://byu-netid-verify.example.com/login

If you do not verify today your account will be permanently deleted.

BYU IT Support Team"""


def main():
    with open("src/_1b_prompt_engineering/prompts/classifier_prompt.md", encoding="utf-8") as file:
        prompt = file.read()

    subject = input("Email subject (blank for sample): ").strip() or SAMPLE_SUBJECT
    body = input("Email body (blank for sample): ").strip() or SAMPLE_BODY

    client = Client()
    response = client.responses.create(
        model=MODEL,
        instructions=prompt.format(subject=subject, body=body),
        input="Classify this email and extract the fields in the schema.",
        text={
            "format": {
                "type": "json_schema",
                "name": "email_extraction",
                "strict": True,
                "schema": EMAIL_SCHEMA,
            }
        },
    )

    # Because of the schema, the output always parses into the same fields.
    result = json.loads(response.output_text)
    print(json.dumps(result, indent=2))
    print("\nVerdict:", result["verdict"], f"({result['confidence']:.0%} confident)")
    print_usage([(MODEL, response.usage)])


if __name__ == "__main__":
    main()
