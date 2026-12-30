<!--
Please write in English, and keep this template. A pull request without an agreed issue, or with boxes left open and no reason given, may be closed.
Not finished testing? Open it as a draft.
-->

## Issue

Closes #

## What changes

<!-- In your own words: what is different now, and why this way. A few sentences. -->

## How I tested it

| Device | LineageOS version | Computer | What I did, and what happened |
| --- | --- | --- | --- |
| Echo Show 5, 1st generation | | | |

## Use of AI

<!-- Which tool, and for what: code, tests, documents, this text. Write "None" if you did not use any. -->

## Checklist

**Agreed first**

- [ ] The issue above exists, and a maintainer agreed there to this change.
- [ ] This pull request does that one thing and nothing else.

**Tested for real**

- [ ] I ran this on a real Echo Show, from the start to the end. The tests with the pretend adb alone are not enough.
- [ ] I ran the script a second time, and it was still safe.
- [ ] If it changes a `.sh` or a `.ps1`, I changed the other one too, and tried both.

**Read by a person**

- [ ] A person (me) has read every line of this change, also what an AI wrote.
- [ ] I can explain what it does and why, without asking an AI, and I will answer the review myself.
- [ ] No agent opened this pull request on its own.

**Ready to merge**

- [ ] The tests in `tests/` pass, and `shellcheck -s sh` finds nothing.
- [ ] No check of the device or of a download got weaker.
- [ ] I followed [AGENTS.md](https://github.com/muserooms/echo/blob/main/AGENTS.md): the documents are updated in English and Japanese.
- [ ] There are no tokens, names, phone numbers, serial numbers or addresses in the code, pictures and logs.

<!-- If a box does not apply, or you do not have the device, leave it open and say why here. -->
