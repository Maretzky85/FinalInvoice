# Mission recipes
A mission as one small JSON object: world, cast, twists, beats. The game scales strength to the pilot, so any enemy from any region fits anywhere.
- Rules and checker: `core/recipe.gd`. The full list of building blocks for a language model is generated from the data: lab, CRAZY MISSIONS, COPY THE INSTRUCTIONS (`Muse.kit()`).
- Files: `user://missions/*.json`. A broken one is listed with the reason.
- New building block: a method in `core/score.gd` plus a line in `SCENES`; a movement in `MOVES`; a way to shoot in `FIRE`; a new kind of beat in `BEATS`, `EXTRAS`, `_check_beat()` and `_beat()`, and a line in `Muse.kit()`.
- Model: `user://llm.json` {url, model, key, extra}. `extra` is merged into the request, for example {"chat_template_kwargs": {"enable_thinking": false}} for Qwen on llama.cpp. Only the instructions and the wish are sent.
