"""Send the newest BYU Speeches transcript to a model."""

import json
import re
from html import unescape
from urllib.request import urlopen

from openai import OpenAI as Client
from .usage import print_usage


def get_latest_speech():
    page = 1

    while True:
        url = (
            "https://speeches.byu.edu/wp-json/wp/v2/speech"
            + "?per_page=100&orderby=date&order=desc&page="
            + str(page)
        )

        with urlopen(url, timeout=20) as response:
            speeches = json.loads(response.read().decode("utf-8"))

        if not speeches:
            break

        for speech in speeches:
            title = unescape(speech["title"]["rendered"])
            speaker_slug = speech["link"].rstrip("/").split("/")[-2]
            speaker = " ".join(
                word.capitalize() + ("." if len(word) == 1 else "")
                for word in speaker_slug.split("-")
            )
            content = speech["content"]["rendered"]
            content = unescape(re.sub("<[^>]+>", " ", content)).strip()

            if len(content) >= 100:
                return title, speaker, speech["link"], content

        page = page + 1

    raise ValueError("Could not find a BYU speech with a transcript.")


def main():
    title, speaker, link, speech_text = get_latest_speech()
    print("Latest speech:", title)
    print("Speaker:", speaker)
    print("Source:", link)

    prompt_file = input("Prompt file name: ").strip()
    prompt_path = "src/_1b_prompt_engineering/prompts/" + prompt_file
    with open(prompt_path, encoding="utf-8") as file:
        instructions = file.read()

    client = Client()
    response = client.responses.create(
        model="gpt-6.1-sol",
        instructions=instructions,
        input="Title: " + title + "\nSpeaker: " + speaker + "\n\n" + speech_text,
        # reasoning={"effort": "low"},
    )

    print(response.output_text)
    print_usage([("gpt-6.1-sol", response.usage)])


if __name__ == "__main__":
    main()
