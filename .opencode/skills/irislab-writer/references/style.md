# Editorial conventions

Write clear, compact English for developers learning the topic. Use active
voice, present tense and consistent terms. Explain only the details needed to
understand a decision or complete the task. Keep related sentences together.
Avoid filler, fragmented paragraphs, excessive headings and colons in prose.

Explain the problem before the solution. Introduce one concept at a time and
connect it to the IrisLab project. Link to earlier explanations instead of
repeating them. Make each workflow usable from its stated prerequisites.

Prefer concepts before practice. Explain the essential parts and their
relationships, then guide readers through using them and checking the result.
Use meaningful headings rather than mandatory “Theory” and “Practice” labels.
Follow the approved sequence or established chapter layout when a different
order works better, such as explaining and checking one pipeline stage at a time.

Introduce every code block before it appears. Explain the purpose, important
options and expected result first. Use an accurate fence language and a file
title for complete files. Give each meaningful terminal command its own block.
Chain only obvious preparation such as `mkdir demo && cd demo`. Omit prompts.
Separate expected output from commands. State the starting directory and how
to exit interactive steps. Verify results before stopping services.

Prefer Material tabs for architecture or platform alternatives, equivalent
commands and file comparisons. Keep sequential steps in reading order. Indent
tab bodies by four spaces in addition to the original code indentation.

For example, introduce both alternatives with one sentence.

````markdown
Build the image for the target architecture.

=== "AMD64"

    ```bash
    docker build --platform linux/amd64 .
    ```

=== "ARM64"

    ```bash
    docker build --platform linux/arm64 .
    ```
````
