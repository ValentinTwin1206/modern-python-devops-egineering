# Editorial conventions

Write clear, compact English for developers learning the topic. Use active
voice, present tense and consistent terms. Explain only the details needed to
understand a decision or complete the task. Keep related sentences together.
Avoid filler, fragmented paragraphs, excessive headings and colons in prose.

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
