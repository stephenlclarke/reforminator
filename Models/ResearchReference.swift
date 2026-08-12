import Foundation

struct ResearchReference: Identifiable, Equatable, Sendable {
    enum Usage: String, Sendable {
        case namingInspiration = "Naming inspiration"
        case designInfluence = "Design influence"
        case backgroundOnly = "Background only"
    }

    let id: String
    let title: String
    let authors: String
    let publication: String
    let relevance: String
    let usage: Usage
    let url: URL

    static let reformReferences: [ResearchReference] = [
        ResearchReference(
            id: "doofenshmirtz-inators",
            title: "List of Doofenshmirtz's Schemes and Inventions",
            authors: "Phineas and Ferb Wiki contributors",
            publication: "Project naming",
            relevance: "The project's name, Reforminator, is a playful reference to Dr. Heinz Doofenshmirtz's habit of naming his inventions with the “-inator” suffix.",
            usage: .namingInspiration,
            url: URL(string: "https://www.google.com/url?sa=t&source=web&rct=j&opi=89978449&url=https://phineasandferb.fandom.com/wiki/List_of_Doofenshmirtz%2527s_schemes_and_inventions&ved=2ahUKEwjF9bPA_5uWAxW9a_EDHbB_J8MQFnoECCMQAQ&usg=AOvVaw2Eyz_YbplbiGKD1-PXwI_n")!
        ),
        ResearchReference(
            id: "waterpark",
            title: "Watermark under Fire: A Robustness Evaluation of LLM Watermarking",
            authors: "Jiacheng Liang, Zian Wang, Spencer Hong, Shouling Ji, and Ting Wang",
            publication: "Findings of EMNLP 2025",
            relevance: "Informed the taxonomy used to separate lexical, sentence-level, and broader rewriting transformations.",
            usage: .designInfluence,
            url: URL(string: "https://aclanthology.org/2025.findings-emnlp.1148/")!
        ),
        ResearchReference(
            id: "sira",
            title: "Revealing Weaknesses in Text Watermarking Through Self-Information Rewrite Attacks",
            authors: "Yixin Cheng, Hongcheng Guo, Yangming Li, and Leonid Sigal",
            publication: "ICML 2025",
            relevance: "Informed the preference for focused, reviewable edits over indiscriminate whole-document rewriting. Reform does not implement self-information scoring or detector targeting.",
            usage: .designInfluence,
            url: URL(string: "https://proceedings.mlr.press/v267/cheng25c.html")!
        ),
        ResearchReference(
            id: "smoothing",
            title: "Watermark Smoothing Attacks against Language Models",
            authors: "Hongyan Chang, Hamed Hassani, and Reza Shokri",
            publication: "Findings of EMNLP 2025",
            relevance: "Reinforced the value of selective edits and explicit text-quality review. Reform does not estimate watermark detectability or model confidence.",
            usage: .designInfluence,
            url: URL(string: "https://aclanthology.org/2025.findings-emnlp.264/")!
        ),
        ResearchReference(
            id: "adaptive-attacks",
            title: "Optimizing Adaptive Attacks against Watermarks for Language Models",
            authors: "Abdulrahman Diaa, Toluwani Aremu, and Nils Lukas",
            publication: "ICML 2025",
            relevance: "Informed the presentation of multiple alternatives and quality criteria. Reform ranks writing quality, not detector evasion.",
            usage: .designInfluence,
            url: URL(string: "https://proceedings.mlr.press/v267/diaa25a.html")!
        ),
        ResearchReference(
            id: "vaporizer",
            title: "Vaporizer: Breaking Watermarking Schemes for Large Language Model Outputs",
            authors: "Jonathan Hong Jin Ng, Anh Tu Ngo, and Anupam Chattopadhyay",
            publication: "arXiv:2605.07481, 2026",
            relevance: "Informed the visible meaning-preservation, readability, and grammar quality dimensions used when reviewing alternatives.",
            usage: .designInfluence,
            url: URL(string: "https://arxiv.org/abs/2605.07481")!
        ),
        ResearchReference(
            id: "watermark-stealing",
            title: "Large Language Model Watermark Stealing With Mixed Integer Programming",
            authors: "Zhaoxi Zhang, Xiaomei Zhang, Yanjun Zhang, Leo Yu Zhang, Chao Chen, Shengshan Hu, Asif Gill, and Shirui Pan",
            publication: "arXiv:2405.19677, 2024",
            relevance: "Reviewed as threat-model background only. Reform does not infer secret token lists or implement watermark stealing.",
            usage: .backgroundOnly,
            url: URL(string: "https://arxiv.org/abs/2405.19677")!
        )
    ]
}
