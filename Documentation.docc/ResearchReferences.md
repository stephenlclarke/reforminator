# Research References

Review the primary research that informed Reform's visible, selective, and quality-oriented editing design.

## Naming inspiration

The Reforminator project name is a playful reference to
[Dr. Heinz Doofenshmirtz's “-inator” inventions](https://www.google.com/url?sa=t&source=web&rct=j&opi=89978449&url=https://phineasandferb.fandom.com/wiki/List_of_Doofenshmirtz%2527s_schemes_and_inventions&ved=2ahUKEwjF9bPA_5uWAxW9a_EDHbB_J8MQFnoECCMQAQ&usg=AOvVaw2Eyz_YbplbiGKD1-PXwI_n).
This is naming inspiration only and did not influence the app's technical or
research design.

## Design influences

- [Watermark under Fire: A Robustness Evaluation of LLM Watermarking](https://aclanthology.org/2025.findings-emnlp.1148/) informed the taxonomy used to separate lexical, sentence-level, and broader transformations.
- [Revealing Weaknesses in Text Watermarking Through Self-Information Rewrite Attacks](https://proceedings.mlr.press/v267/cheng25c.html) informed the preference for focused, reviewable edits over indiscriminate whole-document rewriting. Reform does not implement self-information scoring or detector targeting.
- [Watermark Smoothing Attacks Against Language Models](https://aclanthology.org/2025.findings-emnlp.264/) informed quality-preservation checks and change limits. Reform does not estimate watermark confidence or optimize against a detector.
- [Optimizing Adaptive Attacks against Content Watermarks for Language Models](https://proceedings.mlr.press/v267/diaa25a.html) informed the explicit separation between editorial transformation and detector-driven optimization. Reform does not use detector feedback.
- [Vaporizer: Breaking LLM Watermarks with Rewriting](https://arxiv.org/abs/2605.07481) informed the separation of lexical, translation, and paraphrase transformations and the need to evaluate meaning preservation.

## Threat-model background

[Large Language Model Watermark Stealing With Mixed Integer Programming](https://arxiv.org/abs/2405.19677) is included only as security background. Reform does not infer secret token lists, reproduce a watermarking rule, or implement watermark stealing.
