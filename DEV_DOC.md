# Developer documentation

The technical details of Paul. To install and use him, see the [README](README.md).

## Running

`hsy run` builds for speed (`release = true` in `hesychia.toml`); a debug build, `hsy run --debug`, is much slower with a model. Words after `--` go to Paul: `hsy run -- --port 5000`, or `--no-browser`. `hsy build` gives the program in `target/release/`.

| Variable | Use |
| --- | --- |
| `PAUL_HOME` | Where Paul keeps everything, `~/.paul` by default |
| `PAUL_LISTEN` | The address he listens on, `127.0.0.1` by default |
| `PAUL_AI` | The address of a program that holds the model, such as `http://ai:4949`, instead of a model loaded by Paul; [Cephas](https://github.com/Data-AI-tools/Cephas) uses it |

The page loads nothing from the internet and refuses requests from other sites.

## What is saved

In `~/.paul`: `concepts.json`, a list of concepts in the same form as the exported file; `options.json`, the model and the night mode; `model/`, what the model has read of its instructions, so that it reads them only once.

## How a concept is divided

1. `src/dividing/telling.hsy` writes what the model needs: the name, the way down from the concept, what it means, the names that are forbidden because they were used above or refused, and what Paul's opinion is about this time.
2. The model goes on from the instructions of `src/thinking/divisions.txt`, one line per principle.
3. `src/dividing/reading.hsy` keeps only clean and new lines, five at most. With fewer than two, the model tries once more, more freely; then Paul says that he could not.
4. The model sorts each principle with `bedrock.txt`: “bottom” makes it a first principle. Its mistakes in the test below were all “deeper”, which only costs a click, but it can also stop too early.
5. The concept is saved, and the page shows the new level.

Paul stops at six levels. An imported file can hold twelve.

A message is first read without the model (`src/thinking/orders.hsy`): numbers, “go deeper”, “remove 2”, “try again”, “export”. Otherwise the model sorts it with `requests.txt`: a new concept, a division, another way, a question, help or small talk. On 27 sentences that are not in the instructions, Qwen3 4B sorts 27; on 20 principles, it tells 16 correctly as first or not (measured in llama.cpp). The code finds which principle is meant, from its number or its name.

Changing a `.txt` file of `src/thinking/` makes the model read it again at the next start.

## Folders

| Folder | Holds |
| --- | --- |
| `src/dividing/` | The tree of principles, and the places in it |
| `src/thinking/` | The model, its instructions, and what messages mean |
| `src/answering/` | What Paul answers to each request |
| `src/exporting/` | The JSON file, out and in |
| `src/storing/` | What is saved |
| `src/serving/` | The page and its local server, shared in spirit with Maria and Joseph |

## Check

```sh
hsy test                 # the tests of the code
tests/page.sh asan       # a session in the page, mistakes included, refusing any leak; needs python3, about 2 minutes
tests/page.sh valgrind   # the same session under valgrind; more than 10 minutes, not run to its end yet
```

These sessions use a tiny model made by `tests/tiny_model.py`, which writes nonsense, now and then in the right form: only the path matters.
