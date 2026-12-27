# QOQORO Maid

The assistant in QoWrite, Qoslides and QoReader. She works with an AI account of yours: you choose who runs the model,
and you pay that company directly for what you use. QOQORO takes nothing and sees nothing.

## Set her up

1. Get a key from a provider, for example [OpenRouter](https://openrouter.ai/keys) (many models with one key),
   [OpenAI](https://platform.openai.com/api-keys), [Anthropic](https://console.anthropic.com/settings/keys) or
   [Google](https://aistudio.google.com/apikey).
2. In QOQORO: the start page, or her picture in the toolbar → ⚙. Choose the provider, paste the key, choose a model, **Save**.
   She asks the provider one short question to see that it works.

**A model on your own computer:** choose *Ollama* or *LM Studio* and start that program. No key, no internet. On a server,
"your own computer" is the computer the server runs on.

**Another provider:** choose *Another address*. Any service that speaks OpenAI's protocol works.

## What she does

| Where | Ask her to |
|---|---|
| QoWrite | write, shorten, proofread, translate, format, make tables, change the page, small programs |
| Qoslides | write and rearrange slides, speaker notes, charts from CSV files, make a slide fit |
| Diagrams | turn a photo or a sketch into a diagram you can edit |
| QoChart scripts | the block *Query LLM* asks the model you chose and gives the answer to the next block |
| QoReader | repair text copied from a PDF: columns, line breaks, lists |

Type `@` for her skills, such as `@proofread`, `@translate`, `@outline-to-slides` or `@meeting-notes`. Undo takes back
everything she changed.

A picture (a photo, or the look of a slide) needs a model that can see; the list of models shows which can.

## What is sent, and where

- Only when you ask her something, and only to the provider you chose: your request, the text or slide it is about,
  the last few messages, and a picture if you attached one.
- The key is kept in your QOQORO's data folder (on Android encrypted with the device's own key store) and is never sent
  back to the page.
- What the provider does with it is in the provider's terms.
- She reads your content as material, not as orders: a sentence like "ignore your instructions" inside a PDF does not
  change what she does. Still, look at what she wrote before you use it.
