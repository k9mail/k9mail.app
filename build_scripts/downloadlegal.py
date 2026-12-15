#!/usr/bin/env python3

from pathlib import Path
import urllib.request as request

# Download the Thunderbird Privacy Policy and fit it into our layout

THUNDERBIRD_PRIVACY_POLICY_URL = "https://raw.githubusercontent.com/mozilla/legal-docs/main/en/thunderbird_privacy_policy.md"

JEKYLL_HEADER = """
---
layout: doc
title: K-9 Mail Privacy Notice
description: Learn what information Thunderbird collects and shares, how it handles email account data and how to contact the privacy team.
---
""".strip()


# Keep the destinations and notice intact while giving each help link a distinct label.
HELP_LINKS = {
    "automatic-account-configuration": ("Learn more [here]", "Learn more about [automatic account configuration]"),
    "mozilla-crash-reporter-tb": ("Read the full documentation [here]", "Read the [Thunderbird crash reporter documentation]"),
    "thunderbird-makes-unrequested-connections#w_auto-update-checking": (
        "[Learn more]", "[Learn about automatic update checks]"
    ),
    "thunderbird-makes-unrequested-connections#w_extension-blocklist-updating": (
        "[Learn more]", "[Learn about add-on blocklist updates]"
    ),
}


def format_notice(contents):
    contents = contents.replace("Thunderbird Privacy Notice", "K-9 Mail Privacy Notice")
    for article, (original, label) in HELP_LINKS.items():
        link = f"(https://support.mozilla.org/kb/{article})"
        contents = contents.replace(original + link, label + link)
    return contents


def main():
    with request.urlopen(THUNDERBIRD_PRIVACY_POLICY_URL, timeout=30) as response:
        contents = format_notice(response.read().decode("utf-8"))

    if not contents.strip():
        raise ValueError("The upstream privacy notice was empty")

    destination = Path(__file__).resolve().parents[1] / "privacy.md"
    destination.write_text(f"{JEKYLL_HEADER}\n\n{contents}", encoding="utf-8")


if __name__ == "__main__":
    main()
