# Paul

Give him a concept, he takes it apart, down to its first principles.

Paul finds the principles a concept rests on, then what those rest on, for as long as you want to go deeper. He says what he thinks, you say when you disagree, and the whole tree leaves as JSON. Everything happens on your machine. It is written in [Hesychia](https://github.com/The-Hesychia-language/Hesychia).

![Paul taking a concept apart](images/paul.png)

**Status:** first version. The tests run on Linux; it has not been tried on a Mac yet.

## Open Paul

With [Hesychia](https://github.com/The-Hesychia-language/Hesychia#install) v0.3.0 or newer:

```sh
git clone https://github.com/Data-AI-tools/Paul.git && cd Paul && hsy run
```

The page opens at http://127.0.0.1:4646/. Next time, `hsy run` in this folder is enough; `git pull` first gets the latest Paul. He stops by himself a few seconds after you close his last tab.
To run Paul in containers, with his model and everything he needs, use [Cephas](https://github.com/Data-AI-tools/Cephas).


## Give him a model

Paul needs a local model to think. The one Maria and Joseph use works for him too: [Qwen3-4B-Q4_K_M.gguf](https://huggingface.co/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q4_K_M.gguf) (2.5 GB, Apache 2.0 licence). In the page: Options, “Choose a model”, then open the folder where it is. The model reads its instructions once, which is slow; after that, a division took about 30 to 40 seconds on the 4-core Linux machine used for testing.

## Talk to him

| You say | Paul |
| --- | --- |
| “Justice”, “How do planes fly?” | finds 2 to 5 principles |
| “2”, “1 and 3”, “go deeper” | divides those principles into sub-principles |
| “I don't agree with 2.1”, “why trust?” | tells you frankly what he thinks |
| “try again”, “that's not convincing” | cuts it another way, without the principles you refused |
| “remove 3” | takes it out |
| “export” | hands you the JSON file |

He marks as “First principle” what he believes nothing simpler explains, and stops there unless you insist.

Paul can be wrong: a small model writes the principles, and it gets less sharp on abstract values the deeper you go. Much smaller models than Qwen3 4B do not manage. Doubt him, that is what the conversation is for.

## The JSON file

```json
{
  "concept": "Bread",
  "principles": [
    {
      "name": "Trapped gas",
      "statement": "Bubbles kept inside make a crumb instead of a brick.",
      "first_principle": false,
      "sub_principles": [
        {
          "name": "Heat expansion",
          "statement": "Any gas takes more room when it gets hotter.",
          "first_principle": true,
          "sub_principles": []
        }
      ]
    }
  ]
}
```

“+ Import a concept” reads the same file back.

How it works, the options and the tests are in [DEV_DOC.md](DEV_DOC.md).
