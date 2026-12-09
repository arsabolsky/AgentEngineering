"""Send the newest BYU Speeches transcript to a model."""

import json
import re
from html import unescape
from urllib.request import urlopen

from . import run_model_test
from .usage import print_usage
from openai import OpenAI as Client


def get_latest_speech():
    url = "https://speeches.byu.edu/wp-json/wp/v2/speech?per_page=1&orderby=date&order=desc"

    with urlopen(url, timeout=20) as response:
        speeches = json.loads(response.read().decode("utf-8"))

    speech = speeches[0]
    title = unescape(speech["title"]["rendered"])
    content = speech["content"]["rendered"]
    content = unescape(re.sub("<[^>]+>", " ", content)).strip()

    if len(content) < 100:
        raise ValueError(
            "The newest BYU speech does not have a transcript yet: "
            + speech["link"]
        )

    return title, speech["link"], content


def main():
    title, link, speech_text = get_latest_speech()
    print("Latest speech:", title)
    print("Source:", link)

    prompt_file = input("Prompt file name: ").strip()
    prompt_path = "src/_1b_prompt_engineering/prompts/" + prompt_file
    with open(prompt_path, encoding="utf-8") as file:
        instructions = file.read()

    client = Client()
    response = run_model_test(
        client,
        "gpt-6.1-sol",
        instructions,
        speech_text,
        True,
    )

    print(response.output_text)
    print_usage([("gpt-6.1-sol", response.usage)])


if __name__ == "__main__":
    main()
